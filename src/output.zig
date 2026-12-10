//! Collects per-category results (`config.FileResult`) while the program runs
//! and writes them to disk as JSON.
//!
//! Lifecycle: call `init()` once, then `add()` from any thread, then `deinit()`
//! once after the last `add()` has returned. `deinit()` writes `OUTPUT_FILE`
//! (or `OUTPUT_FILE.gz` when compressed output is requested), streaming the
//! JSON straight to the file, and frees the collected results.
//!
//! The categories are the fields of `config.Output`; categories compiled out
//! are `void` and left out of the file. When `config.COMPTIME_JSON_OUTPUT` is
//! off, or no output file was requested, `add`, `init` and `deinit` do nothing.
//!
//! Copyright © 2025-present Marcos Mazoti

const builtin = @import("builtin");
const config  = @import("config");
const globals = @import("globals");
const std     = @import("std");

/// ANSI: move the cursor up two lines.
const cursor_up_2_lines = "\x1b[2A";

/// Moves the cursor one line up and clears that line
const up_clear = "\x1b[1A\x1b[2K";

/// JSON output data file
pub var output_results: Output = if (config.COMPTIME_JSON_OUTPUT) undefined else {};

const IoMutex = if (config.COMPTIME_STDOUT or config.COMPTIME_JSON_OUTPUT) std.Io.Mutex else void;
var output_mutex: IoMutex = if (config.COMPTIME_STDOUT or config.COMPTIME_JSON_OUTPUT) std.Io.Mutex { .state = std.atomic.Value(std.Io.Mutex.State).init(.unlocked) } else void;

/// Terminal I/O operations
var file_writer_stdout:           std.Io.File.Writer = if (config.COMPTIME_STDOUT) undefined else void;
var file_writer_stdout_interface: *std.Io.Writer     = if (config.COMPTIME_STDOUT) undefined else void;

