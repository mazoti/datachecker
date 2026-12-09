//! Program-wide shared state, kept in one place to avoid redeclaration.
//!
//! Everything that has a meaningful empty value is initialized statically, so
//! it is safe to read before setup and costs no startup code. Variables left
//! `undefined` must be assigned exactly once in `main`, before any task is
//! spawned.
//!
//! Copyright © 2025-present Marcos Mazoti

const builtin = @import("builtin");
const config  = @import("config");
const std     = @import("std");

/// System exit code: 0 (no problems), 1 (errors), 2 (warnings)
const ExitCode = if (config.COMPTIME_SYSTEM_EXIT_CODE) std.atomic.Value(bool) else void;
pub var exit_warning: ExitCode = if (config.COMPTIME_SYSTEM_EXIT_CODE) .init(false) else {};
pub var exit_error:   ExitCode = if (config.COMPTIME_SYSTEM_EXIT_CODE) .init(false) else {};

/// Removes all cache entries after changing any file/folder
pub var clear_cache:  std.atomic.Value(bool) = .init(false);

/// Process startup data (allocator, io, ...); points at `main`'s parameter
pub var init: *const std.process.Init = undefined;

/// Buffer for storing file paths
pub var max_path_buffer: [std.fs.max_path_bytes]u8 = undefined;

/// The buffer with size specified by config.zig
pub var io_buffer: [config.COMPTIME_IO_BUFFER_SIZE]u8 = undefined;

/// The buffer with size specified by user
pub var buffer: []u8 = &.{};

/// The full path string of the processed input directory
pub var absolute_input_path: []const u8 = "";

/// The processed input directory
pub var input_directory: std.Io.Dir = undefined;

// Prints error, file and line in debug mode
pub inline fn debugPrintError(err: anyerror) void {
    if (!config.COMPTIME_STDOUT) return;

    if (builtin.mode == .debug) {
        std.debug.print("{s}:{d} => {any}\n", .{ @src().file, @src().line, err });
    }
}
