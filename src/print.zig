//! Functions to output data in stdout
//!
//! Copyright © 2025-present Marcos Mazoti

const config  = @import("config");
const globals = @import("globals");
const i18n    = @import("i18n");
const std     = @import("std");

/// Terminal I/O operations
pub var file_writer_stdout:           std.Io.File.Writer = if (config.COMPTIME_STDOUT) undefined else void;
pub var file_writer_stdout_interface: *std.Io.Writer     = if (config.COMPTIME_STDOUT) undefined else void;

var print_mutex: std.Io.Mutex = if (config.COMPTIME_STDOUT) std.Io.Mutex { .state = std.atomic.Value(std.Io.Mutex.State).init(.unlocked) } else void;

/// Moves the cursor one line up and clears that line
const up_clear = "\x1b[1A\x1b[2K";

/// Redirects output to stdout
fn stdout_write_flush(str: []const u8) !void {
    if (!config.COMPTIME_STDOUT) return;
    try file_writer_stdout.interface.writeAll(str);
    return file_writer_stdout.interface.flush();
}

/// Redirects output to stdout
pub fn stdout(str: []const u8) !void {
    if (!config.COMPTIME_STDOUT) return;
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    return stdout_write_flush(str);
}

// Prints spaces and a colored (or not) status
fn alignedCore(message: []const u8, comptime status_message: []const u8, comptime color_code: []const u8) !void {
    try stdout_write_flush(try std.fmt.bufPrint(&globals.max_path_buffer, "\t{s}{s}", .{up_clear, message}));

    if (i18n.ALIGNED_SPACES > message.len) {
        for (0..(i18n.ALIGNED_SPACES - message.len)) |_| { _ = try stdout_write_flush(" "); }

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

    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    return alignedCore(message, i18n.DISABLED_MESSAGE, "31");
}

/// Prints message with aligned "OK" status (moves cursor up and clears line)
pub fn alignedOk(message: []const u8) !void {
    if (!config.COMPTIME_STDOUT) return;
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    return alignedCore(message, i18n.OK_MESSAGE, "32");
}

/// Prints message with a green "CHECK" on the left
pub fn check(comptime fmt: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    if (try cleanPath(fmt, "\x1b[32m", i18n.CHECK_MESSAGE, args)) return;
    if (try cleanPath2Strings(fmt, "\x1b[32m", i18n.CHECK_MESSAGE, args)) return;
    return core(fmt, "\x1b[32m", i18n.CHECK_MESSAGE, args);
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
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    for (duplicates.items) |results_list| {
        const stat: std.Io.File.Stat = cache.get(results_list.items[0]) orelse try std.Io.Dir.cwd().statFile(globals.init.io, results_list.items[0], .{});

        const plural: []const u8 = if (stat.size == 1) "byte:" else "bytes:";
        try stdout_write_flush(if (config.COMPTIME_EMOJI_COLOR) try std.fmt.bufPrint(globals.buffer, "\n\t\t\x1b[33m{} {s}\x1b[0m\n", .{ stat.size, plural })
            else try std.fmt.bufPrint(globals.buffer, "\n\t\t{} {s}\n", .{ stat.size, plural }));

        if (remove_duplicate) {
            // Does not remove first item
            if (config.COMPTIME_EMOJI_COLOR) {
                try stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "\n\t\t\t\x1b[32m{s}\x1b[0m{s}", .{i18n.KEEPING_MESSAGE, results_list.items[0]}));
                for (results_list.items[1..]) |result| {
                    const noEOL_str: []const u8 = removeEOL(result, &globals.max_path_buffer);
                    try stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "\n\t\t\t\x1b[31m{s}\x1b[0m{s}", .{i18n.REMOVING_MESSAGE, noEOL_str}));
                }
            } else {
                try stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "\n\t\t\t{s}{s}", .{i18n.KEEPING_MESSAGE, results_list.items[0]}));
                for (results_list.items[1..]) |result| {
                    const noEOL_str: []const u8 = removeEOL(result, &globals.max_path_buffer);
                    try stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "\n\t\t\t{s}{s}", .{i18n.REMOVING_MESSAGE, noEOL_str}));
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
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    if (try cleanPath(fmt, "\x1b[31m", i18n.ERROR_MESSAGE, args)) return;
    if (try cleanPath2Strings(fmt, "\x1b[31m", i18n.ERROR_MESSAGE, args)) return;

    return core(fmt, "\x1b[31m", i18n.ERROR_MESSAGE, args);
}