const Output = if (config.COMPTIME_JSON_OUTPUT) struct {
    version: []const u8,

    compressed_files:              if (config.COMPTIME_COMPRESSED_FILES)             std.ArrayList(config.FileResult) else void,
    confidential_files:            if (config.COMPTIME_CONFIDENTIAL_FILES)           std.ArrayList(config.FileResult) else void,
    debug_information:             if (config.COMPTIME_DEBUG_INFO)                   std.ArrayList(config.FileResult) else void,
    directory_file_name_size:      if (config.COMPTIME_DIRECTORY_FILE_NAME_SIZE)     std.ArrayList(config.FileResult) else void,
    duplicate_chars_files:         if (config.COMPTIME_DUPLICATE_CHARS_FILES)        std.ArrayList(config.FileResult) else void,
    empty_files:                   if (config.COMPTIME_EMPTY_FILES)                  std.ArrayList(config.FileResult) else void,
    empty_files_remove:            if (config.COMPTIME_EMPTY_FILES_REMOVE)           std.ArrayList(config.FileResult) else void,
    end_of_line:                   if (config.COMPTIME_END_OF_LINE)                  std.ArrayList(config.FileResult) else void,
    empty_directories:             if (config.COMPTIME_EMPTY_DIRECTORIES)            std.ArrayList(config.FileResult) else void,
    empty_directories_remove:      if (config.COMPTIME_EMPTY_DIRECTORIES_REMOVE)     std.ArrayList(config.FileResult) else void,
    files_newer_atime:             if (config.COMPTIME_FILES_NEWER_ATIME)            std.ArrayList(config.FileResult) else void,
    files_newer_ctime:             if (config.COMPTIME_FILES_NEWER_CTIME)            std.ArrayList(config.FileResult) else void,
    files_newer_mtime:             if (config.COMPTIME_FILES_NEWER_MTIME)            std.ArrayList(config.FileResult) else void,
    files_older_atime:             if (config.COMPTIME_FILES_OLDER_ATIME)            std.ArrayList(config.FileResult) else void,
    files_older_ctime:             if (config.COMPTIME_FILES_OLDER_CTIME)            std.ArrayList(config.FileResult) else void,
    files_older_mtime:             if (config.COMPTIME_FILES_OLDER_MTIME)            std.ArrayList(config.FileResult) else void,
    full_path_size:                if (config.COMPTIME_FULL_PATH_SIZE)               std.ArrayList(config.FileResult) else void,
    large_files:                   if (config.COMPTIME_LARGE_FILES)                  std.ArrayList(config.FileResult) else void,
    last_access_files:             if (config.COMPTIME_LAST_ACCESS_FILES)            std.ArrayList(config.FileResult) else void,
    legacy_files:                  if (config.COMPTIME_LEGACY_FILES)                 std.ArrayList(config.FileResult) else void,
    links_shortcuts:               if (config.COMPTIME_LINKS_SHORTCUTS)              std.ArrayList(config.FileResult) else void,
    links_shortcuts_remove:        if (config.COMPTIME_LINKS_SHORTCUTS_REMOVE)       std.ArrayList(config.FileResult) else void,
    magic_numbers:                 if (config.COMPTIME_MAGIC_NUMBERS)                std.ArrayList(config.FileResult) else void,
    many_items_directories:        if (config.COMPTIME_MANY_ITEMS_DIRECTORIES)       std.ArrayList(config.FileResult) else void,
    no_extension:                  if (config.COMPTIME_NO_EXTENSION)                 std.ArrayList(config.FileResult) else void,
    nonportable_chars:             if (config.COMPTIME_NONPORTABLE_CHARS)            std.ArrayList(config.FileResult) else void,
    one_item_directories:          if (config.COMPTIME_ONE_ITEM_DIRECTORIES)         std.ArrayList(config.FileResult) else void,
    ownerships_permissions:        if (config.COMPTIME_OWNERSHIPS_PERMISSIONS)       std.ArrayList(config.FileResult) else void,
    parse_files:                   if (config.COMPTIME_PARSE_FILES)                  std.ArrayList(config.FileResult) else void,
    temporary_files:               if (config.COMPTIME_TEMPORARY_FILES)              std.ArrayList(config.FileResult) else void,
    temporary_files_remove:        if (config.COMPTIME_TEMPORARY_FILES_REMOVE)       std.ArrayList(config.FileResult) else void,
    utf8_encoding:                 if (config.COMPTIME_UTF8_ENCODING)                std.ArrayList(config.FileResult) else void,
    wrong_dates:                   if (config.COMPTIME_WRONG_DATES)                  std.ArrayList(config.FileResult) else void,

    integrity_files:               if (config.COMPTIME_INTEGRITY_FILES_PARALLEL or config.COMPTIME_INTEGRITY_FILES)               std.ArrayList(config.FileResult)      else void,
    duplicate_files:               if (config.COMPTIME_DUPLICATE_FILES or config.COMPTIME_DUPLICATE_FILES_PARALLEL)               std.ArrayList(config.DuplicateResult) else void,
    duplicate_files_remove:        if (config.COMPTIME_DUPLICATE_FILES_REMOVE or config.COMPTIME_DUPLICATE_FILES_PARALLEL_REMOVE) std.ArrayList(config.FileResult)      else void,
} else void;

/// JSON results are collected only when the feature is compiled in *and* the
/// user asked for an output file. Because the first half is comptime-known,
/// builds without JSON output never analyze the bodies guarded by this.
inline fn enabledJSON() bool {
    return config.COMPTIME_JSON_OUTPUT and config.config_parsed.value.JSON_OUTPUT.len != 0;
}

/// Creates the empty result lists. Call once, before the first `add()`.
pub fn init() !void {
    if(!config.COMPTIME_STDOUT and !config.COMPTIME_JSON_OUTPUT) return;

    if(config.COMPTIME_STDOUT) {
        file_writer_stdout = .init(.stdout(), globals.init.io, &globals.io_buffer);
        file_writer_stdout_interface = &file_writer_stdout.interface;
    }

    if(enabledJSON()) {
        inline for (comptime std.meta.fieldNames(Output)) |name| {
            const Field = @FieldType(Output, name);

            if (comptime Field == std.ArrayList(config.FileResult)) {
                @field(output_results, name) = .empty;
            } else if (comptime Field == void) {
                @field(output_results, name) = {}; // category compiled out
            } else if (comptime std.mem.eql(u8, name, "version")) {
                @field(output_results, name) = config.COMPTIME_VERSION;
            } else if (comptime Field == std.ArrayList(config.DuplicateResult)) {
                @field(output_results, name) = .empty;
            } else {
                @compileError("json_output.init: don't know how to initialise Output." ++ name);
            }
        }
    }
}

