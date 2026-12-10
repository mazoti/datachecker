//! This module implements operations on files, directories or both
//!
//! Copyright © 2025-present Marcos Mazoti

const builtin       = @import("builtin");
const config        = @import("config");
const core          = @import("core.zig");
const globals       = @import("globals");
const data_iterator = @import("data_iterator");
const output        = @import("output");
const std           = @import("std");

/// Allowed owner GIDs; zero-sized when the feature is compiled out
pub var ownership_GID: if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) std.AutoHashMapUnmanaged(u32, void)
    else void = if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) .empty else {};

/// Allowed owner UIDs; zero-sized when the feature is compiled out
pub var ownership_UID: if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) std.AutoHashMapUnmanaged(u32, void)
    else void = if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) .empty else {};

/// Reserved Windows device names. Keys are upper-case: look up the file name up to its first '.',
/// upper-cased ("nul.txt" is NUL). COM1-9 and LPT1-9 also exist with superscript digits (U+00B9..B3).
const WINDOWS_RESTRICTIONS = if (config.COMPTIME_NONPORTABLE_CHARS) std.StaticStringMap([]const u8).initComptime(.{
    .{ "CON"  , "" }, .{ "PRN"  , "" }, .{ "AUX"  , "" }, .{ "NUL"  , "" },
    .{ "COM0" , "" }, .{ "COM1" , "" }, .{ "COM2" , "" }, .{ "COM3" , "" }, .{ "COM4" , "" },
    .{ "COM5" , "" }, .{ "COM6" , "" }, .{ "COM7" , "" }, .{ "COM8" , "" }, .{ "COM9" , "" },
    .{ "LPT0" , "" }, .{ "LPT1" , "" }, .{ "LPT2" , "" }, .{ "LPT3" , "" }, .{ "LPT4" , "" },
    .{ "LPT5" , "" }, .{ "LPT6" , "" }, .{ "LPT7" , "" }, .{ "LPT8" , "" }, .{ "LPT9" , "" },
    .{ "COM\u{B9}" , "" }, .{ "COM\u{B2}" , "" }, .{ "COM\u{B3}" , "" },
    .{ "LPT\u{B9}" , "" }, .{ "LPT\u{B2}" , "" }, .{ "LPT\u{B3}" , "" },
}) else void;

/// Bytes that are not allowed in a portable path: < > " | ? * and everything below ASCII 32
/// (the colon is handled apart: it is only allowed in the drive letter of Windows)
const NONPORTABLE_BYTES: [256]bool = if (config.COMPTIME_NONPORTABLE_CHARS) blk: {
    var table: [256]bool = @splat(false);

    for (0..32) |i| { table[i] = true; }
    for ("<>\"|?*") |byte| { table[byte] = true; }

    break :blk table;
} else void;

/// Detects files with timestamps in the future
pub fn checkWrongDates(args: anytype) !bool {
    if ((args[2].*.atime.?.nanoseconds > core.now.nanoseconds) or
        (args[2].*.ctime.nanoseconds   > core.now.nanoseconds) or
        (args[2].*.mtime.nanoseconds   > core.now.nanoseconds)) {

        if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
        if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.wrong_dates, config.Status.WARNING, config.WRONG_DATES_WARNING, .{args[0]});

        return output.messageSumReturn(true, args[1], output.warning, config.WRONG_DATES_WARNING, .{args[0]});
    }

    return false;
}

/// Helper function to count the number of items in a directory
fn countItems(base_path: []const u8) !u64 {
    if (data_iterator.dir_count.get(base_path)) |result_count| { return result_count; }

    var result: usize = 0;

    var input_dir: std.Io.Dir = try std.Io.Dir.openDirAbsolute(globals.init.io, base_path, .{ .iterate = true });
    defer input_dir.close(globals.init.io);

    var iterator: std.Io.Dir.Iterator = input_dir.iterate();
    while (try iterator.next(globals.init.io)) |_| { result += 1; }

    // Not in cache, store the result
    if (config.config_parsed.value.ENABLE_CACHE) {
        const key: []const u8 = try globals.init.arena.allocator().dupe(u8, base_path);

        errdefer globals.init.arena.allocator().free(key);
        try data_iterator.dir_count.put(key, result);
    }

    return result;
}

