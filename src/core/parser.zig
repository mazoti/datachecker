//! Validates files by attempting to parse or decompress them
//!
//! Copyright © 2025-present Marcos Mazoti

const config  = @import("config");
const core    = @import("core.zig");
const globals = @import("globals");
const output  = @import("output");
const std     = @import("std");

/// Parses files according to extension
pub fn parseFiles(args: anytype) !bool {
    if (args[0].len >= 7) {
        if (std.ascii.eqlIgnoreCase(args[0][args[0].len - 7 ..], ".tar.gz")) return decompressTARGZ(args);
        if (std.ascii.eqlIgnoreCase(args[0][args[0].len - 7 ..], ".tar.xz")) return decompressTARXZ(args);

        if (args[0].len >= 8 and std.ascii.eqlIgnoreCase(args[0][args[0].len - 8 ..], ".tar.zst"))  return decompressTARZST(args);
        if (args[0].len >= 9 and std.ascii.eqlIgnoreCase(args[0][args[0].len - 9 ..], ".tar.lzma")) return decompressTARLZMA(args);
    }

    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".gz"))   return decompressGZ(args);
    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".tgz"))  return decompressTARGZ(args);

    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".lzma")) return decompressLZMA(args);

    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".xz"))   return decompressXZ(args);
    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".txz"))  return decompressTARXZ(args);

    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".zst"))  return decompressZST(args);
    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".tzst")) return decompressTARZST(args);

    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".jar"))  return decompressZIP(args);
    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".zip"))  return decompressZIP(args);

    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".zlib")) return decompressZLIB(args);
    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".json")) return parseJSON(args);
    if (std.ascii.eqlIgnoreCase(std.fs.path.extension(args[0]), ".tar"))  return parseTAR(args);

    return false;
}

/// Prints error, set globals state and exits true
fn parseError(args: anytype, err: anytype) !bool {
    core.debugPrintError(err);
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.parse_files, config.Status.ERROR, config.PARSE_FILES_ERROR, .{args[0]});
    try core.exitCodeFn(args[1], output.err, config.PARSE_FILES_ERROR, .{args[0]});
    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
    return true;
}

/// Prints Stream Too Long Error, set globals state and exits error
fn parseStreamTooLongError(args: anytype, err: anytype) !bool {
    core.debugPrintError(err);

    if (err == error.StreamTooLong) {
        if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.parse_files, config.Status.ERROR, config.ERROR_STREAM_TOO_LONG, .{args[0]});
        try core.exitCodeFn(args[1], output.err, config.ERROR_STREAM_TOO_LONG, .{args[0]});
        return true;
    }

    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
    return err;
}

/// Parses a JSON file and returns false if no errors were found
fn parseJSON(args: anytype) !bool {
    const file_contents: []u8 = std.Io.Dir.cwd().readFileAlloc(globals.init.io, args[0], globals.init.arena.allocator(),
        std.Io.Limit.limited64(globals.memory_limit)) catch |err| {
            return parseStreamTooLongError(args, err);
        };
    defer globals.init.arena.allocator().free(file_contents);

    var parsed: std.json.Parsed(std.json.Value) = std.json.parseFromSlice(std.json.Value, globals.init.arena.allocator(),
    file_contents, .{}) catch |err| {
        return parseError(args, err);
    };
    defer parsed.deinit();

    return parse_ok(args);
}

/// Parses a TAR file and returns false if no errors were found
fn parseTAR(args: anytype) !bool {
    const file_contents: []u8 = std.Io.Dir.cwd().readFileAlloc(globals.init.io, args[0], globals.init.arena.allocator(),
        std.Io.Limit.limited64(globals.memory_limit)) catch |err| {
            return parseStreamTooLongError(args, err);
        };
    defer globals.init.arena.allocator().free(file_contents);

    return parseTarRAM(args, file_contents);
}

