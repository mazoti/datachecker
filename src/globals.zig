//! Program-wide shared state, kept in one place to avoid redeclaration.
//!
//! Everything that has a meaningful empty value is initialized statically, so
//! it is safe to read before setup and costs no startup code. Variables left
//! `undefined` must be assigned exactly once in `main`, before any task is
//! spawned.
//!
//! Copyright © 2025-present Marcos Mazoti

const ahocorasick = @import("ahocorasick");
const config      = @import("config");
const std         = @import("std");

/// Hash map type for caching file stats
pub const FileStatMap: type = std.StringHashMap(std.Io.File.Stat);

// Prevents bugs with odd sizes of buffer
pub var buffer_size:  usize = 0;
pub var buffer_total: usize = 0;

/// Default configurations parsed from JSON
pub var config_parsed: std.json.Parsed(config.Config) = undefined;
pub var config_file:   []const u8                     = "";

/// System exit code: 0 (no problems), 1 (errors), 2 (warnings)
pub var exit_warning: std.atomic.Value(bool) = .init(false);
pub var exit_error:   std.atomic.Value(bool) = .init(false);

/// Removes all cache entries after changing any file/folder
pub var clear_cache:  std.atomic.Value(bool) = .init(false);

/// Global hash map instance for caching file stats
pub var file_stats: FileStatMap = undefined;

/// Global hash map instance for caching directory items count
pub var dir_count: std.StringHashMap(usize) = undefined;

/// AC trie with patterns used to ignore paths
pub var ignore_path_patterns: ahocorasick.AhoCorasick = undefined;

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

/// JSON output data file
pub var output_results: config.Output = undefined;

/// The full path string of the processed input directory
pub var absolute_input_path: []const u8 = "";

/// The buffer with size specified by user
pub var buffer: []u8 = &.{};

/// The buffer with size specified by config.zig
pub var io_buffer: [config.COMPTIME_IO_BUFFER_SIZE]u8 = undefined;

/// Buffer for storing file paths
pub var max_path_buffer: [std.fs.max_path_bytes]u8 = undefined;

/// Allowed owner GIDs; zero-sized when the feature is compiled out
pub var ownership_GID: if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) std.AutoHashMapUnmanaged(u32, void)
    else void = if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) .empty else {};

/// Allowed owner UIDs; zero-sized when the feature is compiled out
pub var ownership_UID: if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) std.AutoHashMapUnmanaged(u32, void)
    else void = if (config.COMPTIME_OWNERSHIPS_PERMISSIONS) .empty else {};