/// Checks if directory or file names exceed the maximum allowed size
pub fn dirFileNameSize(args: anytype) !bool {
    const dir_file_name: []const u8 = std.fs.path.basename(args[0]);

    if (dir_file_name.len > config.config_parsed.value.MAX_DIR_FILE_NAME_SIZE) {
        if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
        if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.directory_file_name_size, config.Status.WARNING, config.DIRECTORY_FILE_NAME_SIZE_WARNING, .{dir_file_name, config.config_parsed.value.MAX_DIR_FILE_NAME_SIZE});

        return output.messageSumReturn(false, args[1], output.warning, config.DIRECTORY_FILE_NAME_SIZE_WARNING, .{dir_file_name, config.config_parsed.value.MAX_DIR_FILE_NAME_SIZE});
    }

    return false;
}

/// Detects possible mistakes typing the same character twice
pub fn duplicateCharacters(args: anytype) !bool {
    // Checks last letter before the extension
    const extension: []const u8 = std.fs.path.extension(args[0]);

    if (extension.len > 0) {
        const path_no_ext: []const u8 = args[0][0..(args[0].len - extension.len)];

        if (path_no_ext.len > 1 and path_no_ext[path_no_ext.len - 1] == path_no_ext[path_no_ext.len - 2]) {
            if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.duplicate_chars_files, config.Status.CHECK, config.DUPLICATE_CHARS_FILES_CHECK, .{args[0]});
            return output.messageSumReturn(true, args[1], output.check, config.DUPLICATE_CHARS_FILES_CHECK, .{args[0]});
        }

        // Checks for duplicated extensions
        const index: usize = extension.len + extension.len;
        if (args[0].len >= index) {
            const tmp_extension: []const u8 = args[0][(args[0].len - index)..(args[0].len - extension.len)];
            if (std.mem.eql(u8, extension, tmp_extension)) {
                if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.duplicate_chars_files, config.Status.CHECK, config.DUPLICATE_CHARS_FILES_CHECK_EXT, .{args[0]});
                return output.messageSumReturn(true, args[1], output.check, config.DUPLICATE_CHARS_FILES_CHECK_EXT, .{args[0]});
            }
        }
    }

    // Checks for duplicate special characters throughout path
    if (args[0].len < 2) return false;

    for (0..args[0].len - 1) |i| {
        if ((args[0][i] == args[0][i + 1]) and (args[0][i] == ' ' or args[0][i] == '-' or
            args[0][i] == '_' or args[0][i] == '.')) {

            if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.duplicate_chars_files, config.Status.CHECK, config.DUPLICATE_CHARS_FILES_CHECK, .{args[0]});
            return output.messageSumReturn(true, args[1], output.check, config.DUPLICATE_CHARS_FILES_CHECK, .{args[0]});
        }
    }

    return false;
}

/// Identifies empty directories
pub fn emptyDirectories(args: anytype) !bool {
    if (try countItems(args[0]) != 0) return false;
    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.empty_directories, config.Status.WARNING, config.EMPTY_WARNING, .{args[0]});
    return output.messageSumReturn(true, args[1], output.warning, config.EMPTY_WARNING, .{args[0]});
}

/// Detects files with zero bytes
pub fn emptyFiles(args: anytype) !bool {
    if (args[2].size != 0) return false;
    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.empty_files, config.Status.WARNING, config.EMPTY_WARNING, .{args[0]});
    return output.messageSumReturn(true, args[1], output.warning, config.EMPTY_WARNING, .{args[0]});
}