/// Parses a TAR file already in RAM
fn parseTarRAM(args: anytype, file_contents: []const u8) !bool {
    var name_buffer: [std.fs.max_path_bytes]u8 = undefined;
    var link_buffer: [std.fs.max_path_bytes]u8 = undefined;

    // Parse the archive directly from memory.
    var reader = std.Io.Reader.fixed(file_contents);
    var iterator = std.tar.Iterator.init(&reader, .{
          .file_name_buffer = &name_buffer,
          .link_name_buffer = &link_buffer,
    });

    while (iterator.next()) |maybe_entry| {
        const entry = maybe_entry orelse break;
        if (entry.kind != .file) continue;
    } else |err| {
        return parseError(args, err);
    }

    return parse_ok(args);
}

/// Decompress a .tar.gz file and returns false if no errors were found
fn decompressTARGZ(args: anytype) !bool {
    const file_contents: []u8 = std.Io.Dir.cwd().readFileAlloc(globals.init.io, args[0], globals.init.arena.allocator(),
        std.Io.Limit.limited64(globals.memory_limit)) catch |err| {
            return parseStreamTooLongError(args, err);
        };
    defer globals.init.arena.allocator().free(file_contents);

    // Create a reader over the compressed data
    var reader = std.Io.Reader.fixed(file_contents);

    // Gzip requires a sliding-window buffer.
    var window: [std.compress.flate.max_window_len]u8 = undefined;
    var decompressor: std.compress.flate.Decompress = .init(&reader, .gzip, &window);

    // Decompress into an allocated RAM buffer.
    const data = decompressor.reader.allocRemaining(globals.init.arena.allocator(), .limited(globals.memory_limit)) catch |err| {
        return parseError(args, err);
    };
    defer globals.init.arena.allocator().free(data);

    return parseTarRAM(args, data);
}

/// Decompress a GZ file and returns false if no errors were found
fn decompressGZ(args: anytype) !bool {
    const file_contents: []u8 = std.Io.Dir.cwd().readFileAlloc(globals.init.io, args[0], globals.init.arena.allocator(),
        std.Io.Limit.limited64(globals.memory_limit)) catch |err| {
            return parseStreamTooLongError(args, err);
        };
    defer globals.init.arena.allocator().free(file_contents);

    // Create a reader over the compressed data.
    var reader = std.Io.Reader.fixed(file_contents);

    // Gzip requires a sliding-window buffer.
    var window: [std.compress.flate.max_window_len]u8 = undefined;
    var decompressor: std.compress.flate.Decompress = .init(&reader, .gzip, &window);

    // Decompress into an allocated RAM buffer.
    const data = decompressor.reader.allocRemaining(globals.init.arena.allocator(), .limited(globals.memory_limit)) catch |err| {
        return parseError(args, err);
    };
    defer globals.init.arena.allocator().free(data);

    return parse_ok(args);
}

/// Decompress a .tar.lzma file and returns false if no errors were found
fn decompressTARLZMA(args: anytype) !bool {
    const file = try std.Io.Dir.cwd().openFile(globals.init.io, args[0], .{});
    defer file.close(globals.init.io);

    var stream = file.reader(globals.init.io, &globals.io_buffer);

    // Initialize the LZMA decompressor.
    var decompressor = std.compress.lzma.Decompress.initOptions(&stream.interface, globals.init.arena.allocator(), &.{}, .{}, globals.memory_limit) catch |err| {
        return parseError(args, err);
    };
    defer decompressor.deinit();

    // Decompress into an allocated RAM buffer
    const file_contents: []u8 = decompressor.reader.allocRemaining(globals.init.arena.allocator(), .limited(globals.memory_limit)) catch |err| {
        return parseError(args, err);
    };
    defer globals.init.arena.allocator().free(file_contents);

    return parseTarRAM(args, file_contents);
}