/// Writes the results to `OUTPUT_FILE` (`OUTPUT_FILE.gz` when compressed) and frees them.
/// Call once, after every thread that calls `add()` has finished.
pub fn deinit() void {
    if(!config.COMPTIME_STDOUT and !config.COMPTIME_JSON_OUTPUT) return;

    if(config.COMPTIME_STDOUT) {
        stdout(cursor_up_2_lines) catch {};
        header(config.JSON_OUTPUT_HEADER) catch {};
    }

    if (enabledJSON()) {
         if (config.COMPTIME_JSON_OUTPUT_COMPRESSED) write(config.config_parsed.value.JSON_OUTPUT_COMPRESSED) else write(false);
        // Frees every list and leaves it empty (never `undefined`).
        inline for (comptime std.meta.fieldNames(Output)) |name| {
            if (comptime @FieldType(Output, name) == std.ArrayList(config.FileResult))      clean(&@field(output_results, name));
            if (comptime @FieldType(Output, name) == std.ArrayList(config.DuplicateResult)) cleanDuplicate(&@field(output_results, name));
        }
    }

    if(config.COMPTIME_STDOUT) {
        alignedOk(config.JSON_OUTPUT_HEADER) catch {};
        stdout("\n\n") catch {};
    }
}

/// Records one formatted message in `file_result`.
/// Safe to call from several threads between `init()` and `deinit()`.
pub fn add(file_result: *std.ArrayList(config.FileResult), message_status: config.Status, comptime fmt_message: []const u8, args: anytype) !void {
    if (!enabledJSON()) return;

    // The process arena is thread-safe, so formatting stays outside the lock.
    const message: []const u8 = try std.fmt.allocPrint(globals.init.arena.allocator(), fmt_message, args);
    errdefer globals.init.arena.allocator().free(message);

    output_mutex.lock(globals.init.io) catch |lock_err| {
        if (builtin.mode == .debug) {
            std.debug.print("{s}:{d} => {any}\n", .{ @src().file, @src().line, lock_err });
            return lock_err;
        }
    };
    defer output_mutex.unlock(globals.init.io);

    try file_result.append(globals.init.arena.allocator(), .{ .status = message_status, .message = message });
}

pub fn addDuplicates(duplicate_result: *std.ArrayList(config.DuplicateResult), duplicates: *const std.ArrayList(std.ArrayList([]u8)), cache: *const std.StringHashMap(std.Io.File.Stat)) !void {
    if (!enabledJSON()) return;

    for (duplicates.items) |results_list| {
        const stat: std.Io.File.Stat = cache.get(results_list.items[0]) orelse try std.Io.Dir.cwd().statFile(globals.init.io, results_list.items[0], .{});
        var filepaths_list: std.array_list.Aligned([]u8, null) = std.ArrayList([]u8).empty;
        for (results_list.items) |result| {
            const data: []u8 = try globals.init.arena.allocator().dupe(u8, result);
            try filepaths_list.append(globals.init.arena.allocator(), data);
        }
        try duplicate_result.append(globals.init.arena.allocator(), .{ .file_size_bytes = stat.size, .files_duplicated = filepaths_list });
    }
}

fn write(compress: bool) void {
    const path: []const u8 = if (compress) std.fmt.bufPrint(&globals.max_path_buffer, "{s}.gz", .{config.config_parsed.value.JSON_OUTPUT}) catch return else config.config_parsed.value.JSON_OUTPUT;

    const file = std.Io.Dir.cwd().createFile(globals.init.io, path, .{}) catch return;
    defer file.close(globals.init.io);

    var file_writer = file.writer(globals.init.io, &globals.io_buffer);
    if (compress) {
        // The compressor's history window must be at least flate.max_window_len (64 KiB).
        var window: [std.compress.flate.max_window_len]u8 = undefined;
        var compress_file = std.compress.flate.Compress.init(&file_writer.interface, &window, .gzip, std.compress.flate.Compress.Options.best,) catch return;

        serialize(&compress_file.writer)     catch return;
        compress_file.finish()               catch return; // final block (+ footer for .gzip/.zlib)
    } else serialize(&file_writer.interface) catch return;

    file_writer.flush() catch return;
}

fn serialize(w: *std.Io.Writer) std.Io.Writer.Error!void {
    const options: std.json.Stringify.Options = .{ .whitespace = .indent_4 };
    var json: std.json.Stringify = .{ .writer = w, .options = options };

    try json.beginObject();

    inline for (comptime std.meta.fieldNames(Output)) |name| {
        const Field = @FieldType(Output, name);
        if (comptime Field != void) {
            try json.objectField(name);
            if (comptime Field == std.ArrayList(config.FileResult)) {
                try json.write(@field(output_results, name).items);
            } else if (comptime Field == std.ArrayList(config.DuplicateResult)) {
                const results_duplicate = @field(output_results, name);

                try json.beginArray();

                for (results_duplicate.items) |dr| {
                    try json.beginObject();

                    try json.objectField("file_size_bytes");
                    try json.write(dr.file_size_bytes);

                    try json.objectField("files_duplicated");
                    try json.write(dr.files_duplicated.items);

                    try json.endObject();
                }

                try json.endArray();
            } else {
                try json.write(@field(output_results, name));
            }
        }
    }
    try json.endObject();
}