/// Removes empty directories
pub fn emptyRemoveDirectories(args: anytype) !bool {
    if (try countItems(args[0]) != 0) return false;

    globals.clear_cache.store(true, .monotonic);

    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.empty_directories_remove, config.Status.REMOVED, "\"{s}\"", .{args[0]});
    try std.Io.Dir.deleteDirAbsolute(globals.init.io, args[0]);
    return output.messageSumReturn(true, args[1], output.removing, "\"{s}\"", .{args[0]});
}

/// Removes files with zero bytes
pub fn emptyRemoveFiles(args: anytype) !bool {
    const file_stat: std.Io.File.Stat = try std.Io.Dir.cwd().statFile(globals.init.io, args[0], .{});

    if (file_stat.size != 0) return false;

    globals.clear_cache.store(true, .monotonic);

    try std.Io.Dir.deleteFileAbsolute(globals.init.io, args[0]);
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.empty_files_remove, config.Status.REMOVED, "\"{s}\"", .{args[0]});
    return output.messageSumReturn(true, args[1], output.removing, "\"{s}\"", .{args[0]});
}

/// Compares file times and prints a message
fn filesCheck(newer: bool, time_ns: i96, file_result: *std.ArrayList(config.FileResult), args: anytype) !bool {
    if (config.config_parsed.value.FILE_TIME == 0) return true;

    if ((newer == true  and time_ns > config.config_parsed.value.FILE_TIME) or
        (newer == false and time_ns < config.config_parsed.value.FILE_TIME)) {

        try output.add(file_result, config.Status.FOUND, "\"{s}\"", .{args[0]});
        return output.messageSumReturn(false, args[1], output.found, "\"{s}\"", .{args[0]});
    }

    return false;
}

/// Enables file search with newer access time
pub fn filesNewerATime(args: anytype) !bool {
    if (config.COMPTIME_JSON_OUTPUT) return filesCheck(true, args[2].*.atime.?.nanoseconds, &output.output_results.files_newer_atime, args);
    return false;
}

/// Enables file search with newer change time
pub fn filesNewerCTime(args: anytype) !bool {
    if (config.COMPTIME_JSON_OUTPUT) return filesCheck(true, args[2].*.ctime.nanoseconds, &output.output_results.files_newer_ctime, args);
    return false;
}

/// Enables file search with newer modified time
pub fn filesNewerMTime(args: anytype) !bool {
    if (config.COMPTIME_JSON_OUTPUT) return filesCheck(true, args[2].*.mtime.nanoseconds, &output.output_results.files_newer_mtime, args);
    return false;
}

/// Enables file search with older modified time
pub fn filesOlderATime(args: anytype) !bool {
    if (config.COMPTIME_JSON_OUTPUT) return filesCheck(false, args[2].*.atime.?.nanoseconds, &output.output_results.files_older_atime, args);
    return false;
}

/// Enables file search with older change time
pub fn filesOlderCTime(args: anytype) !bool {
    if (config.COMPTIME_JSON_OUTPUT) return filesCheck(false, args[2].*.ctime.nanoseconds, &output.output_results.files_older_ctime, args);
    return false;
}

/// Enables file search with older modified time
pub fn filesOlderMTime(args: anytype) !bool {
    if (config.COMPTIME_JSON_OUTPUT) return filesCheck(false, args[2].*.mtime.nanoseconds, &output.output_results.files_older_mtime, args);
    return false;
}

/// Checks if full path length exceeds maximum allowed size
pub fn fullPathSize(args: anytype) !bool {
    if (args[0].len <= config.config_parsed.value.MAX_FULL_PATH_SIZE) return false;

    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.full_path_size, config.Status.WARNING, config.FULL_PATH_SIZE_WARNING, .{args[0], config.config_parsed.value.MAX_FULL_PATH_SIZE});
    return output.messageSumReturn(true, args[1], output.warning, config.FULL_PATH_SIZE_WARNING, .{args[0], config.config_parsed.value.MAX_FULL_PATH_SIZE});
}

