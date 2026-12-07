//! Runs modules using decorators to avoid duplicated code
//!
//! Copyright © 2025-present Marcos Mazoti

const ahocorasick   = @import("ahocorasick");
const builtin       = @import("builtin");
const config        = @import("config");
const data_iterator = @import("data_iterator");
const globals       = @import("globals");
const output        = @import("output");
const std           = @import("std");

const compressed    = @import("compressed.zig");
const confidential  = @import("confidential.zig");
const duplicates    = @import("duplicate_files/core.zig");
const integrity     = @import("integrity.zig");
const magic_numbers = @import("magic_numbers.zig");
const parser        = @import("parser.zig");
const stats         = @import("stats.zig");
const txt           = @import("text.zig");
const useless       = @import("useless.zig");

/// Enables compressed files check
pub fn compressedFiles() !void {
    if (!config.config_parsed.value.COMPRESSED_FILES) return output.alignedDisabled(config.COMPRESSED_FILES_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, compressed.check, config.COMPRESSED_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables confidential files check
pub fn confidentialFiles() !void {
    if (!config.config_parsed.value.CONFIDENTIAL_FILES) return output.alignedDisabled(config.CONFIDENTIAL_FILES_HEADER);
    try data_iterator.decorateWalker(confidential.checkConfidential, config.CONFIDENTIAL_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables debug information check
pub fn debugInfo() !void {
    if (!config.config_parsed.value.DEBUG_INFO) return output.alignedDisabled(config.DEBUG_INFO_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, useless.debugInfo, config.DEBUG_INFO_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables directory and filename size check
pub fn dirFileNameSize() !void {
    if (!config.config_parsed.value.DIRECTORY_FILE_NAME_SIZE) return output.alignedDisabled(config.DIR_FILE_NAME_SIZE_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Both, stats.dirFileNameSize, config.DIR_FILE_NAME_SIZE_HEADER, config.DIR_FILE_NAME_SIZE_TOTAL, config.DIR_FILE_NAME_SIZE_TOTALS);
}

/// Enables duplicate characters check
pub fn duplicateChars() !void {
    if (!config.config_parsed.value.DUPLICATE_CHARS_FILES) return output.alignedDisabled(config.DUPLICATE_CHARS_FILES_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, stats.duplicateCharacters, config.DUPLICATE_CHARS_FILES_HEADER, config.DUPLICATE_CHARS_FILES_TOTAL, config.DUPLICATE_CHARS_FILES_TOTALS);
}

/// Enables duplicate files check in parallel
pub fn duplicateFilesParallel() !void {
    if (!config.config_parsed.value.DUPLICATE_FILES_PARALLEL) return output.alignedDisabled(config.DUPLICATE_FILES_PARALLEL_HEADER);
    try data_iterator.decorateWalker(duplicates.check_parallel, config.DUPLICATE_FILES_PARALLEL_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS);
}

/// Enables duplicate files check
pub fn duplicateFiles() !void {
    if (!config.config_parsed.value.DUPLICATE_FILES) return output.alignedDisabled(config.DUPLICATE_FILES_HEADER);
    try data_iterator.decorateWalker(duplicates.check, config.DUPLICATE_FILES_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS);
}

/// Enables empty directories check
pub fn emptyDirectories() !void {
    if (!config.config_parsed.value.EMPTY_DIRECTORIES) return output.alignedDisabled(config.EMPTY_DIRECTORIES_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Directories, stats.emptyDirectories, config.EMPTY_DIRECTORIES_HEADER, config.DIRECTORIES_TOTAL, config.DIRECTORIES_TOTALS);
}

/// Enables empty files check
pub fn emptyFiles() !void {
    if (!config.config_parsed.value.EMPTY_FILES) return output.alignedDisabled(config.DUPLICATE_FILES_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, stats.emptyFiles, config.EMPTY_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables end of line check
pub fn endOfLine() !void {
    if (!config.config_parsed.value.END_OF_LINE) return output.alignedDisabled(config.END_OF_LINE_HEADER);
    try data_iterator.decorateWalker(txt.endOfLine, config.END_OF_LINE_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables file search with newer access time
pub fn filesNewerATime() !void {
    if (!config.config_parsed.value.FILES_NEWER_ATIME) return output.alignedDisabled(config.FILES_NEWER_ATIME_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesNewerATime, config.FILES_NEWER_ATIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables file search with newer change time
pub fn filesNewerCTime() !void {
    if (!config.config_parsed.value.FILES_NEWER_CTIME) return output.alignedDisabled(config.FILES_NEWER_CTIME_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesNewerCTime, config.FILES_NEWER_CTIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables file search with newer modified time
pub fn filesNewerMTime() !void {
    if (!config.config_parsed.value.FILES_NEWER_MTIME) return output.alignedDisabled(config.FILES_NEWER_MTIME_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesNewerMTime, config.FILES_NEWER_MTIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables file search with older access time
pub fn filesOlderATime() !void {
    if (!config.config_parsed.value.FILES_OLDER_ATIME) return output.alignedDisabled(config.FILES_OLDER_ATIME_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesOlderATime, config.FILES_OLDER_ATIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables file search with older modified time
pub fn filesOlderCTime() !void {
    if (!config.config_parsed.value.FILES_OLDER_CTIME) return output.alignedDisabled(config.FILES_OLDER_CTIME_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesOlderCTime, config.FILES_OLDER_CTIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables file search with older modified time
pub fn filesOlderMTime() !void {
    if (!config.config_parsed.value.FILES_OLDER_MTIME) return output.alignedDisabled(config.FILES_OLDER_MTIME_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesOlderMTime, config.FILES_OLDER_MTIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables full path size check
pub fn fullPathSize() !void {
    if (!config.config_parsed.value.FULL_PATH_SIZE) return output.alignedDisabled(config.FULL_PATH_SIZE_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Both, stats.fullPathSize, config.FULL_PATH_SIZE_HEADER, config.FULL_PATH_SIZE_TOTAL, config.FULL_PATH_SIZE_TOTALS);
}

/// Enables integrity files check in parallel
pub fn integrityFilesParallel() !void {
    if (!config.config_parsed.value.INTEGRITY_FILES_PARALLEL) return output.alignedDisabled(config.INTEGRITY_FILES_HEADER);
    try data_iterator.decorateWalker(integrity.checkParallel, config.INTEGRITY_FILES_HEADER, config.INTEGRITY_FILES_TOTAL, config.INTEGRITY_FILES_TOTALS);
}

/// Enables integrity files check
pub fn integrityFiles() !void {
    if (!config.config_parsed.value.INTEGRITY_FILES) return output.alignedDisabled(config.INTEGRITY_FILES_HEADER);
    try data_iterator.decorateWalker(integrity.checkSingle, config.INTEGRITY_FILES_HEADER, config.INTEGRITY_FILES_TOTAL, config.INTEGRITY_FILES_TOTALS);
}

/// Enables large files check
pub fn largeFiles() !void {
    if (!config.config_parsed.value.LARGE_FILES) return output.alignedDisabled(config.LARGE_FILES_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, stats.largeFiles, config.LARGE_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables last access files
pub fn lastAccess() !void {
    if (!config.config_parsed.value.LAST_ACCESS_FILES) return output.alignedDisabled(config.LAST_ACCESS_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, stats.lastAccess, config.LAST_ACCESS_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS);
}

/// Enables legacy files check
pub fn legacyFiles() !void {
    if (!config.config_parsed.value.LEGACY_FILES) return output.alignedDisabled(config.LEGACY_FILES_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, useless.legacyFiles, config.LEGACY_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables links and shortcuts check
pub fn linksShortcuts() !void {
    if (!config.config_parsed.value.LINKS_SHORTCUTS) return output.alignedDisabled(config.LINKS_SHORTCUTS_HEADER);
    try data_iterator.decorateWalker(stats.linkShortcuts, config.LINKS_SHORTCUTS_HEADER, config.LINKS_SHORTCUTS_TOTAL, config.LINKS_SHORTCUTS_TOTALS);
}

/// Enables magic numbers check
pub fn magicNumbers() !void {
    if (!config.config_parsed.value.MAGIC_NUMBERS) return output.alignedDisabled(config.MAGIC_NUMBERS_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, magic_numbers.check, config.MAGIC_NUMBERS_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables many items directory check
pub fn manyItemsDirectories() !void {
    if (!config.config_parsed.value.MANY_ITEMS_DIRECTORIES) return output.alignedDisabled(config.MANY_ITEMS_DIRECTORIES_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Directories, stats.manyItemsDirectories, config.MANY_ITEMS_DIRECTORIES_HEADER, config.DIRECTORIES_TOTAL, config.DIRECTORIES_TOTALS);
}

/// Enables no extension check
pub fn noExtension() !void {
    if (!config.config_parsed.value.NO_EXTENSION) return output.alignedDisabled(config.NO_EXTENSION_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, magic_numbers.checkNoExtension, config.NO_EXTENSION_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Enables one item directory check
pub fn oneItemDirectories() !void {
    if (!config.config_parsed.value.ONE_ITEM_DIRECTORIES) return output.alignedDisabled(config.ONE_ITEM_DIRECTORIES_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Directories, stats.oneItemDirectories, config.ONE_ITEM_DIRECTORIES_HEADER, config.DIRECTORIES_TOTAL, config.DIRECTORIES_TOTALS);
}

/// Enables files and folders ownerships and permissions checks
pub fn ownershipsPermissions() !void {
    if (!config.config_parsed.value.OWNERSHIPS_PERMISSIONS) return output.alignedDisabled(config.OWNERSHIPS_PERMISSIONS_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Both, stats.ownershipsPermissions, config.OWNERSHIPS_PERMISSIONS_HEADER, config.DIR_FILE_NAME_SIZE_TOTAL, config.DIR_FILE_NAME_SIZE_TOTALS);
}

/// Enables parse files
pub fn parseFiles() !void {
    if (!config.config_parsed.value.PARSE_FILES) return output.alignedDisabled(config.PARSE_FILES_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, parser.parseFiles, config.PARSE_FILES_HEADER, config.PARSE_FILES_TOTAL, config.PARSE_FILES_TOTALS);
}

/// Enables temporary files check
pub fn temporaryFiles() !void {
    if (!config.config_parsed.value.TEMPORARY_FILES) return output.alignedDisabled(config.TEMPORARY_FILES_HEADER);
    try data_iterator.decorateWalker(useless.temporaryFiles, config.TEMPORARY_FILES_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS);
}

/// Enables non-portable characters check
pub fn nonPortableChars() !void {
    if (!config.config_parsed.value.NONPORTABLE_CHARS) return output.alignedDisabled(config.NONPORTABLE_CHARS_HEADER);
    try data_iterator.decorate(true, data_iterator.Filter.Both, stats.nonPortableCharacters, config.NONPORTABLE_CHARS_HEADER, config.NONPORTABLE_CHARS_TOTAL, config.NONPORTABLE_CHARS_TOTALS);
}

/// Enables wrong dates check
pub fn wrongDates() !void {
    if (!config.config_parsed.value.WRONG_DATES) return output.alignedDisabled(config.WRONG_DATES_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, stats.checkWrongDates, config.WRONG_DATES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Removes duplicate files in parallel
pub fn duplicateRemoveFilesParallel() !void {
    if (config.COMPTIME_DUPLICATE_FILES_PARALLEL) {
        try data_iterator.decorateWalker(duplicates.remove_parallel, config.DUPLICATE_FILES_PARALLEL_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS);
    }
}

/// Removes duplicate files
pub fn duplicateRemoveFiles() !void {
    if (config.COMPTIME_DUPLICATE_FILES) {
        try data_iterator.decorateWalker(duplicates.remove, config.DUPLICATE_FILES_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS);
    }
}

/// Removes empty directories, runs until no empty directory is found
pub fn emptyRemoveDirectories() !void {
    if (!config.COMPTIME_EMPTY_DIRECTORIES_REMOVE) return;

    try output.header(config.EMPTY_DIRECTORIES_HEADER);

    var total_items: u64 = 0;

    // Handle functions that can exit early
    if (try stats.emptyRemoveDirectories(.{ globals.absolute_input_path, &total_items })) {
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

            if (try stats.emptyRemoveDirectories(.{ absolute_path, &total_items })) folder_removed = true;
        }
    }

    // Remove root if it is empty
    _ = try stats.emptyRemoveDirectories(.{ globals.absolute_input_path, &total_items });

    return output.results(total_items, config.EMPTY_DIRECTORIES_HEADER, config.DIRECTORIES_TOTAL, config.DIRECTORIES_TOTALS);
}

/// Enables remove empty files
pub fn emptyRemoveFiles() !void {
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

        _ = try stats.emptyRemoveFiles(.{ absolute_path, &total_items });
    }

    return output.results(total_items, config.EMPTY_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Removes links and shortcuts
pub fn linksRemoveShortcuts() !void {
    try data_iterator.decorateWalker(stats.linkRemoveShortcuts, config.LINKS_SHORTCUTS_HEADER, config.LINKS_SHORTCUTS_TOTAL, config.LINKS_SHORTCUTS_TOTALS);
}

/// Removes temporary files
pub fn temporaryRemoveFiles() !void {
    try data_iterator.decorateWalker(useless.temporaryRemoveFiles, config.TEMPORARY_FILES_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS);
}

/// Enables file search with non-UTF8 encoding
pub fn utf8Encoding() !void {
    if (!config.config_parsed.value.UTF8_ENCODING) return output.alignedDisabled(config.UTF8_ENCODING_HEADER);
    try data_iterator.decorate(false, data_iterator.Filter.Files, txt.utf8Encoding, config.UTF8_ENCODING_HEADER, config.FILES_TOTAL, config.FILES_TOTALS);
}

/// Executes all file/directory check modules based on configurations
pub fn run() !void {
    if (config.COMPTIME_COMPRESSED_FILES) {
        if (config.config_parsed.value.COMPRESSED_FILES) try data_iterator.decorate(false, data_iterator.Filter.Files, compressed.check, config.COMPRESSED_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.COMPRESSED_FILES_HEADER);
    }

    if (config.COMPTIME_CONFIDENTIAL_FILES) {
        if (config.config_parsed.value.CONFIDENTIAL_FILES) try data_iterator.decorateWalker(confidential.checkConfidential, config.CONFIDENTIAL_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.CONFIDENTIAL_FILES_HEADER);
    }

    if (config.COMPTIME_DEBUG_INFO) {
        if (config.config_parsed.value.DEBUG_INFO) try data_iterator.decorate(false, data_iterator.Filter.Files, useless.debugInfo, config.DEBUG_INFO_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.DEBUG_INFO_HEADER);
    }

    if (config.COMPTIME_DIRECTORY_FILE_NAME_SIZE) {
        if (config.config_parsed.value.DIRECTORY_FILE_NAME_SIZE) try data_iterator.decorate(true, data_iterator.Filter.Both, stats.dirFileNameSize, config.DIR_FILE_NAME_SIZE_HEADER, config.DIR_FILE_NAME_SIZE_TOTAL, config.DIR_FILE_NAME_SIZE_TOTALS)
            else try output.alignedDisabled(config.DIR_FILE_NAME_SIZE_HEADER);
    }

    if (config.COMPTIME_DUPLICATE_CHARS_FILES) {
        if (config.config_parsed.value.DUPLICATE_CHARS_FILES) try data_iterator.decorate(false, data_iterator.Filter.Files, stats.duplicateCharacters, config.DUPLICATE_CHARS_FILES_HEADER, config.DUPLICATE_CHARS_FILES_TOTAL, config.DUPLICATE_CHARS_FILES_TOTALS)
            else try output.alignedDisabled(config.DUPLICATE_CHARS_FILES_HEADER);
    }

    if (config.COMPTIME_DUPLICATE_FILES_PARALLEL) {
        if(config.config_parsed.value.DUPLICATE_FILES_PARALLEL) try data_iterator.decorateWalker(duplicates.check_parallel, config.DUPLICATE_FILES_PARALLEL_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS)
            else try output.alignedDisabled(config.DUPLICATE_FILES_PARALLEL_HEADER);
    } else {
        if (config.COMPTIME_DUPLICATE_FILES) {
            if(config.config_parsed.value.DUPLICATE_FILES) try data_iterator.decorateWalker(duplicates.check, config.DUPLICATE_FILES_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS)
                else try output.alignedDisabled(config.DUPLICATE_FILES_HEADER);
        }
    }

    if (config.COMPTIME_EMPTY_DIRECTORIES) {
        if (config.config_parsed.value.EMPTY_DIRECTORIES) try data_iterator.decorate(true, data_iterator.Filter.Directories, stats.emptyDirectories, config.EMPTY_DIRECTORIES_HEADER, config.DIRECTORIES_TOTAL, config.DIRECTORIES_TOTALS)
            else try output.alignedDisabled(config.EMPTY_DIRECTORIES_HEADER);
    }

    if (config.COMPTIME_EMPTY_FILES) {
        if (config.config_parsed.value.EMPTY_FILES) try data_iterator.decorate(false, data_iterator.Filter.Files, stats.emptyFiles, config.EMPTY_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.EMPTY_FILES_HEADER);
    }

    if (config.COMPTIME_END_OF_LINE) {
        if (config.config_parsed.value.END_OF_LINE) try data_iterator.decorateWalker(txt.endOfLine, config.END_OF_LINE_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.END_OF_LINE_HEADER);
    }

    if (config.COMPTIME_FILES_NEWER_ATIME) {
        if (config.config_parsed.value.FILES_NEWER_ATIME) try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesNewerATime, config.FILES_NEWER_ATIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.FILES_NEWER_ATIME_HEADER);
    }

    if (config.COMPTIME_FILES_NEWER_CTIME) {
        if (config.config_parsed.value.FILES_NEWER_CTIME) try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesNewerCTime, config.FILES_NEWER_CTIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.FILES_NEWER_CTIME_HEADER);
    }

    if (config.COMPTIME_FILES_NEWER_MTIME) {
        if (config.config_parsed.value.FILES_NEWER_MTIME) try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesNewerMTime, config.FILES_NEWER_MTIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.FILES_NEWER_MTIME_HEADER);
    }

    if (config.COMPTIME_FILES_OLDER_ATIME) {
        if (config.config_parsed.value.FILES_OLDER_ATIME) try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesOlderATime, config.FILES_OLDER_ATIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.FILES_OLDER_ATIME_HEADER);
    }

    if (config.COMPTIME_FILES_OLDER_CTIME) {
        if (config.config_parsed.value.FILES_OLDER_CTIME) try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesOlderCTime, config.FILES_OLDER_CTIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.FILES_OLDER_CTIME_HEADER);
    }

    if (config.COMPTIME_FILES_OLDER_MTIME) {
        if (config.config_parsed.value.FILES_OLDER_MTIME) try data_iterator.decorate(true, data_iterator.Filter.Files, stats.filesOlderMTime, config.FILES_OLDER_MTIME_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.FILES_OLDER_MTIME_HEADER);
    }

    if (config.COMPTIME_FULL_PATH_SIZE) {
        if (config.config_parsed.value.FULL_PATH_SIZE) try data_iterator.decorate(true, data_iterator.Filter.Both, stats.fullPathSize, config.FULL_PATH_SIZE_HEADER, config.FULL_PATH_SIZE_TOTAL, config.FULL_PATH_SIZE_TOTALS)
            else try output.alignedDisabled(config.FULL_PATH_SIZE_HEADER);
    }

    if (config.COMPTIME_INTEGRITY_FILES_PARALLEL) {
        if(config.config_parsed.value.INTEGRITY_FILES_PARALLEL) try data_iterator.decorateWalker(integrity.checkParallel, config.INTEGRITY_FILES_PARALLEL_HEADER, config.INTEGRITY_FILES_TOTAL, config.INTEGRITY_FILES_TOTALS)
            else try output.alignedDisabled(config.INTEGRITY_FILES_PARALLEL_HEADER);
    } else {
        if (config.COMPTIME_INTEGRITY_FILES_PARALLEL) {
            if(config.config_parsed.value.INTEGRITY_FILES) try data_iterator.decorateWalker(integrity.checkSingle, config.INTEGRITY_FILES_HEADER, config.INTEGRITY_FILES_TOTAL, config.INTEGRITY_FILES_TOTALS)
                else try output.alignedDisabled(config.INTEGRITY_FILES_HEADER);
        }
    }

    if (config.COMPTIME_LARGE_FILES) {
        if (config.config_parsed.value.LARGE_FILES) try data_iterator.decorate(false, data_iterator.Filter.Files, stats.largeFiles, config.LARGE_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.LARGE_FILES_HEADER);
    }

    if (config.COMPTIME_LAST_ACCESS_FILES) {
        if (config.config_parsed.value.LAST_ACCESS_FILES) try data_iterator.decorate(false, data_iterator.Filter.Files, stats.lastAccess, config.LAST_ACCESS_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS)
            else try output.alignedDisabled(config.LAST_ACCESS_HEADER);
    }

    if (config.COMPTIME_LEGACY_FILES) {
        if (config.config_parsed.value.LEGACY_FILES) try data_iterator.decorate(false, data_iterator.Filter.Files, useless.legacyFiles, config.LEGACY_FILES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.LEGACY_FILES_HEADER);
    }

    if (config.COMPTIME_LINKS_SHORTCUTS) {
        if (config.config_parsed.value.LINKS_SHORTCUTS) try data_iterator.decorateWalker(stats.linkShortcuts, config.LINKS_SHORTCUTS_HEADER, config.LINKS_SHORTCUTS_TOTAL, config.LINKS_SHORTCUTS_TOTALS)
            else try output.alignedDisabled(config.LINKS_SHORTCUTS_HEADER);
    }

    if (config.COMPTIME_MAGIC_NUMBERS) {
        if (config.config_parsed.value.MAGIC_NUMBERS) try data_iterator.decorate(false, data_iterator.Filter.Files, magic_numbers.check, config.MAGIC_NUMBERS_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.MAGIC_NUMBERS_HEADER);
    }

    if (config.COMPTIME_MANY_ITEMS_DIRECTORIES) {
        if (config.config_parsed.value.MANY_ITEMS_DIRECTORIES) try data_iterator.decorate(true, data_iterator.Filter.Directories, stats.manyItemsDirectories, config.MANY_ITEMS_DIRECTORIES_HEADER, config.DIRECTORIES_TOTAL, config.DIRECTORIES_TOTALS)
            else try output.alignedDisabled(config.MANY_ITEMS_DIRECTORIES_HEADER);
    }

    if (config.COMPTIME_NO_EXTENSION) {
        if (config.config_parsed.value.NO_EXTENSION) try data_iterator.decorate(false, data_iterator.Filter.Files, magic_numbers.checkNoExtension, config.NO_EXTENSION_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.NO_EXTENSION_HEADER);
    }

    if (config.COMPTIME_ONE_ITEM_DIRECTORIES) {
        if (config.config_parsed.value.ONE_ITEM_DIRECTORIES) try data_iterator.decorate(true, data_iterator.Filter.Directories, stats.oneItemDirectories, config.ONE_ITEM_DIRECTORIES_HEADER, config.DIRECTORIES_TOTAL, config.DIRECTORIES_TOTALS)
            else try output.alignedDisabled(config.ONE_ITEM_DIRECTORIES_HEADER);
    }

    if (config.COMPTIME_PARSE_FILES) {
        if (config.config_parsed.value.PARSE_FILES) try data_iterator.decorate(false, data_iterator.Filter.Files, parser.parseFiles, config.PARSE_FILES_HEADER, config.PARSE_FILES_TOTAL, config.PARSE_FILES_TOTALS)
            else try output.alignedDisabled(config.PARSE_FILES_HEADER);
    }

    if (config.COMPTIME_TEMPORARY_FILES) {
        if (config.config_parsed.value.TEMPORARY_FILES) try data_iterator.decorateWalker(useless.temporaryFiles, config.TEMPORARY_FILES_HEADER, config.BYTES_TOTAL, config.BYTES_TOTALS)
            else try output.alignedDisabled(config.TEMPORARY_FILES_HEADER);
    }

    if (config.COMPTIME_NONPORTABLE_CHARS) {
        if (config.config_parsed.value.NONPORTABLE_CHARS) try data_iterator.decorate(true, data_iterator.Filter.Both, stats.nonPortableCharacters, config.NONPORTABLE_CHARS_HEADER, config.NONPORTABLE_CHARS_TOTAL, config.NONPORTABLE_CHARS_TOTALS)
            else try output.alignedDisabled(config.NONPORTABLE_CHARS_HEADER);
    }

    if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) {
        if (config.config_parsed.value.OWNERSHIPS_PERMISSIONS) try data_iterator.decorate(false, data_iterator.Filter.Both, stats.ownershipsPermissions, config.OWNERSHIPS_PERMISSIONS_HEADER, config.DIR_FILE_NAME_SIZE_TOTAL, config.DIR_FILE_NAME_SIZE_TOTALS)
            else try output.alignedDisabled(config.OWNERSHIPS_PERMISSIONS_HEADER);
    }

    if (config.COMPTIME_UTF8_ENCODING) {
        if (config.config_parsed.value.UTF8_ENCODING) try data_iterator.decorate(false, data_iterator.Filter.Files, txt.utf8Encoding, config.UTF8_ENCODING_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.UTF8_ENCODING_HEADER);
    }

    if (config.COMPTIME_WRONG_DATES) {
        if (config.config_parsed.value.WRONG_DATES) try data_iterator.decorate(false, data_iterator.Filter.Files, stats.checkWrongDates, config.WRONG_DATES_HEADER, config.FILES_TOTAL, config.FILES_TOTALS)
            else try output.alignedDisabled(config.WRONG_DATES_HEADER);
    }
}

// Prints error, file and line in debug mode
pub inline fn debugPrintError(err: anyerror) void {
    if (!config.COMPTIME_STDOUT) return;

    if (builtin.mode == .debug) {
        std.debug.print("{s}:{d} => {any}\n", .{ @src().file, @src().line, err });
    }
}

pub fn exitCodeFn(total_items: *u64, comptime process_fn: anytype,comptime msg_fmt: []const u8, args: anytype) !void {
    try process_fn(msg_fmt, args);
    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
    total_items.* += 1;
}

// Extracts extension and normalize to lowercase for case-insensitive matching
pub fn getExtensionLowercase(filepath: []const u8) ?[]const u8 {
    const extension = std.fs.path.extension(filepath);

    // Bounds check before lowercasing
    if (extension.len == 0 or extension.len > globals.buffer.len) return null;

    return std.ascii.lowerString(globals.buffer[0..extension.len], extension);
}

/// Compute cryptographic hash of file by processesing file in chunks
pub fn hashFile(comptime Hash: type, filepath: []const u8, final_hash: *[Hash.digest_length]u8) !void {
    const file: std.Io.File = std.Io.Dir.cwd().openFile(globals.init.io, filepath, .{ .mode = .read_only, .lock = .shared }) catch |err| switch (err) {
        error.AccessDenied => {
            if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
            return output.err(config.ERROR_ACCESS_DENIED_PATH, .{filepath});
        },
        error.FileNotFound => {
            if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
            return output.err(config.ERROR_READING_FILE, .{filepath});
        },
        else => {
            if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
            return err;
        },
    };
    defer file.close(globals.init.io);

    const local_buffer: []u8 = try globals.init.arena.allocator().alloc(u8, config.config_parsed.value.BUFFER_SIZE);
    defer globals.init.arena.allocator().free(local_buffer);

    var hasher: Hash = Hash.init(.{});
    var file_reader: std.Io.File.Reader = file.reader(globals.init.io, local_buffer);

    while (true) {
        const chunk: []const u8 = file_reader.interface.take(config.config_parsed.value.BUFFER_SIZE) catch |err| switch (err) {
            error.EndOfStream => {
                hasher.update(file_reader.interface.buffer[0..file_reader.interface.end]);
                return hasher.final(final_hash);
            },
            else => {
                if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
                return err;
            },
        };
        hasher.update(chunk[0..chunk.len]);
    }

    std.debug.panic("SHOULD NEVER PASS HERE");
}

pub fn readExactChunk(reader: *std.Io.File.Reader, size: usize, filepath: []const u8, total_items: *u64) !?[]const u8 {
    const chunk = reader.interface.take(size) catch |err| switch (err) {
        error.EndOfStream => {
            try exitCodeFn(total_items, output.err, config.ERROR_READING_FILE, .{filepath});
            return null;
        },
        else => {
            if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
            return err;
        },
    };

    if (chunk.len != size) {
        try exitCodeFn(total_items, output.err, config.ERROR_READING_FILE, .{filepath});
        return null;
    }

    return chunk;
}

/// Creates a config.json with default values in the same directory of the system
pub fn createConfig() !void {
    try output.stdout("\t\t" ++ config.CONFIG_MESSAGE_CREATE ++ "\x1b[2K\r");
    defer {
        output.stdout("\x1b[1A\x1b[1A") catch {};
        output.waitForEnter() catch {};
    }

    _ = std.Io.Dir.cwd().statFile(globals.init.io, config.COMPTIME_CONFIG_FILE_NAME, .{}) catch |err| {
        if (err == error.FileNotFound) {
            const config_file: std.Io.File = try std.Io.Dir.cwd().createFile(globals.init.io, config.COMPTIME_CONFIG_FILE_NAME, .{});
            defer config_file.close(globals.init.io);

            var file_writer: std.Io.File.Writer = config_file.writer(globals.init.io, &globals.io_buffer);
            try file_writer.interface.writeAll(config.DEFAULT_JSON_CONFIG);
            try file_writer.interface.flush();

            try output.alignedOk(config.CONFIG_MESSAGE_CREATE);
            return;
        }

        return err;
    };

    try output.stopError(config.ERROR_CONFIG_FILE);
}

pub fn init() !void {
    data_iterator.file_stats = data_iterator.FileStatMap.init(globals.init.arena.allocator());
    data_iterator.dir_count  = std.StringHashMap(usize).init(globals.init.arena.allocator());

    // Enables JSON output results to a file in disk
    if (config.COMPTIME_JSON_OUTPUT) {
        if(config.config_parsed.value.JSON_OUTPUT.len != 0) try output.init();
    }

    if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) {
        if (config.config_parsed.value.OWNERSHIPS_PERMISSIONS) try loadGID_UID();
    }

    // Initializes and add patterns to trie to ignore paths
    if(config.COMPTIME_IGNORE_PATH_PATTERNS) {
        if(config.config_parsed.value.IGNORE_PATH_PATTERNS) {
            data_iterator.ignore_path_patterns = try ahocorasick.AhoCorasick.initEmpty(globals.init.arena.allocator());
            for (config.config_parsed.value.IGNORE_PATTERNS) |pattern| { try data_iterator.ignore_path_patterns.add(pattern); }
            try data_iterator.ignore_path_patterns.configure();
        }
    }
}

pub fn deinit() void {
    if (config.COMPTIME_JSON_OUTPUT) {
        if(config.config_parsed.value.JSON_OUTPUT.len != 0) output.deinit();
    }

    if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) {
        if (config.config_parsed.value.OWNERSHIPS_PERMISSIONS) {
            stats.ownership_GID.deinit(globals.init.arena.allocator());
            stats.ownership_UID.deinit(globals.init.arena.allocator());
        }
    }

    if(config.COMPTIME_IGNORE_PATH_PATTERNS) {
        if(config.config_parsed.value.IGNORE_PATH_PATTERNS) data_iterator.ignore_path_patterns.deinit();
    }

    cleanMap(&data_iterator.dir_count);
    cleanMap(&data_iterator.file_stats);
}

fn loadGID_UID() !void {
    if (!config.COMPTIME_OWNERSHIPS_PERMISSIONS) return;
    if (!config.config_parsed.value.OWNERSHIPS_PERMISSIONS) return;

    // ---- users:  name:passwd:uid:gid:gecos:home:shell ----
    const passwd = try std.Io.Dir.cwd().readFileAlloc(globals.init.io, "/etc/passwd", globals.init.arena.allocator(), .limited(4 << 20));
    defer globals.init.arena.allocator().free(passwd);

    var lines = std.mem.splitScalar(u8, passwd, '\n');
    while (lines.next()) |line| {
        if (line.len == 0 or line[0] == '#') continue;

        var f = std.mem.splitScalar(u8, line, ':');
        _ = f.next() orelse continue; // name
        _ = f.next() orelse continue; // password field ("x" = see /etc/shadow)

        const uid = std.fmt.parseInt(u32, f.next() orelse continue, 10) catch continue;
        try stats.ownership_UID.put(globals.init.arena.allocator(), uid, {});

        _ = std.fmt.parseInt(u32, f.next() orelse continue, 10) catch continue; // GID
        _ = f.next() orelse continue; // gecos / full name
        _ = f.next() orelse continue; // home
        _ = f.next() orelse ""; // shell
    }

    // ---- groups:  name:passwd:gid:member1,member2,... ----
    const group = try std.Io.Dir.cwd().readFileAlloc(globals.init.io, "/etc/group", globals.init.arena.allocator(), .limited(4 << 20));
    defer globals.init.arena.allocator().free(group);

    lines = std.mem.splitScalar(u8, group, '\n');
    while (lines.next()) |line| {
        if (line.len == 0 or line[0] == '#') continue;

        var f = std.mem.splitScalar(u8, line, ':');
        _ = f.next() orelse continue; // name
        _ = f.next() orelse continue; // password field
        const gid = std.fmt.parseInt(u32, f.next() orelse continue, 10) catch continue;
        try stats.ownership_GID.put(globals.init.arena.allocator(), gid, {});

        _ = f.next() orelse ""; // members
    }
}

fn cleanMap(map: anytype) void {
    var iterator = map.iterator();
    while (iterator.next()) |entry| { globals.init.arena.allocator().free(entry.key_ptr.*); }
    map.deinit();
}
