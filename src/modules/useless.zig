//! This module implements a multi-strategy pattern matching system to identify
//! temporary, cache or obsolete format files.
//!
//! Copyright © 2025-present Marcos Mazoti

const ahocorasick   = @import("ahocorasick");
const config        = @import("config");
const core          = @import("core.zig");
const data          = @import("data");
const file_iterator = @import("file_iterator");
const globals       = @import("globals");
const output        = @import("output");
const i18n          = @import("i18n");
const print         = @import("print");
const std           = @import("std");

fn checkTempFiles(args: anytype, remove_file: bool) !void {
    // Extract and normalize extension for case-insensitive matching
    const filename: []const u8 = std.fs.path.basename(args[0]);

    if (core.getExtensionLowercase(args[0])) |lowercase| {
        // Checks if the file extension is in the temporary extensions map
        if (data.TEMPORARY_EXTENSIONS.has(lowercase)) return warnRemoveFile(args, remove_file);
    }

    // Checks if the full filename matches exactly
    if (data.FULL_NAME.has(filename)) return warnRemoveFile(args, remove_file);

    // Checks if filename matches start/end patterns
    for (data.START_END) |pattern| {
        if ((pattern.start.len > 0 and !std.mem.startsWith(u8, filename, pattern.start)) or
            (pattern.end.len   > 0 and !std.mem.endsWith(u8, filename, pattern.end))) continue;

        return warnRemoveFile(args, remove_file);
    }

    // Checks if the path contains any of the known temporary patterns
    if (args[3].contains(args[0])) return warnRemoveFile(args, remove_file);
}

fn warnRemoveFile(args: anytype, remove_file: bool) !void {
    args[1].* += args[2].size;

    if (!remove_file) {
        if (!config.COMPTIME_TEMPORARY_FILES) return;
        if (config.COMPTIME_JSON_OUTPUT) try output_print(true, &output.output_results.temporary_files, config.Status.WARNING, i18n.TEMPORARY_FILES_WARNING, print.warning, .{args[0]});
        return;
    }

    if (!config.COMPTIME_TEMPORARY_FILES_REMOVE) return;
    globals.clear_cache.store(true, .monotonic);
    try std.Io.Dir.deleteFileAbsolute(globals.init.io, args[0]);
    if (config.COMPTIME_JSON_OUTPUT) return output_print(false, &output.output_results.temporary_files_remove, config.Status.REMOVED, "\"{s}\"", print.removing, .{args[0]});
}

/// Scans a directory tree for legacy file formats
pub fn debugInfo(args: anytype) !bool {
    var input_file: std.Io.File = std.Io.Dir.cwd().openFile(globals.init.io, args[0],
        .{.mode = .read_only, .lock = .shared}) catch |err| {
            core.debugPrintError(err);
            return debug_error(args);
        };
    defer input_file.close(globals.init.io);

    var file_reader: std.Io.File.Reader = input_file.reader(globals.init.io, globals.buffer[0..4]);

    const chunk_tmp: ?[]const u8 = core.readExactChunk(&file_reader, 4, args[0], args[1]) catch |err| {
        core.debugPrintError(err);
        return debug_error(args);
    };

    const chunk = chunk_tmp orelse return false;

    // ELF executable
    if (std.mem.eql(u8, chunk[0..4], "\x7F\x45\x4C\x46")) {
        var elf_file = try std.debug.ElfFile.load(globals.init.arena.allocator(), globals.init.io, input_file, &.{}, &std.debug.ElfFile.DebugInfoSearchPaths.none);
        defer elf_file.deinit(globals.init.arena.allocator());

        if (elf_file.dwarf != null or elf_file.symtab != null) try debug_warning(args);
        return false;
    }

    // PE executable
    if (std.mem.eql(u8, chunk[0..2], "MZ")) {
        // Small .exe files makes the system panic
        if (args[2].size < 4096) return false;

        try file_reader.seekTo(0);

        const file_contents = try file_reader.interface.allocRemaining(globals.init.arena.allocator(), std.Io.Limit.limited64(globals.memory_limit));
        defer globals.init.arena.allocator().free(file_contents);

        var coff = try std.coff.Coff.init(file_contents, false);

        const pdb_path = coff.getPdbPath() catch blk: { break :blk null; };

        var has_embedded_dwarf = false;
        inline for (.{ ".debug_info", ".debug_line", ".debug_abbrev", ".debug_str" }) |name| {
            if (coff.getSectionByName(name) != null) {
                has_embedded_dwarf = true;
                break;
           }
        }

        const symtab = coff.getSymtab();
        const has_symtab = symtab != null and symtab.?.len() > 0;

        if (pdb_path != null or has_embedded_dwarf or has_symtab) try debug_warning(args);
        return false;
    }

    // Mach-O executable
    if (std.mem.eql(u8, chunk[0..4], "\xFE\xED\xFA\xCE") or std.mem.eql(u8, chunk[0..4], "\xCE\xFA\xED\xFE") or
        std.mem.eql(u8, chunk[0..4], "\xFE\xED\xFA\xCF") or std.mem.eql(u8, chunk[0..4], "\xCF\xFA\xED\xFE") or
        std.mem.eql(u8, chunk[0..4], "\xCA\xFE\xBA\xBE") or std.mem.eql(u8, chunk[0..4], "\xBE\xBA\xFE\xCA") or
        std.mem.eql(u8, chunk[0..4], "\xCA\xFE\xBA\xBF") or std.mem.eql(u8, chunk[0..4], "\xBF\xBA\xFE\xCA")) {

            for ([_]std.Target.Cpu.Arch{ .x86_64, .aarch64 }) |arch| {
                var macho_file = std.debug.MachOFile.load(globals.init.arena.allocator(), globals.init.io, args[0], arch) catch continue;
                defer macho_file.deinit(globals.init.arena.allocator());

                for (macho_file.symbols) |sym| {
                    _ = macho_file.getDwarfForAddress(globals.init.arena.allocator(), globals.init.io, sym.addr) catch continue;
                    try debug_warning(args);
                    return false;
                }
            }
    }
    return false;
}