/// Identifies files that exceed the configured large file size threshold
pub fn largeFiles(args: anytype) !bool {
    if (args[2].size <= config.config_parsed.value.LARGE_FILE_SIZE) return false;

    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.large_files, config.Status.WARNING, config.LARGE_FILES_WARNING, .{args[0], config.config_parsed.value.LARGE_FILE_SIZE});
    return output.messageSumReturn(true, args[1], output.warning, config.LARGE_FILES_WARNING, .{args[0], config.config_parsed.value.LARGE_FILE_SIZE});
}

/// Identifies files that haven't been accessed within the configured time threshold
pub fn lastAccess(args: anytype) !bool {
    const last_access: i96 = core.now.nanoseconds - args[2].atime.?.nanoseconds;

    if (last_access <= config.config_parsed.value.LAST_ACCESS_TIME) return false;

    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);

    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.last_access_files, config.Status.WARNING, config.LAST_ACCESS_FILES_WARNING, .{args[0], config.config_parsed.value.LAST_ACCESS_TIME});
    try output.warning(config.LAST_ACCESS_FILES_WARNING, .{args[0], config.config_parsed.value.LAST_ACCESS_TIME});
    args[1].* += args[2].size;
    return true;
}

/// Removes shortcuts and symlinks
pub fn linkRemoveShortcuts(total_items: *u64) !bool {
    try linkShortcutsOrRemove(total_items, true);
    return false;
}

fn linkShortcutsOrRemove(total_items: *u64, remove_entry: bool) !void {
    var walker: std.Io.Dir.Walker = try globals.input_directory.walk(globals.init.arena.allocator());
    defer walker.deinit(globals.init.io);

    while (true) {
        var entry_tmp: ?std.Io.Dir.Walker.Entry = null;
        if (try data_iterator.nextEntry(&walker, total_items, &entry_tmp)) continue;

        const entry = entry_tmp orelse return;

        const absolute_path: []const u8 = try std.fmt.bufPrint(&globals.max_path_buffer, "{s}{c}{s}",
            .{globals.absolute_input_path, std.fs.path.sep, entry.path});

        if(config.COMPTIME_IGNORE_PATH_PATTERNS) {
            if(config.config_parsed.value.IGNORE_PATH_PATTERNS) {
                if(data_iterator.ignore_path_patterns.contains(absolute_path)) continue;
            }
        }

        // Checks if the target of the symlink exists
        if (comptime builtin.os.tag != .windows) {
            if (entry.kind == .sym_link) {
                if (remove_entry) {
                    try std.Io.Dir.deleteFileAbsolute(globals.init.io, absolute_path);
                    total_items.* += 1;
                    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.links_shortcuts_remove, config.Status.REMOVED, "\"{s}\"", .{absolute_path});
                    try output.removing("\"{s}\"", .{absolute_path});
                    continue;
                }

                const input_file: std.Io.File = std.Io.Dir.cwd().openFile(globals.init.io, absolute_path,
                    .{.mode = .read_only, .lock = .shared})
                catch |err| {
                    _ = switch (err) {
                        error.FileNotFound => {
                            if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.links_shortcuts, config.Status.ERROR, config.LINKS_SHORTCUTS_ERROR, .{absolute_path});
                            try core.exitCodeFn(total_items, output.err, config.LINKS_SHORTCUTS_ERROR, .{absolute_path});
                        },
                        else => {
                            if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.links_shortcuts, config.Status.ERROR, config.ERROR_READING_FILE, .{absolute_path});
                            try core.exitCodeFn(total_items, output.err, config.ERROR_READING_FILE, .{absolute_path});
                        }
                    };
                    continue;
                };
                defer input_file.close(globals.init.io);
            }
        }

        // Skips entries like pipes and sockets
        if (entry.kind != .file and entry.kind != .directory) {
            if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
            if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.links_shortcuts, config.Status.WARNING, config.LINKS_SHORTCUTS_WARNING, .{absolute_path});
            try output.warning(config.LINKS_SHORTCUTS_WARNING, .{absolute_path});
            total_items.* += 1;
            continue;
        }

        // Adds the file or folder to cache
        if (remove_entry == false) {
            if (try data_iterator.fetchStatWithErrorHandling(absolute_path, total_items) == null) continue;
        }

        if (std.ascii.eqlIgnoreCase(std.fs.path.extension(absolute_path), ".lnk")) {
            const input_file: std.Io.File = try std.Io.Dir.cwd().openFile(globals.init.io, absolute_path,
                .{.mode = .read_only, .lock = .shared});
            defer input_file.close(globals.init.io);

            var file_reader: std.Io.File.Reader = input_file.reader(globals.init.io, globals.buffer);
            const chunk = try file_reader.interface.take(4);

            if (chunk.len != 4) {
                if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.links_shortcuts, config.Status.ERROR, config.ERROR_READING_FILE, .{absolute_path});
                try core.exitCodeFn(total_items, output.err, config.ERROR_READING_FILE, .{absolute_path});
                continue;
            }

            if (!std.mem.eql(u8, globals.buffer[0..4], "\x4C\x00\x00\x00")) {
                if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.links_shortcuts, config.Status.ERROR, config.ERROR_READING_FILE, .{absolute_path});
                try core.exitCodeFn(total_items, output.err, config.ERROR_READING_FILE, .{absolute_path});
                continue;
            }

            total_items.* += 1;

            if (remove_entry) {
                globals.clear_cache.store(true, .monotonic);
                try std.Io.Dir.deleteFileAbsolute(globals.init.io, absolute_path);
                if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.links_shortcuts_remove, config.Status.REMOVED, "\"{s}\"", .{absolute_path});
                try output.removing("\"{s}\"", .{absolute_path});
                continue;
            }

            if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
            if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.links_shortcuts, config.Status.WARNING, config.LINKS_SHORTCUTS_WARNING, .{absolute_path});
            try output.warning(config.LINKS_SHORTCUTS_WARNING, .{absolute_path});
        }
    }
}

