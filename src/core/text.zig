//!
//!
//!
//!

const ahocorasick   = @import("ahocorasick");
const config        = @import("config");
const core          = @import("core.zig");
const globals       = @import("globals");
const data_iterator = @import("data_iterator");
const output        = @import("output");
const std           = @import("std");

const LINE_TERMINATORS = if (config.COMPTIME_END_OF_LINE) [_][]const u8{
    "\r\n",  // CRLF: Windows, DOS, OS/2, CP/M, Atari TOS, Symbian, HTTP/SMTP/FTP/MIME
    "\n\r",  // LF+CR: Acorn BBC / RISC OS spooled text
    "\n",    // LF: Linux, macOS, BSD, Android, Amiga, BeOS, RISC OS
    "\r",    // CR: classic Mac OS, Commodore, TRS-80, ZX Spectrum, OS-9
} else void;

/// Text files extensions
const TEXT_EXTENSIONS = if (config.COMPTIME_END_OF_LINE or config.COMPTIME_UTF8_ENCODING) std.StaticStringMap([]const u8).initComptime(.{
    .{ ".adoc"          , "" },
    .{ ".asm"           , "" },
    .{ ".ass"           , "" },
    .{ ".atom"          , "" },
    .{ ".awk"           , "" },
    .{ ".bas"           , "" },
    .{ ".bash"          , "" },
    .{ ".bat"           , "" },
    .{ ".c"             , "" },
    .{ ".cc"            , "" },
    .{ ".cfg"           , "" },
    .{ ".cjs"           , "" },
    .{ ".clj"           , "" },
    .{ ".cmake"         , "" },
    .{ ".cmd"           , "" },
    .{ ".cob"           , "" },
    .{ ".conf"          , "" },
    .{ ".config"        , "" },
    .{ ".cpp"           , "" },
    .{ ".cs"            , "" },
    .{ ".csproj"        , "" },
    .{ ".css"           , "" },
    .{ ".csv"           , "" },
    .{ ".cxx"           , "" },
    .{ ".dart"          , "" },
    .{ ".diff"          , "" },
    .{ ".dockerignore"  , "" },
    .{ ".editorconfig"  , "" },
    .{ ".el"            , "" },
    .{ ".env"           , "" },
    .{ ".erl"           , "" },
    .{ ".ex"            , "" },
    .{ ".exs"           , "" },
    .{ ".f90"           , "" },
    .{ ".fish"          , "" },
    .{ ".fs"            , "" },
    .{ ".gcode"         , "" },
    .{ ".geojson"       , "" },
    .{ ".gitattributes" , "" },
    .{ ".gitignore"     , "" },
    .{ ".go"            , "" },
    .{ ".gpx"           , "" },
    .{ ".gql"           , "" },
    .{ ".gradle"        , "" },
    .{ ".graphql"       , "" },
    .{ ".groovy"        , "" },
    .{ ".h"             , "" },
    .{ ".hpp"           , "" },
    .{ ".hs"            , "" },
    .{ ".htm"           , "" },
    .{ ".html"          , "" },
    .{ ".ics"           , "" },
    .{ ".ini"           , "" },
    .{ ".java"          , "" },
    .{ ".jl"            , "" },
    .{ ".js"            , "" },
    .{ ".json"          , "" },
    .{ ".jsonl"         , "" },
    .{ ".jsx"           , "" },
    .{ ".kml"           , "" },
    .{ ".kt"            , "" },
    .{ ".kts"           , "" },
    .{ ".ldif"          , "" },
    .{ ".less"          , "" },
    .{ ".lisp"          , "" },
    .{ ".lock"          , "" },
    .{ ".log"           , "" },
    .{ ".lrc"           , "" },
    .{ ".lua"           , "" },
    .{ ".m"             , "" },
    .{ ".map"           , "" },
    .{ ".markdown"      , "" },
    .{ ".md"            , "" },
    .{ ".mjs"           , "" },
    .{ ".mk"            , "" },
    .{ ".ml"            , "" },
    .{ ".mm"            , "" },
    .{ ".ndjson"        , "" },
    .{ ".nfo"           , "" },
    .{ ".nim"           , "" },
    .{ ".opml"          , "" },
    .{ ".org"           , "" },
    .{ ".pas"           , "" },
    .{ ".patch"         , "" },
    .{ ".php"           , "" },
    .{ ".pl"            , "" },
    .{ ".plist"         , "" },
    .{ ".pm"            , "" },
    .{ ".po"            , "" },
    .{ ".pot"           , "" },
    .{ ".properties"    , "" },
    .{ ".proto"         , "" },
    .{ ".ps"            , "" },
    .{ ".ps1"           , "" },
    .{ ".psm1"          , "" },
    .{ ".py"            , "" },
    .{ ".pyw"           , "" },
    .{ ".r"             , "" },
    .{ ".rb"            , "" },
    .{ ".reg"           , "" },
    .{ ".resx"          , "" },
    .{ ".rs"            , "" },
    .{ ".rss"           , "" },
    .{ ".rst"           , "" },
    .{ ".rtf"           , "" },
    .{ ".s"             , "" },
    .{ ".sass"          , "" },
    .{ ".scala"         , "" },
    .{ ".scm"           , "" },
    .{ ".scss"          , "" },
    .{ ".sh"            , "" },
    .{ ".sln"           , "" },
    .{ ".sql"           , "" },
    .{ ".srt"           , "" },
    .{ ".ssa"           , "" },
    .{ ".strings"       , "" },
    .{ ".sub"           , "" },
    .{ ".svelte"        , "" },
    .{ ".svg"           , "" },
    .{ ".swift"         , "" },
    .{ ".tcl"           , "" },
    .{ ".tex"           , "" },
    .{ ".text"          , "" },
    .{ ".toml"          , "" },
    .{ ".tsv"           , "" },
    .{ ".tsx"           , "" },
    .{ ".tx"            , "" },
    .{ ".txt"           , "" },
    .{ ".vb"            , "" },
    .{ ".vbs"           , "" },
    .{ ".vcf"           , "" },
    .{ ".vcxproj"       , "" },
    .{ ".vtt"           , "" },
    .{ ".vue"           , "" },
    .{ ".wsdl"          , "" },
    .{ ".xhtml"         , "" },
    .{ ".xml"           , "" },
    .{ ".xsd"           , "" },
    .{ ".xsl"           , "" },
    .{ ".xslt"          , "" },
    .{ ".yaml"          , "" },
    .{ ".yml"           , "" },
    .{ ".zig"           , "" },
    .{ ".zsh"           , "" },
}) else void;