/// Scans a directory tree for legacy file formats
pub fn legacyFiles(args: anytype) !bool {
    const lowercase   = core.getExtensionLowercase(args[0])               orelse return false;
    const description = data.LEGACY_EXTENSIONS_DESCRIPTION.get(lowercase) orelse return false;

    if (config.COMPTIME_JSON_OUTPUT) try output_print(true, &output.output_results.legacy_files, config.Status.WARNING, i18n.LEGACY_FILES_WARNING, print.warning, .{ args[0], description });

    args[1].* += 1;
    return true;
}

/// Scans a directory tree for temporary files
pub fn temporaryFiles(total_items: *u64) !bool {
    if (!config.COMPTIME_TEMPORARY_FILES) return;

    // Initializes Aho-Corasick trie
    var ac = try ahocorasick.AhoCorasick.init(globals.init.arena.allocator(), &data.CONTAINS);
    defer ac.deinit();

    var fi: file_iterator.FileIterator = try file_iterator.FileIterator.init(globals.init.arena.allocator());
    defer fi.deinit();

    while (try fi.next(total_items)) |entry| {
        try checkTempFiles(.{entry.path, total_items, &entry.stat, &ac}, false);
    }

    return false;
}

/// Scans a directory tree and removes temporary files
pub fn temporaryRemoveFiles(total_items: *u64) !bool {
    if (!config.COMPTIME_TEMPORARY_FILES_REMOVE) return;

    // Initializes Aho-Corasick trie
    var ac = try ahocorasick.AhoCorasick.init(globals.init.arena.allocator(), &data.CONTAINS);
    defer ac.deinit();

    var fi: file_iterator.FileIterator = try file_iterator.FileIterator.init(globals.init.arena.allocator());
    defer fi.deinit();

    while (try fi.next(total_items)) |entry| {
        try checkTempFiles(.{entry.path, total_items, &entry.stat, &ac}, true);
    }

    return false;
}

fn debug_error(args: anytype) !bool {
    globals.exit_error.store(true, .monotonic);
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.debug_information, config.Status.ERROR, i18n.ERROR_READING_FILE, .{args[0]});
    return false;
}

fn debug_warning(args: anytype) !void {
    args[1].* += 1;
    if (config.COMPTIME_JSON_OUTPUT) try output_print(true, &output.output_results.debug_information, config.Status.WARNING, i18n.DEBUG_INFO_WARNING, print.warning, .{args[0]});
}

fn output_print(
    globals_warning: bool,
    file_result: *std.ArrayList(config.FileResult),
    message_status: config.Status,
    comptime fmt_message: []const u8,
    comptime process_fn: anytype,
    args: anytype) !void
{
    if (globals_warning) globals.exit_warning.store(true, .monotonic);
    try output.add(file_result, message_status, fmt_message, args);
    return process_fn(fmt_message, args);
}