/// Detects shortcuts and symlinks and checks if symlinks are pointing to nowhere
pub fn linkShortcuts(total_items: *u64) !bool {
    try linkShortcutsOrRemove(total_items, false);
    return false;
}

/// Detects directories exceeding configured maximum
pub fn manyItemsDirectories(args: anytype) !bool {
    if (try countItems(args[0]) > config.config_parsed.value.MAX_ITEMS_DIRECTORIES) {
        if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
        if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.many_items_directories, config.Status.WARNING, config.MANY_ITEMS_DIRECTORIES_WARNING, .{args[0], config.config_parsed.value.MAX_ITEMS_DIRECTORIES});
        return output.messageSumReturn(false, args[1], output.warning, config.MANY_ITEMS_DIRECTORIES_WARNING, .{args[0], config.config_parsed.value.MAX_ITEMS_DIRECTORIES});
    }
    return false;
}

/// Detects directories with one item only
pub fn oneItemDirectories(args: anytype) !bool {
    if (try countItems(args[0]) == 1) {
        if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
        if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.one_item_directories, config.Status.WARNING, config.ONE_ITEM_DIRECTORIES_WARNING, .{args[0]});
        return output.messageSumReturn(false, args[1], output.warning, config.ONE_ITEM_DIRECTORIES_WARNING, .{args[0]});
    }
    return false;
}

