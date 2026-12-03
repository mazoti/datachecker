//! Main entry point for duplicate file checking
//! Delegates to either parallel or sequential implementation based on configurations
//!
//! Copyright © 2025-present Marcos Mazoti

const config        = @import("config");
const dup_parallel  = @import("parallel.zig");
const dup_single    = @import("single.zig");
const file_iterator = @import("file_iterator");
const globals       = @import("globals");
const i18n          = @import("i18n");
const modules       = @import("../core.zig");
const output        = @import("output");
const print         = @import("print");
const std           = @import("std");

pub fn check(total_items: *u64) !bool {
    try dup_single.check(total_items, false);
    return false;
}

pub fn check_parallel(total_items: *u64) !bool {
    try dup_parallel.check(total_items, false);
    return false;
}

/// Cleans up an array list and free all its memory
pub fn cleanArrayList(array_list: *std.ArrayList(std.ArrayList([]u8))) void {
    for (array_list.items) |*value| { cleanList(std.ArrayList([]u8), value); }
    array_list.deinit(globals.init.arena.allocator());
}

/// Cleans up and removes a specific entry from the map
/// Used during removeUniques to clean up single-file entries
pub fn cleanArrayMap(comptime T: type, removed_list: *std.ArrayList([]const u8), same_size_files_map: *std.AutoArrayHashMapUnmanaged(T, std.ArrayList([]const u8)), key: *const T) void {
    cleanList(std.ArrayList([]const u8), removed_list);
    _ = same_size_files_map.swapRemove(key.*);
}

/// Cleans up a hash map and free all its memory
pub fn cleanHashMap(
    comptime T: type,
    map: *std.AutoArrayHashMapUnmanaged(T, std.ArrayList([]const u8)),
) void {
    var iter = map.iterator();
    while (iter.next()) |entry| { cleanList(std.ArrayList([]const u8), entry.value_ptr); }
    map.deinit(globals.init.arena.allocator());
}

/// Free all strings in a list and deinitialize the list
fn cleanList(comptime T: type, list: *T) void {
    for (list.items) |value| { globals.init.arena.allocator().free(value); }
    list.deinit(globals.init.arena.allocator());
}

/// Groups files by their size into a hash map
/// Uses cache-first strategy to avoid redundant filesystem stat calls
pub fn groupFileBySize(map: *std.AutoArrayHashMapUnmanaged(usize, std.ArrayList([]const u8))) !void {
    var total_items: u64 = 0;
    var fi: file_iterator.FileIterator = try file_iterator.FileIterator.init(globals.init.arena.allocator());
    defer fi.deinit();

    while (try fi.next(&total_items)) |entry| {
        try groupFileBySizeCore(&entry.stat, map, entry.path);
    }
}

fn groupFileBySizeCore(stat: *const std.Io.File.Stat, map: *std.AutoArrayHashMapUnmanaged(usize, std.ArrayList([]const u8)), absolute_path: []const u8) !void {
    // Ignore empty files
    if (stat.size == 0) return;

    const gop: std.AutoArrayHashMapUnmanaged(usize, std.ArrayList([]const u8)).GetOrPutResult = try map.getOrPut(globals.init.arena.allocator(), @intCast(stat.size));

    if (!gop.found_existing) gop.value_ptr.* = std.ArrayList([]const u8).empty;

    const data: []const u8 = try globals.init.arena.allocator().dupe(u8, absolute_path);

    errdefer globals.init.arena.allocator().free(data);
    try gop.value_ptr.append(globals.init.arena.allocator(), data);
}