/// Decompress a LZMA file and returns false if no errors were found
fn decompressLZMA(args: anytype) !bool {
    const file = try std.Io.Dir.cwd().openFile(globals.init.io, args[0], .{});
    defer file.close(globals.init.io);

    var stream = file.reader(globals.init.io, &globals.io_buffer);

    // Initialize the LZMA decompressor.
    var decompressor = std.compress.lzma.Decompress.initOptions(&stream.interface, globals.init.arena.allocator(), &.{}, .{}, globals.memory_limit) catch |err| {
        return parseError(args, err);
    };
    defer decompressor.deinit();

    // Decompress into an allocated RAM buffer
    const file_contents: []u8 = decompressor.reader.allocRemaining(globals.init.arena.allocator(), .limited(globals.memory_limit)) catch |err| {
        return parseError(args, err);
    };
    defer globals.init.arena.allocator().free(file_contents);

    return parse_ok(args);
}

/// Decompress a .tar.xz file and returns false if no errors were found
fn decompressTARXZ(args: anytype) !bool {
    const file_contents: []u8 = std.Io.Dir.cwd().readFileAlloc(globals.init.io, args[0], globals.init.arena.allocator(),
        std.Io.Limit.limited64(globals.memory_limit)) catch |err| {
            return parseStreamTooLongError(args, err);
        };
    defer globals.init.arena.allocator().free(file_contents);

    // Create a reader over the compressed data.
    var reader = std.Io.Reader.fixed(file_contents);

    // Initialize the standard-library XZ decompressor.
    var decompressor = std.compress.xz.Decompress.init(&reader, globals.init.arena.allocator(), &.{}) catch |err| {
        return parseError(args, err);
    };
    defer decompressor.deinit();

    // Decompress everything into a RAM buffer.
    const data = decompressor.reader.allocRemaining(globals.init.arena.allocator(), .limited(globals.memory_limit)) catch |err| {
        return parseError(args, err);
    };
    defer globals.init.arena.allocator().free(data);

    return parseTarRAM(args, data);
}

/// Decompress a XZ file and returns false if no errors were found
fn decompressXZ(args: anytype) !bool {
    const file_contents: []u8 = std.Io.Dir.cwd().readFileAlloc(globals.init.io, args[0], globals.init.arena.allocator(),
        std.Io.Limit.limited64(globals.memory_limit)) catch |err| {
            return parseStreamTooLongError(args, err);
        };
    defer globals.init.arena.allocator().free(file_contents);

    // Create a reader over the compressed data.
    var reader = std.Io.Reader.fixed(file_contents);

    // Initialize the standard-library XZ decompressor.
    var decompressor = std.compress.xz.Decompress.init(&reader, globals.init.arena.allocator(), &.{}) catch |err| {
        return parseError(args, err);
    };
    defer decompressor.deinit();

    // Decompress everything into a RAM buffer.
    const data = decompressor.reader.allocRemaining(globals.init.arena.allocator(), .limited(globals.memory_limit)) catch |err| {
        return parseError(args, err);
    };
    defer globals.init.arena.allocator().free(data);

    return parse_ok(args);
}