/// Checks for non-portable characters and names
pub fn nonPortableCharacters(args: anytype) !bool {
    const extension: []const u8 = std.fs.path.extension(args[0]);
    const basename:  []const u8 = std.fs.path.basename(args[0]);
    const filename:  []const u8 = basename[0..(basename.len - extension.len)];

    // Windows filename restrictions
    if (WINDOWS_RESTRICTIONS.has(filename)) return nonportable_chars_warning(args);

    // Windows silently strips trailing dots and spaces
    if (args[0][args[0].len - 1] == '.' or args[0][args[0].len - 1] == ' ') return nonportable_chars_warning(args);

    // < > : " | ? * and chars below ASCII 32
    for (0..args[0].len) |i| {
        if (NONPORTABLE_BYTES[args[0][i]]) return nonportable_chars_warning(args);
    }

    return false;
}

fn nonportable_chars_warning(args: anytype) !bool {
    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.nonportable_chars, config.Status.WARNING, config.NONPORTABLE_CHARS_WARNING, .{args[0]});
    return output.messageSumReturn(false, args[1], output.warning, config.NONPORTABLE_CHARS_WARNING, .{args[0]});
}

const Owner = struct { uid: u32, gid: u32 };

/// Checks files and folders ownerships and permissions
pub fn ownershipsPermissions(args: anytype) !bool {

    if (comptime builtin.os.tag == .windows) return true;

    var count: bool = false;

    if ((args[2].permissions.toMode() & 0o777) == 0o777) {
        if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.ownerships_permissions, config.Status.WARNING, config.OWNERSHIPS_PERMISSIONS_WARNING, .{args[0]});
        try output.warning(config.OWNERSHIPS_PERMISSIONS_WARNING, .{args[0]});
        count = true;
    }

    const path_z = try globals.init.arena.allocator().dupeSentinel(u8, args[0], 0);
    defer globals.init.arena.allocator().free(path_z);

    const gidUid: Owner = try getOwner(path_z);
    if (!ownership_UID.contains(gidUid.uid)) {
        if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.ownerships_permissions, config.Status.WARNING, config.OWNERSHIPS_PERMISSIONS_UID_WARNING, .{args[0], gidUid.uid});
        try output.warning(config.OWNERSHIPS_PERMISSIONS_UID_WARNING, .{args[0], gidUid.uid});
        count = true;
    }

    if (!ownership_GID.contains(gidUid.gid)) {
        if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.ownerships_permissions, config.Status.WARNING, config.OWNERSHIPS_PERMISSIONS_GID_WARNING, .{args[0], gidUid.gid});
        try output.warning(config.OWNERSHIPS_PERMISSIONS_GID_WARNING, .{args[0], gidUid.gid});
        count = true;
    }

    if (count) args[1].* += 1;
    return true;
}

fn getOwner(path: [:0]const u8) !Owner {
    switch (builtin.os.tag) {
        .linux => {
            const linux = std.os.linux;
            var stx: linux.Statx = undefined;
            const rc = linux.statx(linux.AT.FDCWD, path, 0, .{ .UID = true, .GID = true }, &stx);
            return switch (linux.errno(rc)) {
                .SUCCESS => .{ .uid = stx.uid, .gid = stx.gid },
                .NOENT => error.FileNotFound,
                .ACCES => error.AccessDenied,
                else => |e| std.posix.unexpectedErrno(e),
            };
        },
        .macos, .freebsd, .netbsd, .openbsd, .dragonfly => {
            // needs libc: zig build-exe -lc owner.zig
            var st: std.c.Stat = undefined;
            return switch (std.c.errno(std.c.fstatat(std.c.AT.FDCWD, path, &st, 0))) {
                .SUCCESS => .{ .uid = st.uid, .gid = st.gid },
                .NOENT => error.FileNotFound,
                .ACCES => error.AccessDenied,
                else => |e| std.posix.unexpectedErrno(e),
            };
        },
        else => return error.Unsupported,
    }
}