///
pub fn endOfLine(total_items: *u64) !bool {
    // Initializes Aho-Corasick trie
    var ac: ahocorasick.AhoCorasick = try ahocorasick.AhoCorasick.initEmpty(globals.init.arena.allocator());
    defer ac.deinit();

    var terminator_found: bool = false;
    for (LINE_TERMINATORS) |terminator| {
        if (std.mem.eql(u8, terminator, config.config_parsed.value.EOL_CHARS)) {
            terminator_found = true;
            continue;
        }

        try ac.add(terminator);
    }

    if (!terminator_found) return eol_error(true, config.END_OF_LINE_ERROR, .{});

    // Set failure links
    try ac.configure();

    var fi: data_iterator.FileIterator = try data_iterator.FileIterator.init();
    defer fi.deinit();

    while (try fi.next(total_items)) |entry| {
        const lowercase_extension = core.getExtensionLowercase(entry.path) orelse continue;

        if (TEXT_EXTENSIONS.has(lowercase_extension)) {
            checkEOL(.{entry.path, total_items, &ac}) catch |err| switch (err) {
                error.AccessDenied => return eol_error(false, config.ERROR_ACCESS_DENIED_PATH, .{entry.path}),
                error.FileNotFound => return eol_error(false, config.ERROR_READING_FILE, .{entry.path}),
                else => {
                    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
                    return err;
                },
            };
        }
    }

    return false;
}

fn eol_error(ret_value: bool, comptime fmt_msg: []const u8, args: anytype) !bool {
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.end_of_line, config.Status.ERROR, fmt_msg, args);
    try output.err(fmt_msg, args);
    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
    return ret_value;
}

fn eol_warning(args: anytype) !void {
    if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
    args[1].* += 1;
    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.end_of_line, config.Status.WARNING, config.END_OF_LINE_WARNING, .{args[0]});
    return output.warning(config.END_OF_LINE_WARNING, .{args[0]});
}

/// Scans file contents for
fn checkEOL(args: anytype) !void {
    const input_file: std.Io.File = try std.Io.Dir.cwd().openFile(globals.init.io, args[0],
        .{.mode = .read_only, .lock = .shared});
    defer input_file.close(globals.init.io);

    args[2].start();

    var file_reader: std.Io.File.Reader = input_file.reader(globals.init.io, globals.buffer);

    while (true) {
        const chunk: []u8 = file_reader.interface.take(config.config_parsed.value.BUFFER_SIZE)
            catch |err| switch (err) {
                error.EndOfStream => {
                    if (!args[2].containsBuffer(file_reader.interface.buffer[0..file_reader.interface.end])) return;
                    return eol_warning(args);
                },
                else => return err,
            };

        if (args[2].containsBuffer(chunk[0..chunk.len])) return eol_warning(args);
    }

    std.debug.panic("SHOULD NEVER PASS HERE");
}

///
pub fn utf8Encoding(args: anytype) !bool {
    const lowercase_extension = core.getExtensionLowercase(args[0]) orelse return false;
    if (!TEXT_EXTENSIONS.has(lowercase_extension)) return false;

    const file_contents: []u8 = std.Io.Dir.cwd().readFileAlloc(globals.init.io, args[0], globals.init.arena.allocator(),
        std.Io.Limit.limited64(globals.memory_limit)) catch |err| {
                core.debugPrintError(err);

                if (err == error.StreamTooLong) {
                    if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.utf8_encoding, config.Status.ERROR, config.ERROR_STREAM_TOO_LONG, .{args[0]});
                    try core.exitCodeFn(args[1], output.err, config.ERROR_STREAM_TOO_LONG, .{args[0]});
                    return false;
                }

                if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_error.store(true, .monotonic);
                return err;
          };
    defer globals.init.arena.allocator().free(file_contents);

    if (!std.unicode.utf8ValidateSlice(file_contents)) {
        if (config.COMPTIME_SYSTEM_EXIT_CODE) globals.exit_warning.store(true, .monotonic);
        if (config.COMPTIME_JSON_OUTPUT) try output.add(&output.output_results.utf8_encoding, config.Status.WARNING, config.UTF8_ENCODING_WARNING, .{args[0]});
        return output.messageSumReturn(true, args[1], output.warning, config.UTF8_ENCODING_WARNING, .{args[0]});
    }
    return false;
}