/// Decompress a ZIP file and returns false if no errors were found
fn decompressZIP(args: anytype) !bool {
    const file = try std.Io.Dir.cwd().openFile(globals.init.io, args[0], .{});
    defer file.close(globals.init.io);

    var stream = file.reader(globals.init.io, &globals.io_buffer);

    var iterator = std.zip.Iterator.init(&stream) catch |err| {
        return parseError(args, err);
    };

    while (iterator.next()) |maybe_entry| {
        const entry = maybe_entry orelse break;

        if (entry.uncompressed_size > globals.memory_limit) return parseError(args, error.EntryTooLarge);

        const size: usize = @intCast(entry.uncompressed_size);

        const output_data = try globals.init.arena.allocator().alloc(u8, size);
        defer globals.init.arena.allocator().free(output_data);

        // Read the local file header.
        try stream.seekTo(entry.file_offset);

        const header = try stream.interface.takeStruct(std.zip.LocalFileHeader, .little);

        if (!std.mem.eql(u8, &header.signature, &std.zip.local_file_header_sig)) {
            return parseError(args, error.BadLocalHeader);
        }

        if (@as(u32, header.filename_len) != entry.filename_len) return parseError(args, error.BadLocalHeader);

        // Skip the local header, filename, and extra fields.
        const data_offset = entry.file_offset + @sizeOf(std.zip.LocalFileHeader) + @as(u64, header.filename_len) + @as(u64, header.extra_len);
        try stream.seekTo(data_offset);

        // Write decompressed bytes directly to RAM.
        var writer = std.Io.Writer.fixed(output_data);

        switch (entry.compression_method) {
            .store => try stream.interface.streamExact64(&writer, entry.uncompressed_size),
            .deflate => {
                var flate_buffer: [std.compress.flate.max_window_len]u8 = undefined;
                var decompressor: std.compress.flate.Decompress = .init(&stream.interface, .raw, &flate_buffer);

                try decompressor.reader.streamExact64(&writer, entry.uncompressed_size);
            },
            else => return parseError(args, error.UnsupportedCompressionMethod),
        }

        // Verify the uncompressed data's CRC-32.
        var crc: std.hash.Crc32 = .init();
        crc.update(output_data);

        if (crc.final() != entry.crc32) return parseError(args, error.BadCrc);
    } else |err| {
        return parseError(args, err);
    }

    return parse_ok(args);
}

/// Decompress a ZLIB file and returns false if no errors were found
fn decompressZLIB(args: anytype) !bool {
    const file = try std.Io.Dir.cwd().openFile(globals.init.io, args[0], .{});
    defer file.close(globals.init.io);

    var stream = file.reader(globals.init.io, &globals.io_buffer);

    // Allocate the DEFLATE history window.
    var decompress_buffer: [std.compress.flate.max_window_len]u8 = undefined;

    // Initialize the ZLIB-wrapped DEFLATE decompressor.
    var decompressor = std.compress.flate.Decompress.init(&stream.interface, .zlib, &decompress_buffer);

    // Decompress into RAM
    const file_contents: []u8 = decompressor.reader.allocRemaining(globals.init.arena.allocator(), .limited(globals.memory_limit)) catch |err| {
        return parseError(args, err);
    };
    defer globals.init.arena.allocator().free(file_contents);

    return parse_ok(args);
}

/// Decompress a .tar.zst file and returns false if no errors were found
fn decompressTARZST(args: anytype) !bool {
    const file = try std.Io.Dir.cwd().openFile(globals.init.io, args[0], .{});
    defer file.close(globals.init.io);

    var stream = file.reader(globals.init.io, &globals.io_buffer);

    // Accumulate decompressed data in RAM
    var output_data: std.Io.Writer.Allocating = .init(globals.init.arena.allocator());
    defer output_data.deinit();

    var decompressor = std.compress.zstd.Decompress.init(&stream.interface, &.{}, .{});

    // Decompress until the input stream ends.
    _ = decompressor.reader.streamRemaining(&output_data.writer) catch |err| {
        return parseError(args, err);
    };

    return parseTarRAM(args, output_data.written());
}

/// Decompress a ZST file and returns false if no errors were found
fn decompressZST(args: anytype) !bool {
    const file = try std.Io.Dir.cwd().openFile(globals.init.io, args[0], .{});
    defer file.close(globals.init.io);

    var stream = file.reader(globals.init.io, &globals.io_buffer);

    // Accumulate decompressed data in RAM
    var output_data: std.Io.Writer.Allocating = .init(globals.init.arena.allocator());
    defer output_data.deinit();

    var decompressor = std.compress.zstd.Decompress.init(&stream.interface, &.{}, .{});

    // Decompress until the input stream ends.
    _ = decompressor.reader.streamRemaining(&output_data.writer) catch |err| {
        return parseError(args, err);
    };

    return parse_ok(args);
}

fn parse_ok(args: anytype) !bool {
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.parse_files, config.Status.OK, "{s}", .{args[0]});
    try output.stdout("\n\t\t");
    try output.ok("{s}", .{args[0]});
    return false;
}