pub fn found(comptime fmt: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    if (try cleanPath(fmt, "\x1b[34m", i18n.FOUND_MESSAGE, args)) return;
    if (try cleanPath2Strings(fmt, "\x1b[34m", i18n.FOUND_MESSAGE, args)) return;
    return core(fmt, "\x1b[34m", i18n.FOUND_MESSAGE, args);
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
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    if (try cleanPath2Strings(fmt, "\x1b[32m", i18n.OK_MESSAGE_FILE, args)) return;
    return core(fmt, "\x1b[32m", i18n.OK_MESSAGE_FILE, args);
}

/// Prints message with a red "REMOVING" on the left
pub fn removing(comptime fmt: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    if (try cleanPath(fmt, "\x1b[31m", i18n.REMOVING_MESSAGE, args)) return;
    return core(fmt, "\x1b[31m", i18n.REMOVING_MESSAGE, args);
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
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    try stdout_write_flush("\n\n\t\t"
        ++ (if (config.COMPTIME_EMOJI_COLOR) "\x1b[36m")
        ++ i18n.TOTAL_MESSAGE
        ++ (if (config.COMPTIME_EMOJI_COLOR) "\x1b[0m")
        ++ "\n\t\t\t");

    return stdout_write_flush(try std.fmt.bufPrint(globals.buffer, "{d} {s}\n", .{args[0], result_type}));
}

/// Prints message with a yellow "WARNING" on the left
pub fn warning(comptime fmt: []const u8, args: anytype) !void {
    if (!config.COMPTIME_STDOUT) return;
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    if (try cleanPath(fmt,              "\x1b[33m", i18n.WARNING_MESSAGE, args)) return;
    if (try cleanPath2Strings(fmt,      "\x1b[33m", i18n.WARNING_MESSAGE, args)) return;
    if (try cleanPathStringInteger(fmt, "\x1b[33m", i18n.WARNING_MESSAGE, args)) return;

    return core(fmt, "\x1b[33m", i18n.WARNING_MESSAGE, args);
}

/// Prints the header to stdout
pub fn header(comptime str: []const u8) !void {
    if (!config.COMPTIME_STDOUT) return;
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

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
        ++ i18n.ERROR_MESSAGE
        ++ (if (config.COMPTIME_EMOJI_COLOR) "\x1b[0m" else "")
        ++ print_message);
}

/// Keeps a console that was opened just for this run (double-click) from closing before the output was read
pub fn waitForEnter() !void {
    if (!config.COMPTIME_STDOUT) return;
    try print_mutex.lock(globals.init.io);
    defer print_mutex.unlock(globals.init.io);

    try stdout_write_flush("\n\n");
    if (!globals.config_parsed.value.ENTER_TO_QUIT) return;

    try stdout_write_flush(i18n.QUIT_MESSAGE);

    var stdin = std.Io.File.stdin().reader(globals.init.io, globals.buffer);
    _ = try stdin.interface.take(1);
}

// Prints banner before any processing to provide immediate feedback in slow operations
pub fn banner() !void {
    try stdout_write_flush("\n" ++ (if (config.COMPTIME_EMOJI_COLOR) "🔬\x1b[38;5;255m " else "")
        ++ i18n.HEADER_START ++ config.COMPTIME_VERSION ++ i18n.HEADER_END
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
pub fn printHelp() !void { try stdout_write_flush("\x1b[1A" ++ i18n.HELP ++ "\x1b[1A\x1b[1A"); }

/// Do nothing: version already is on system header
pub fn printVersion() !void {}