/// With an arena these frees mostly just forget the memory; they keep the code
/// correct if the allocator is ever swapped for a real one.
fn clean(results_clean: *std.ArrayList(config.FileResult)) void {
    for (results_clean.items) |fr| { globals.init.arena.allocator().free(fr.message); }
    results_clean.deinit(globals.init.arena.allocator());
    results_clean.* = .empty;
}

fn cleanDuplicate(results_clean: *std.ArrayList(config.DuplicateResult)) void {
    for (results_clean.items) |*dr| {
        for (dr.files_duplicated.items) |filepath| { globals.init.arena.allocator().free(filepath); }
        dr.files_duplicated.deinit(globals.init.arena.allocator());
    }

    results_clean.deinit(globals.init.arena.allocator());
    results_clean.* = .empty;
}

/// Free all strings in a list and deinitialize the list
fn cleanList(comptime T: type, list: *T) void {
    for (list.items) |value| { globals.init.arena.allocator().free(value); }
    list.deinit(globals.init.arena.allocator());
}

/// Redirects output to stdout
fn stdout_write_flush(str: []const u8) !void {
    if (!config.COMPTIME_STDOUT) return;
    try file_writer_stdout.interface.writeAll(str);
    return file_writer_stdout.interface.flush();
}

/// Redirects output to stdout
pub fn stdout(str: []const u8) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    return stdout_write_flush(str);
}

// Prints spaces and a colored (or not) status
fn alignedCore(message: []const u8, comptime status_message: []const u8, comptime color_code: []const u8) !void {
    try stdout_write_flush(try std.fmt.bufPrint(&globals.max_path_buffer, "\t{s}{s}", .{up_clear, message}));

    if (config.ALIGNED_SPACES > message.len) {
        for (0..(config.ALIGNED_SPACES - message.len)) |_| { _ = try stdout_write_flush(" "); }

        if (config.COMPTIME_EMOJI_COLOR) {
            return stdout_write_flush(try std.fmt.bufPrint(&globals.max_path_buffer, "\x1b[{s}m{s}\x1b[0m", .{color_code, status_message}));
        }
    }
    return stdout_write_flush(status_message);
}

/// Prints message with aligned "DISABLED" status (moves cursor up and clears line)
pub fn alignedDisabled(comptime message: []const u8) !void {
    if (!config.COMPTIME_STDOUT) return;

    try header(message);

    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    return alignedCore(message, config.DISABLED_MESSAGE, "31");
}

/// Prints message with aligned "OK" status (moves cursor up and clears line)
pub fn alignedOk(message: []const u8) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    return alignedCore(message, config.OK_MESSAGE, "32");
}

/// Prints message with a green "CHECK" on the left
pub fn check(comptime fmt: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    if (try cleanPath(fmt, "\x1b[32m", config.CHECK_MESSAGE, args)) return;
    if (try cleanPath2Strings(fmt, "\x1b[32m", config.CHECK_MESSAGE, args)) return;
    return core(fmt, "\x1b[32m", config.CHECK_MESSAGE, args);
}

/// Core printing function with optional ANSI color codes
fn core(comptime fmt: []const u8, comptime ansi_color: []const u8, comptime print_message: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;

    // ANSI color format: ESC[<code>m <text> ESC[0m (reset)
    const fmt_str: []const u8 = try std.fmt.bufPrint(&globals.max_path_buffer, fmt, args);
    return stdout_write_flush(if (config.COMPTIME_EMOJI_COLOR) try std.fmt.bufPrint(globals.buffer, "{s}{s}\x1b[0m{s}", .{ ansi_color, print_message, fmt_str })
        else try std.fmt.bufPrint(globals.buffer, "{s}{s}", .{ print_message, fmt_str }));
}