/// Groups files that have identical content into lists
/// Files must already have the same size/hash; this does byte-by-byte comparison
///
/// ALGORITHM: Incremental clustering - each file is compared against first file
/// in each existing group. This is O(n*g) where g = number of groups.
/// LIMITATION: Only compares against first file in each group, assuming transitivity
/// (if A==B and B==C then A==C, which holds for file equality)
pub fn groupSameFiles(paths: *const std.ArrayList([]const u8), results: *std.ArrayList(std.ArrayList([]u8)), total_bytes: *u64, remove_duplicate: bool) !void {
    outer: for (paths.items) |path| {
        for (results.items) |*result| {
            if (try sameFile(path, result.items[0])) {

                const data: []u8 = try globals.init.arena.allocator().dupe(u8, path);
                errdefer globals.init.arena.allocator().free(data);
                try result.append(globals.init.arena.allocator(), data);

                const stat = try std.Io.Dir.cwd().statFile(globals.init.io, path, .{});
                total_bytes.* += stat.size;

                if (remove_duplicate){
                    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.duplicate_files_remove, config.Status.REMOVED, "{s}", .{path});
                    try std.Io.Dir.deleteFileAbsolute(globals.init.io, path);
                }

                continue :outer;
            }
        }

        // Different from all other files, add another result
        var path_list: std.array_list.Aligned([]u8, null) = std.ArrayList([]u8).empty;

        const data: []u8 = try globals.init.arena.allocator().dupe(u8, path);
        errdefer globals.init.arena.allocator().free(data);
        try path_list.append(globals.init.arena.allocator(), data);

        errdefer cleanList(std.ArrayList([]u8), &path_list);
        try results.append(globals.init.arena.allocator(), path_list);
    }
}

pub fn remove(total_items: *u64) !bool {
    try dup_single.check(total_items, true);
    return false;
}

pub fn remove_parallel(total_items: *u64) !bool {
    try dup_parallel.check(total_items, true);
    return false;
}

/// Removes files with unique sizes to reduce memory and processing
pub fn removeUniques(map: *std.AutoArrayHashMapUnmanaged(usize, std.ArrayList([]const u8))) !void {
    var i: usize = map.count();
    while (i > 0) {
        i -= 1;
        if (map.values()[i].items.len == 1) {
            const key: usize = map.keys()[i];
            var removed_list: std.array_list.Aligned([]const u8, null) = map.get(key).?;
            cleanArrayMap(usize, &removed_list, map, &key);
        }
    }
}

/// Remove groups that only contain a single file (no duplicates found)
pub fn removeUniquesArrayList(array_list: *std.ArrayList(std.ArrayList([]u8))) void {
    var i: usize = array_list.items.len;
    while (i > 0) {
        i -= 1;
        if (array_list.items[i].items.len == 1) {
            var removed: std.array_list.Aligned([]u8, null) = array_list.orderedRemove(i);
            cleanList(std.ArrayList([]u8), &removed);
        }
    }
}

/// Compares two files byte-by-byte to determine if they're identical
/// Files are assumed to already have the same size (enforced by grouping strategy)
///
/// PERFORMANCE: Uses chunked reading to handle large files without loading into memory
/// CORRECTNESS: Compares byte-for-byte, not just hashes - eliminates hash collision risk
fn sameFile(filepath1: []const u8, filepath2: []const u8) !bool {
    const file1: std.Io.File = try std.Io.Dir.cwd().openFile(globals.init.io, filepath1, .{ .mode = .read_only, .lock = .shared });
    defer file1.close(globals.init.io);

    const file2: std.Io.File = try std.Io.Dir.cwd().openFile(globals.init.io, filepath2, .{ .mode = .read_only, .lock = .shared });
    defer file2.close(globals.init.io);

    var file_reader1: std.Io.File.Reader = file1.reader(globals.init.io, globals.buffer[0..globals.buffer_size]);
    var file_reader2: std.Io.File.Reader = file2.reader(globals.init.io, globals.buffer[globals.buffer_size..globals.buffer_total]);

    // Compare files in chunks to handle large files efficiently
    while (true) {
        const chunk1: []u8 = file_reader1.interface.take(globals.buffer_size) catch |err| blk: switch (err) {
            error.EndOfStream => break :blk file_reader1.interface.buffer[0..file_reader1.interface.end],
            else => {
                globals.exit_error.store(true, .monotonic);
                return err;
            },
        };

        const chunk2: []u8 = file_reader2.interface.take(globals.buffer_size) catch |err| blk: switch (err) {
            error.EndOfStream => break :blk file_reader2.interface.buffer[0..file_reader2.interface.end],
            else => {
                globals.exit_error.store(true, .monotonic);
                return err;
            },
        };

        // Check if it reads the expected amount
        if (chunk1.len != chunk2.len) return false;

        // Compare the chunks
        if (!std.mem.eql(u8, chunk1[0..chunk1.len], chunk2[0..chunk2.len])) return false;

        // Last chunk, end of stream
        if (chunk1.len < globals.buffer_size) return true;
    }

    unreachable;
}
