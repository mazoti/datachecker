//! Checks for duplicate files by comparing file sizes and contents
//!
//! Copyright © 2025-present Marcos Mazoti

const config        = @import("config");
const core          = @import("core.zig");
const file_iterator = @import("file_iterator");
const globals       = @import("globals");
const i18n          = @import("i18n");
const output        = @import("output");
const print         = @import("print");
const std           = @import("std");

// Finds all duplicated files using a single thread
pub fn check(total_items: *u64, remove_duplicate: bool) !void {
    // Creates a map to group files by their size (key: file size, value: list of file paths)
    var same_size_files_map: std.AutoArrayHashMapUnmanaged(usize, std.ArrayList([]const u8))
        = std.AutoArrayHashMapUnmanaged(usize, std.ArrayList([]const u8)){};
    defer core.cleanHashMap(usize, &same_size_files_map);

    // Puts files with same sizes in the same array
    try core.groupFileBySize(&same_size_files_map);

    // Removes entries where only one file has a given size (no duplicates possible)
    try core.removeUniques(&same_size_files_map);

    // Iterates through the map in reverse order, this way the list can be removed after processing
    var i: usize = same_size_files_map.count();
    while (i > 0) {
        i -= 1;

        const key: usize = same_size_files_map.keys()[i];
        var removed_list: std.array_list.Aligned([]const u8, null) = same_size_files_map.get(key).?;
        defer core.cleanArrayMap(usize, &removed_list, &same_size_files_map, &key);

        var results: std.array_list.Aligned(std.array_list.Aligned([]u8, null), null)
            = std.ArrayList(std.ArrayList([]u8)).empty;
        defer core.cleanArrayList(&results);

        // Second pass: perform byte-by-byte comparison among same-sized files
        // This populates results with groups of truly identical files (not just same size)
        try core.groupSameFiles(&removed_list, &results, total_items, remove_duplicate);
        core.removeUniquesArrayList(&results);

        try print.duplicateFiles(&results, remove_duplicate, &file_iterator.file_stats);
        if (config.COMPTIME_JSON_OUTPUT) try output.addDuplicates(&output.output_results.duplicate_files, &results, &file_iterator.file_stats);
    }
}