/// Prints duplicate files grouped by size
pub fn duplicateFiles(duplicates: *const std.ArrayList(std.ArrayList([]u8)), remove_duplicate: bool, cache: *const std.StringHashMap(std.Io.File.Stat)) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    for (duplicates.items) |results_list| {
        const stat: std.Io.File.Stat = cache.get(results_list.items[0]) orelse try std.Io.Dir.cwd().statFile(globals.init.io, results_list.items[0], .{});

        const plural: []const u8 = if (stat.size == 1) "byte:" else "bytes:";
        try stdout_write_flush(if (config.COMPTIME_EMOJI_COLOR) try std.fmt.bufPrint(globals.buffer, "\n\t\t\x1b[33m{} {s}\x1b[0m\n", .{ stat.size, plural })
            else try std.fmt.bufPrint(globals.buffer, "\n\t\t{} {s}\n", .{ stat.size, plural }));

        if (remove_duplicate) {
            // Does not remove first item
            if (config.COMPTIME_EMOJI_COLOR) {
                try stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "\n\t\t\t\x1b[32m{s}\x1b[0m{s}", .{config.KEEPING_MESSAGE, results_list.items[0]}));
                for (results_list.items[1..]) |result| {
                    const noEOL_str: []const u8 = removeEOL(result, &globals.max_path_buffer);
                    try stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "\n\t\t\t\x1b[31m{s}\x1b[0m{s}", .{config.REMOVING_MESSAGE, noEOL_str}));
                }
            } else {
                try stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "\n\t\t\t{s}{s}", .{config.KEEPING_MESSAGE, results_list.items[0]}));
                for (results_list.items[1..]) |result| {
                    const noEOL_str: []const u8 = removeEOL(result, &globals.max_path_buffer);
                    try stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "\n\t\t\t{s}{s}", .{config.REMOVING_MESSAGE, noEOL_str}));
                }
            }
        } else {
            for (results_list.items) |result| {
                const noEOL_str: []const u8 = removeEOL(result, &globals.max_path_buffer);
                try stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "\n\t\t\t{s}", .{noEOL_str}));
            }
        }
        try stdout_write_flush("\n");
    }
}

/// Prints message with a red "ERROR" on the left
pub fn err(comptime fmt: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    if (try cleanPath(fmt, "\x1b[31m", config.ERROR_MESSAGE, args)) return;
    if (try cleanPath2Strings(fmt, "\x1b[31m", config.ERROR_MESSAGE, args)) return;

    return core(fmt, "\x1b[31m", config.ERROR_MESSAGE, args);
}

pub fn found(comptime fmt: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    if (try cleanPath(fmt, "\x1b[34m", config.FOUND_MESSAGE, args)) return;
    if (try cleanPath2Strings(fmt, "\x1b[34m", config.FOUND_MESSAGE, args)) return;
    return core(fmt, "\x1b[34m", config.FOUND_MESSAGE, args);
}

/// Prints message, increase items count and returns parameter value
pub fn messageSumReturn(return_value: bool, total_items: *u64, comptime process_fn: anytype, comptime fmt: []const u8, args: anytype) !bool {
    try process_fn(fmt , args);
    total_items.* += 1;
    return return_value;
}

/// Prints message with a green "OK" on the left
pub fn ok(comptime fmt: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    if (try cleanPath2Strings(fmt, "\x1b[32m", config.OK_MESSAGE_FILE, args)) return;
    return core(fmt, "\x1b[32m", config.OK_MESSAGE_FILE, args);
}

/// Prints message with a red "REMOVING" on the left
pub fn removing(comptime fmt: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    if (try cleanPath(fmt, "\x1b[31m", config.REMOVING_MESSAGE, args)) return;
    return core(fmt, "\x1b[31m", config.REMOVING_MESSAGE, args);
}

/// Prints results using singular or plural after total
pub fn results(total_items: u64, comptime header_message: []const u8, comptime message_total: []const u8, comptime message_totals: []const u8) !void {
    if (!config.COMPTIME_STDOUT) return;

    return switch (total_items) {
        0    => alignedOk(header_message),
        1    => total(message_total,  .{total_items}),
        else => total(message_totals, .{total_items}),
    };
}

/// Prints a blue "Total" with tabs
fn total(comptime result_type: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    try stdout_write_flush("\n\n\t\t"
        ++ (if (config.COMPTIME_EMOJI_COLOR) "\x1b[36m" else "")
        ++ config.TOTAL_MESSAGE
        ++ (if (config.COMPTIME_EMOJI_COLOR) "\x1b[0m"  else "")
        ++ "\n\t\t\t");

    return stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "{d} {s}\n", .{args[0], result_type}));
}