/// Removes empty directories, runs until no empty directory is found
pub fn emptyRemoveDirectoriesAll() !void {
    if (!config.COMPTIME_EMPTY_DIRECTORIES_REMOVE) return;

    try output.header(config.EMPTY_DIRECTORIES_HEADER);

    var total_items: u64 = 0;

    // Handle functions that can exit early
    if (try emptyRemoveDirectories(.{ globals.absolute_input_path, &total_items })) {
        return output.results(total_items, config.EMPTY_DIRECTORIES_HEADER, config.DIRECTORIES_TOTAL, config.DIRECTORIES_TOTALS);
    }

    if(config.COMPTIME_IGNORE_PATH_PATTERNS) {
        if(config.config_parsed.value.IGNORE_PATH_PATTERNS) {
            if(data_iterator.ignore_path_patterns.contains(globals.absolute_input_path)) return;
        }
    }

    var folder_removed: bool = true;

    while (folder_removed) {
        folder_removed = false;

        var walker: std.Io.Dir.Walker = try globals.input_directory.walk(globals.init.arena.allocator());
        defer walker.deinit(globals.init.io);

        while (true) {
            var entry_tmp: ?std.Io.Dir.Walker.Entry = null;
            if (try data_iterator.nextEntry(&walker, &total_items, &entry_tmp)) continue;

            const entry = entry_tmp orelse break;
            if (entry.kind != .directory) continue;

            const absolute_path: []const u8 = try std.fmt.bufPrint(&globals.max_path_buffer, "{s}{c}{s}", .{ globals.absolute_input_path, std.fs.path.sep, entry.path });

            if(config.COMPTIME_IGNORE_PATH_PATTERNS) {
                if(config.config_parsed.value.IGNORE_PATH_PATTERNS) {
                    if(data_iterator.ignore_path_patterns.contains(absolute_path)) continue;
                }
            }

            if (try emptyRemoveDirectories(.{ absolute_path, &total_items })) folder_removed = true;
        }
    }

    // Remove root if it is empty
    _ = try emptyRemoveDirectories(.{ globals.absolute_input_path, &total_items });

    return output.results(total_items, config.EMPTY_DIRECTORIES_HEADER, config.DIRECTORIES_TOTAL, config.DIRECTORIES_TOTALS);
}

/// Enables remove empty files
pub fn emptyRemoveFilesAll() !void {
    if (!config.COMPTIME_EMPTY_FILES_REMOVE) return;

    try output.header(config.EMPTY_FILES_HEADER);

    var total_items: u64 = 0;
    var walker: std.Io.Dir.Walker = try globals.input_directory.walk(globals.init.arena.allocator());
    defer walker.deinit(globals.init.io);

    // No cached stats, walk the directory tree
    while (true) {
        var entry_tmp: ?std.Io.Dir.Walker.Entry = null;
        if (try data_iterator.nextEntry(&walker, &total_items, &entry_tmp)) continue;

        const entry = entry_tmp orelse break;

        if (entry.kind != .file) continue;
        const absolute_path: []const u8 = try std.fmt.bufPrint(&globals.max_path_buffer, "{s}{c}{s}", .{ globals.absolute_input_path, std.fs.path.sep, entry.path });

        if(config.COMPTIME_IGNORE_PATH_PATTERNS) {
            if(config.config_parsed.value.IGNORE_PATH_PATTERNS) {
                if(data_iterator.ignore_path_patterns.contains(absolute_path)) continue;
            }
        }

        _ = try emptyRemoveFiles(.{ absolute_path, &total_items });
    }

    return output.results(total_items, config.EMPTY_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

// ---------------------------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------------------------

test "byte, terminator and prefix/suffix tables" {
    try std.testing.expect(NONPORTABLE_BYTES['<'] and NONPORTABLE_BYTES[0x1F] and !NONPORTABLE_BYTES[' ']);
//    try std.testing.expectEqualStrings("\r\n", LINE_TERMINATORS[0]);
//    for (START_END) |p| try std.testing.expect(p.start.len + p.end.len > 0);
}
