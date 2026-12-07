//! Program-wide shared state, kept in one place to avoid redeclaration.
//!
//! Everything that has a meaningful empty value is initialized statically, so
//! it is safe to read before setup and costs no startup code. Variables left
//! `undefined` must be assigned exactly once in `main`, before any task is
//! spawned.
//!
//! Copyright © 2025-present Marcos Mazoti

const config = @import("config");
const std    = @import("std");

// Prevents bugs with odd sizes of buffer
pub var buffer_size:  usize = 0;
pub var buffer_total: usize = 0;

/// System exit code: 0 (no problems), 1 (errors), 2 (warnings)
const ExitCode = if (config.COMPTIME_SYSTEM_EXIT_CODE) std.atomic.Value(bool) else void;
pub var exit_warning: ExitCode = if (config.COMPTIME_SYSTEM_EXIT_CODE) .init(false) else {};
pub var exit_error:   ExitCode = if (config.COMPTIME_SYSTEM_EXIT_CODE) .init(false) else {};

/// Removes all cache entries after changing any file/folder
pub var clear_cache:  std.atomic.Value(bool) = .init(false);

/// The processed input directory
pub var input_directory: std.Io.Dir = undefined;

/// Memory max usage
pub var memory_limit: usize = 0;

/// Parallel synchronization
pub var mutex:     std.Io.Mutex     = std.Io.Mutex {.state = std.atomic.Value(std.Io.Mutex.State).init(.unlocked)};
pub var semaphore: std.Io.Semaphore = .{};
pub var group:     std.Io.Group     = .init;

/// Nanoseconds since 1970
pub var now: std.Io.Timestamp = .zero;

/// Process startup data (allocator, io, ...); points at `main`'s parameter
pub var init: *const std.process.Init = undefined;

/// The full path string of the processed input directory
pub var absolute_input_path: []const u8 = "";

/// The buffer with size specified by user
pub var buffer: []u8 = &.{};

/// The buffer with size specified by config.zig
pub var io_buffer: [config.COMPTIME_IO_BUFFER_SIZE]u8 = undefined;

/// Buffer for storing file paths
pub var max_path_buffer: [std.fs.max_path_bytes]u8 = undefined;