/// Prints message with a yellow "WARNING" on the left
pub fn warning(comptime fmt: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    if (try cleanPath(fmt,              "\x1b[33m", config.WARNING_MESSAGE, args)) return;
    if (try cleanPath2Strings(fmt,      "\x1b[33m", config.WARNING_MESSAGE, args)) return;
    if (try cleanPathStringInteger(fmt, "\x1b[33m", config.WARNING_MESSAGE, args)) return;

    return core(fmt, "\x1b[33m", config.WARNING_MESSAGE, args);
}

/// Prints the header to stdout
pub fn header(comptime str: []const u8) !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    return stdout_write_flush("\n\t" ++ str ++ "\n");
}

fn cleanPath(comptime fmt: []const u8, comptime ansi_color: []const u8, comptime print_message: []const u8, args: anytype) !bool {
    if (args.len == 1 and @TypeOf(args[0]) == []const u8) {
       // Index of the last EOL character (0 if there is none; then nothing is dropped).
       const noEOL_str: []const u8 = removeEOL(args[0], globals.buffer);
       try stdout_write_flush("\n\t\t");
       try core(fmt, ansi_color, print_message, .{noEOL_str});
       return true;
    }
    return false;
}

fn cleanPath2Strings(comptime fmt: []const u8, comptime ansi_color: []const u8, comptime print_message: []const u8, args: anytype) !bool {
    if (args.len == 2 and @TypeOf(args[0]) == []const u8 and @TypeOf(args[1]) == []const u8) {
        const noEOL_str: []const u8 = removeEOL(args[0], globals.buffer);
        try stdout_write_flush("\n\t\t");
        try core(fmt, ansi_color, print_message, .{noEOL_str, args[1]});
        return true;
    }
    return false;
}

fn cleanPathStringInteger(comptime fmt: []const u8, comptime ansi_color: []const u8, comptime print_message: []const u8, args: anytype) !bool {
    if (args.len == 2 and @TypeOf(args[0]) == []const u8 and (@TypeOf(args[1]) == u32 or @TypeOf(args[1]) == u64)) {
        const noEOL_str: []const u8 = removeEOL(args[0], globals.buffer);
        try stdout_write_flush("\n\t\t");
        try core(fmt, ansi_color, print_message, .{noEOL_str, args[1]});
        return true;
    }
    return false;
}

pub fn stopError(comptime print_message: []const u8) !void {
    return stdout_write_flush(up_clear ++ "\r\t"
        ++ (if (config.COMPTIME_EMOJI_COLOR) "\x1b[31m" else "")
        ++ config.ERROR_MESSAGE
        ++ (if (config.COMPTIME_EMOJI_COLOR) "\x1b[0m" else "")
        ++ print_message);
}

/// Keeps a console that was opened just for this run (double-click) from closing before the output was read
pub fn waitForEnter() !void {
    if (!config.COMPTIME_STDOUT) return;
    try output_mutex.lock(globals.init.io);
    defer output_mutex.unlock(globals.init.io);

    try stdout_write_flush("\n\n");
    if (!config.config_parsed.value.ENTER_TO_QUIT) return;

    try stdout_write_flush(config.QUIT_MESSAGE);

    var stdin = std.Io.File.stdin().reader(globals.init.io, globals.buffer);
    _ = try stdin.interface.take(1);
}

// Prints banner before any processing to provide immediate feedback in slow operations
pub fn banner() !void {
    try stdout_write_flush("\n" ++ (if (config.COMPTIME_EMOJI_COLOR) "🔬\x1b[38;5;255m " else "")
        ++ config.HEADER_START ++ config.COMPTIME_VERSION ++ config.HEADER_END
        ++ (if (config.COMPTIME_EMOJI_COLOR) "\x1b[0m" else "") ++ "\n\n\n");
}

pub fn stopWaitError(comptime print_message: []const u8) !void {
    try stdout_write_flush("\n");
    try stopError(print_message);
    return waitForEnter();
}

fn removeEOL(input: []const u8, buffer: []u8) []const u8 {
    var i: usize = 0;
    for (input) |c| {
        if (c == '\n' or c == '\r') continue;
        buffer[i] = c;
        i += 1;
    }
    return buffer[0..i];
}

/// Prints help and exits
pub fn printHelp() !void { try stdout_write_flush("\x1b[1A" ++ config.HELP ++ "\x1b[1A\x1b[1A"); }

/// Do nothing: version already is on system header
pub fn printVersion() !void {}
