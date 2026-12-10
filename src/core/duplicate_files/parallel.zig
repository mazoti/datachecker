//! Main duplicate file detection pipeline with three-stage filtering:
//! 1. Size-based grouping (fast, eliminates most non-duplicates)
//! 2. Hash-based grouping (CPU-intensive, identifies potential duplicates)
//! 3. Byte-by-byte comparison (I/O-intensive, confirms true duplicates)
//!
//! Copyright © 2025-present Marcos Mazoti

const config        = @import("config");
const common        = @import("common.zig");
const data_iterator = @import("data_iterator");
const globals       = @import("globals");
const modules       = @import("../core.zig");
const output        = @import("output");
const std           = @import("std");

pub fn check(total_items: *u64, remove_duplicate: bool) !void {
    var same_size_files_map: std.AutoArrayHashMapUnmanaged(usize, std.ArrayList([]const u8))
        = std.AutoArrayHashMapUnmanaged(usize, std.ArrayList([]const u8)){};
    defer common.cleanHashMap(usize, &same_size_files_map);

    try common.groupFileBySize(&same_size_files_map);
    try common.removeUniques  (&same_size_files_map);

    const max_jobs_limit: std.Io.Limit = std.Io.Limit.limited64(config.config_parsed.value.MAX_JOBS);

    var parallel_threaded: std.Io.Threaded = std.Io.Threaded.init(globals.init.arena.allocator(), .{.async_limit = max_jobs_limit,
        .concurrent_limit = max_jobs_limit, .environ = std.process.Environ.empty });
    defer parallel_threaded.deinit();

    const io: std.Io = parallel_threaded.io();

    modules.group = std.Io.Group.init;
    defer modules.group.cancel(io);

    var i: usize = same_size_files_map.count();

    while (i > 0) {
        i -= 1;

        // Eager cleanup after processing each size group to reduce peak memory usage
        const key: usize = same_size_files_map.keys()[i];

        var removed_list: std.array_list.Aligned([]const u8, null) = same_size_files_map.get(key).?;
        defer common.cleanArrayMap(usize, &removed_list, &same_size_files_map, &key);

        var sizeAndHash: std.AutoArrayHashMapUnmanaged([32]u8, std.ArrayList([]const u8))
            = std.AutoArrayHashMapUnmanaged([32]u8, std.ArrayList([]const u8)){};
        defer common.cleanHashMap([32]u8, &sizeAndHash);

        // Parallel hashing: most CPU-intensive phase, benefits greatly from multi-threading
        if (removed_list.items.len == 0) continue;

        for (removed_list.items) |filepath| {
            try modules.semaphore.wait(io);
            modules.group.async(io, parallelHash, .{filepath, &sizeAndHash});
        }

        try modules.group.await(io);

        try removeUniquesHash(&sizeAndHash);

        // Processes each group of files sharing both size AND hash
        var j: usize = sizeAndHash.count();

        while (j > 0) {
            j -= 1;
            var removed_list_map: std.array_list.Aligned([]const u8, null) = sizeAndHash.get(sizeAndHash.keys()[j]).?;

            var results: std.ArrayList(std.ArrayList([]u8)) = std.ArrayList(std.ArrayList([]u8)).empty;
            defer common.cleanArrayList(&results);

            try common.groupSameFiles(&removed_list_map, &results, total_items, remove_duplicate);
            common.removeUniquesArrayList(&results);
            try output.duplicateFiles(&results, remove_duplicate, &data_iterator.file_stats);
            if (config.COMPTIME_JSON_OUTPUT) try output.addDuplicates(&output.output_results.duplicate_files, &results, &data_iterator.file_stats);
        }
    }
}

/// Thread-safe worker function that hashes one file and updates shared state
/// Each worker operates independently until the critical section (map update)
fn parallelHash(filepath: []const u8, map_hash: *std.AutoArrayHashMapUnmanaged([32]u8, std.ArrayList([]const u8))) void {
    defer modules.semaphore.post(globals.init.io);

    var file_hash: [32]u8 = undefined;

    // Blake3 chosen for: fast performance, strong collision resistance, streaming capability
    modules.hashFile(std.crypto.hash.Blake3, filepath, &file_hash) catch |err| {
        if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);

        _ = output.err(config.ERROR_HASH_FILE, .{filepath, err}) catch |err_inside| {
            globals.debugPrintError(err_inside);
        };
        return;
    };

    const append_data: []const u8 = globals.init.arena.allocator().dupe(u8, filepath) catch |err| {
        if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);

        _ = output.err(config.ERROR_ALLOC_MEM, .{filepath, err}) catch |err_inside| {
            globals.debugPrintError(err_inside);
        };
        return;
    };

    errdefer globals.init.arena.allocator().free(append_data);

    modules.mutex.lock(globals.init.io) catch |err| {
        if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
        globals.debugPrintError(err);
        return;
    };
    defer modules.mutex.unlock(globals.init.io);

        // Case 1: Hash already exists - append to existing list (duplicate detected)
        if (map_hash.getPtr(file_hash)) |paths| {
            paths.append(globals.init.arena.allocator(), append_data) catch |err| {
                if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);

                _ = output.err(config.ERROR_APPEND_PATH, .{err}) catch |err_inside| {
                    globals.debugPrintError(err_inside);
                };
            };
            return;
        }

        // Case 2: New hash - create entry. This is the first file with this hash value
        var path_list: std.array_list.Aligned([]const u8, null) = std.ArrayList([]const u8).empty;
        path_list.append(globals.init.arena.allocator(), append_data) catch |err| {
            if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);

            _ = output.err(config.ERROR_APPEND_PATH, .{err}) catch |err_inside| {
                globals.debugPrintError(err_inside);
            };
            return;
        };

        // Insert new hash entry into map - subsequent files with same hash will hit Case 1
        map_hash.put(globals.init.arena.allocator(), file_hash, path_list) catch |err| {
            if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);

            _ = output.err(config.ERROR_INSERT_HASHMAP, .{err}) catch |err_inside| {
                globals.debugPrintError(err_inside);
            };
            return;
        };
}

/// Prune the hash map by removing singleton entries (files with unique hashes)
/// Optimization: files that hash to a unique value cannot have duplicates, so exclude from further processing
/// Memory benefit: early removal reduces peak memory usage before expensive byte comparison phase
fn removeUniquesHash(map_hash: *std.AutoArrayHashMapUnmanaged([32]u8, std.ArrayList([]const u8))) !void {
    var i: usize = map_hash.count();

    while (i > 0) {
        i -= 1;

        if (map_hash.values()[i].items.len == 1) {
            const key: [32]u8 = map_hash.keys()[i];
            var removed_list: std.array_list.Aligned([]const u8, null) = map_hash.get(key).?;
            common.cleanArrayMap([32]u8, &removed_list, map_hash, &key);
        }
    }
}
