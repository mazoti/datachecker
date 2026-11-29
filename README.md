<h1 align="center">
  <img src="resources/logo-readme.png" alt="DataChecker" width="240">
</h1>

<p align="center">
  <strong>Audit a folder tree for duplicates, leftovers, leaked secrets and data-quality problems.</strong><br>
  One small command-line binary. No runtime, no dependencies.
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/github/license/mazoti/datachecker?style=flat-square"></a>
  <img alt="Version 0.3.1" src="https://img.shields.io/badge/version-0.3.1-blue?style=flat-square">
  <a href="build.zig.zon"><img alt="Built with Zig" src="https://img.shields.io/badge/built%20with-Zig-f7a41d?style=flat-square&amp;logo=zig&amp;logoColor=white"></a>
  <img alt="Platforms: Linux, macOS, Windows, BSD" src="https://img.shields.io/badge/platforms-Linux%20%7C%20macOS%20%7C%20Windows%20%7C%20BSD-lightgrey?style=flat-square">
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#commands">Commands</a> ·
  <a href="#recipes">Recipes</a> ·
  <a href="#configuration">Configuration</a> ·
  <a href="https://mazoti.github.io/datachecker">Website</a>
</p>

---

**DataChecker** points at a directory and tells you what is wrong with it, before it causes trouble in a backup, a release, a migration or an audit. It offers 30 checks to run together or one at a time, labels every finding with a clear status and sets an exit code that scripts and CI can act on.

| Area | What DataChecker looks for |
|---|---|
| **Wasted space** | duplicate, empty, oversized and stale files; gzip, bzip2, PNG and ZIP-based files that aren't compressed at the maximum level |
| **Leftovers** | temporary, cache, backup and lock files |
| **Risk** | files containing passwords, tokens or private keys; binaries shipped with debug symbols; world-writable permissions (opt-in) |
| **Corruption** | content that doesn't match the file extension; archives and JSON that fail to parse |
| **Portability** | names and paths that won't survive another filesystem, symlinks, wrong line endings, non-UTF-8 text |
| **Integrity** | create and verify checksums with 26 hash algorithms |

- **Tiny and self-contained.** One static binary under 1 MB (Linux x86_64 build), written in Zig with no third-party dependencies.
- **Safe by default.** Scans never delete anything. Cleanup is a separate, explicit set of `*_rm` commands.
- **Parallel where it matters.** Duplicate detection and hashing can use every CPU thread.
- **Scriptable.** Exit codes `0` / `1` / `2` and an optional JSON report, plain or gzipped.
- **Configurable at runtime.** Thresholds, patterns, an ignore list and per-check switches live in a plain `config.json`.
- **Trimmable at build time.** Compile out the checks you don't need, or the whole console output for a silent, JSON-only binary.

## Example

```text
$ datachecker /home/user/archive

🔬 DataChecker v0.3.1 by Marcos Mazoti - https://mazoti.github.io/datachecker

    Loading default configuration...                    OK
    Looking for compressed files...                     OK
    Looking for confidential files...
        WARNING "/home/user/archive/contracts/nda.txt" has confidential data
         Total:
            1 file
    Looking for duplicate characters...
         CHECK  "/home/user/archive/notes/report..final.txt" has a duplicate character
         Total:
            1 item with duplicate characters
    Looking for duplicate files...
        41 bytes:
            /home/user/archive/data/sales_q3 (copy).csv
            /home/user/archive/data/sales_q3.csv
         Total:
            41 bytes
    ⋮
    Looking for legacy files...
        WARNING "/home/user/archive/old/budget.123" has a legacy format "Lotus 1-2-3"
         Total:
            1 file
    Looking for files with wrong magic numbers...
         ERROR  "/home/user/archive/scan.pdf" has a wrong magic number
         Total:
            1 file
    Looking for directories with one item...
        WARNING "/home/user/archive/old" has one item
         Total:
            1 directory
    Looking for temporary files...
        WARNING "/home/user/archive/notes/todo.txt~" is a temporary file
         Total:
            18 bytes
    ⋮

$ echo $?
1
```
## Install

### Prebuilt binary

Binaries live in [`download/<target>/`](download) as `datachecker.xz`, with a SHA3-256 checksum next to each one. For Linux x86_64:

```sh
base=https://github.com/mazoti/datachecker/raw/main/download/x86_64-linux-musl

curl -LO "$base/datachecker.xz"
curl -LO "$base/datachecker.xz.sha3_256"

# Verify: the two digests must be identical
openssl dgst -sha3-256 datachecker.xz
cat datachecker.xz.sha3_256

xz -dk datachecker.xz          # unpack (keeps the .xz)
chmod +x datachecker
sudo mv datachecker /usr/local/bin/
```

Already have DataChecker? It can verify downloads itself: put the `.xz` and its `.sha3_256` file in one folder and run `datachecker -i <folder>`. The checksum catches corrupted or incomplete downloads.

| OS | Targets in `download/` |
|---|---|
| Linux (static, musl) | `x86_64`, `aarch64`, `aarch64be`, `powerpc64`, `powerpc64le`, `mips64` |
| Linux (glibc) | `riscv64`, `s390x`, `loongarch64`, `powerpc64le`, `mips64el`, `sparc64` |
| macOS | `x86_64`, `aarch64` |
| FreeBSD | `x86_64`, `aarch64`, `riscv64`, `powerpc64` |
| NetBSD | `x86_64`, `aarch64` |
| OpenBSD | `x86_64`, `aarch64`, `riscv64`, `powerpc64`, `sparc64` |
| Android | `aarch64`, `x86_64` |
| Apple simulators | iOS, tvOS and watchOS (`aarch64`, `x86_64`); visionOS (`aarch64`) |
| Windows | build from source (below) |

Folders are named `<arch>-<os>[-<abi>]`, for example `aarch64-macos` or `x86_64-linux-musl`. The binaries are cross-compiled with Zig and the project has been tested on x86_64 only, so please report problems on other targets.

### Build from source

You need a Zig compiler at least as new as the version pinned in [`build.zig.zon`](build.zig.zon) (currently the development build `0.18.0-dev.624+b7f2c6d8f`, available from [ziglang.org/download](https://ziglang.org/download/)).

```sh
git clone --depth=1 https://github.com/mazoti/datachecker
cd datachecker

zig build --release=fast       # optimized for speed  -> zig-out/bin/datachecker
zig build --release=small      # optimized for size
```

Cross-compile with Zig's `-Dtarget` option:

```sh
zig build -Dtarget=aarch64-linux-musl --release=small
```

## Quick start

```sh
datachecker ~/Documents          # run every check on a folder
datachecker -d ~/Photos          # run just one check: duplicate files
datachecker config               # write an editable config.json with the defaults
datachecker                      # no arguments: scan INPUT_FOLDER from ./config.json
datachecker --help               # every command and alias
```

Each command accepts four spellings, in any letter case: `--duplicate`, `-d`, `duplicate` and `/d`. The folder always comes last: `datachecker <command> <folder>`.

Want to see it work before pointing it at real data? The repository ships a `tests/` folder full of deliberately odd and broken files:

```sh
datachecker tests                # expect plenty of findings, and exit code 1
```

## Commands

`datachecker <folder>` runs every enabled check. `datachecker <command> <folder>` runs one. It uses the multithreaded duplicate and integrity checks by default, and the time-window checks only act once `FILE_TIME` is set.

### Space and clutter

| Command | Short | Finds |
|---|---|---|
| `--compressed` | `-c` | `.gz`, `.bz2`, `.png` and ZIP-based files (`.zip`, `.docx`, `.xlsx`, `.pptx`, `.epub`) that aren't compressed at the maximum level, so recompressing would save space. |
| `--duplicate` | `-d` | Identical files. Groups by size, then confirms byte by byte (single thread). Reports the wasted bytes. |
| `--duplicate_mt` | `-dmt` | The same result using all CPU threads: size, then a BLAKE3 hash, then a byte-by-byte confirmation. |
| `--empty_files` | `-ef` | Zero-byte files. |
| `--large_files` | `-lf` | Files larger than `LARGE_FILE_SIZE` (default 100 GiB). |
| `--last_access` | `-la` | Files not accessed for longer than `LAST_ACCESS_TIME` (default 1 year). |
| `--temp_files` | `-tf` | Temporary, cache, backup and lock files: 100+ extensions, well-known names (`Thumbs.db`, `.DS_Store`), name patterns (`*~`, `#*#`, `tmp*`, `temp*`, hidden dotfiles) and path fragments such as `/tmp/`, `/logs/` and the Windows temp folders. |

### Integrity, security and validity

| Command | Short | Finds |
|---|---|---|
| `--confidential` | `-conf` | File *contents* matching sensitive-data patterns: keywords such as "password" or "confidential", and byte sequences such as PEM private-key headers. The patterns are configurable. |
| `--debuginfo` | `-di` | ELF, PE and Mach-O binaries that still contain debug or symbol information. |
| `--end_of_line` | `-eol` | Text files containing a line terminator other than `EOL_CHARS` (default `\n`). |
| `--integrity` | `-i` | Creates or verifies file hashes through sidecar files ([details](#create-and-verify-checksums)). |
| `--integrity_mt` | `-imt` | The same, multithreaded. |
| `--legacy_files` | `-lef` | Files in outdated or superseded formats (100+ extensions, such as Lotus 1-2-3, WordPerfect, ARJ, `.doc` and `.xls`). |
| `--magic_numbers` | `-mn` | Files whose leading bytes don't match their extension (50+ formats: PDF, PNG, ZIP, ELF, MP4, …). |
| `--no_extension` | `-ne` | Files without an extension. Tries to identify the real type from the content. |
| `--ownerships_permissions` | `-op` | Files and directories with overly permissive modes. Today it reports mode `777`, and it is skipped on Windows. |
| `--parse_files` | `-pf` | Files that fail to parse or decompress: JSON, TAR, ZIP/JAR, GZ, XZ, ZST, LZMA, zlib, and the combined `.tar.*`, `.tgz`, `.txz` and `.tzst` forms. |
| `--utf8` | `-u` | Text files (140+ known extensions) that are not valid UTF-8. |

### Names, paths and structure

| Command | Short | Finds |
|---|---|---|
| `--dupchars` | `-dc` | Repeated characters in names (`..`, `__`, `--`, double spaces), doubled extensions (`report.txt.txt`) and a repeated final letter before the extension. Reported as `CHECK`. |
| `--dirsize` | `-ds` | Files or directories whose name is longer than `MAX_DIR_FILE_NAME_SIZE` (default 200 bytes). |
| `--full_path_size` | `-fps` | Absolute paths longer than `MAX_FULL_PATH_SIZE` (default 1024 bytes). |
| `--nonportable_chars` | `-nc` | Names that break on other systems: `< > " \| ? *`, control characters, a trailing dot or space, and Windows reserved names (`CON`, `NUL`, `COM1`, …). |
| `--empty_dirs` | `-ed` | Empty directories. |
| `--many_items` | `-mi` | Directories with more than `MAX_ITEMS_DIRECTORIES` entries (default 10,000). |
| `--one_item_dir` | `-oid` | Directories containing exactly one entry. |
| `--links` | `-l` | Symbolic links and `.lnk` shortcuts, which aren't portable across filesystems. On Unix-like systems it also reports broken symlinks (as errors) and special files such as pipes and sockets. |

### Time

| Command | Short | Finds |
|---|---|---|
| `--wrong_dates` | `-wd` | Files with an access, change or modification time in the future. |
| `--files_newer_{atime,ctime,mtime}` | `-fna` `-fnc` `-fnm` | Files accessed, changed or modified **after** `FILE_TIME`. |
| `--files_older_{atime,ctime,mtime}` | `-foa` `-foc` `-fom` | Files accessed, changed or modified **before** `FILE_TIME`. |

`FILE_TIME` is a Unix timestamp **in nanoseconds**. While it is `0` (the default) the newer/older checks do nothing. With GNU date: `echo "$(date -d 2025-01-01 +%s)000000000"`.

### Cleanup commands

| Command | Short | Deletes |
|---|---|---|
| `--duplicate_rm` | `-drm` | Duplicate files, keeping one copy per group. |
| `--duplicate_rmt` | `-drmt` | The same, multithreaded. |
| `--empty_rm` | `-efrm` | Zero-byte files. |
| `--empty_dirs_rm` | `-edrm` | Empty directories, repeating until no empty directory is left, so nested empties go too. |
| `--links_rm` | `-lrm` | Symbolic links and shortcuts. |
| `--temp_rm` | `-trm` | Everything `--temp_files` reports. |

> [!WARNING]
> Cleanup commands delete **permanently**: there is no recycle bin and no undo. Run the matching check first (`-d` before `-drm`, `-tf` before `-trm`, and so on), keep a backup, and protect paths with `IGNORE_PATTERNS`.
>
> `--temp_rm` removes everything `--temp_files` flags, including hidden dotfiles such as `.env`, `*~` backups and any name starting with `tmp` or `temp`.
>
> Duplicate removal keeps one copy per group and deletes the rest. Which copy survives is the first one found while walking the folder, and that order depends on the filesystem. The output marks each group with `KEEPING` and `REMOVING` lines.

## Recipes

### Create and verify checksums

Integrity works through **sidecar files**: a file named like the target plus a hash extension. The extension selects the algorithm.

```sh
touch backup.tar.gz.sha256     # 1. create an empty sidecar next to the file
datachecker -i .               # 2. the first run writes the hash into it
#   CHECK  "…/backup.tar.gz" SHA256 hash created

datachecker -i .               # 3. later runs verify the file against the stored hash
#     OK   "…/backup.tar.gz" SHA256 verified
#   ERROR  "…/backup.tar.gz" has a different SHA256 hash     (if it changed)
```

The sidecar holds the digest as lowercase hex. `-imt` does the same using all CPU threads.

<details>
<summary>The 26 supported algorithms (sidecar extensions)</summary>

| Family | Extensions |
|---|---|
| Ascon | `.ascon256` |
| BLAKE2b | `.blake2b128` `.blake2b160` `.blake2b256` `.blake2b384` `.blake2b512` |
| BLAKE2s | `.blake2s128` `.blake2s160` `.blake2s224` `.blake2s256` |
| BLAKE3 | `.blake3` |
| MD5 | `.md5` |
| SHA-1 | `.sha1` |
| SHA-2 | `.sha224` `.sha256` `.sha384` `.sha512` `.sha512_224` `.sha512_256` `.sha256t192` `.sha512t224` `.sha512t256` |
| SHA-3 | `.sha3_224` `.sha3_256` `.sha3_384` `.sha3_512` |

</details>

### Find and remove duplicates

```sh
datachecker -d   ~/Downloads     # 1. list duplicate groups and the bytes they waste
datachecker -drm ~/Downloads     # 2. delete all but one copy of each group
```

Removal shows what it keeps and what it deletes:

```text
    Looking for duplicate files...
        18 bytes:
             KEEPING /home/user/Downloads/x/one.txt
            REMOVING /home/user/Downloads/y/two.txt
         Total:
            18 bytes
```

Both modes confirm duplicates byte by byte, so a hash collision can never cause a false positive. The multithreaded variants (`-dmt`, `-drmt`) add a parallel BLAKE3 stage so that only files with matching hashes are compared in full.

### Scan for secrets before you publish

```sh
datachecker -conf ./my-project
```

DataChecker searches file contents for more than 200 built-in keyword patterns (such as "password", "confidential" and "access code") plus the headers of PEM private keys (RSA, DSA, EC, OpenSSH, PKCS#8, encrypted). To change what it looks for, set `PATTERNS` (plain strings) and `PATTERN_BASE64_BYTES` (Base64-encoded byte sequences) in `config.json`:

```json
{
  "PATTERNS": ["api_key", "API_KEY", "secret_token"],
  "PATTERN_BASE64_BYTES": ["LS0tLS1CRUdJTiBSU0EgUFJJVkFURSBLRVktLS0tLQ=="],
  "IGNORE_PATTERNS": [".git", "node_modules", "config.json"]
}
```

Three things to know:

- Matching is plain, **case-sensitive** substring search, so list every spelling you care about.
- A list you provide **replaces** the built-in one. To extend the defaults, start from the lists in the file generated by `datachecker config`.

### Gate a CI job

```sh
datachecker ./build/output
case $? in
  0) echo "clean" ;;
  2) echo "warnings only" ;;                 # make this a failure for a strict gate
  *) echo "errors found" >&2; exit 1 ;;
esac
```

### Export a JSON report

Set an output file in `config.json` (relative to the current directory):

```json
{
  "OUTPUT_FILE": "report.json",
  "OUTPUT_FILE_COMPRESSED": false
}
```

Run `datachecker <folder>` and `report.json` is written, or `report.json.gz` when `OUTPUT_FILE_COMPRESSED` is `true`. Set that key explicitly: `datachecker config` writes `false`, but if you leave it out of a partial config the built-in default is `true`, and you get a `.gz`.

The report has a `version` and one array per check; clean checks are empty arrays. Findings are `{ "status", "message" }` objects, and duplicates are grouped:

```json
{
  "version": "0.3.1",
  "duplicate_files": [
    { "file_size_bytes": 5, "files_duplicated": ["/data/a.txt", "/data/b.txt"] }
  ],
  "empty_files": [
    { "status": "WARNING", "message": "\"/data/empty.bin\" is empty" }
  ]
}
```

Cleanup commands record what they deleted, with status `REMOVED`, under `duplicate_files_remove`, `empty_files_remove`, `empty_directories_remove`, `links_shortcuts_remove` and `temporary_files_remove`.

## Configuration

```sh
datachecker config               # creates ./config.json with every option and its default
```

DataChecker reads `config.json` from the **current working directory**. Without one, built-in defaults apply. The file can be partial: any key you leave out keeps its default. Unknown or misspelled keys are an error (`Can't parse config.json`).

### General

| Key | Default | Meaning |
|---|---|---|
| `INPUT_FOLDER` | `"."` | Folder to scan when none is given on the command line. |
| `OUTPUT_FILE` | `""` | Path of the JSON report. Empty means no report. |
| `OUTPUT_FILE_COMPRESSED` | `false` | Write the report gzipped, as `OUTPUT_FILE.gz`. See the note in [Export a JSON report](#export-a-json-report). |
| `BUFFER_SIZE` | `65536` | Read buffer, in bytes. |
| `ENABLE_CACHE` | `true` | Reuse file metadata between checks during a full scan. |
| `MAX_JOBS` | `0` | Worker threads for the multithreaded commands. `0` means every CPU thread. |
| `ENTER_TO_QUIT` | `false` | Wait for Enter before exiting. Useful when launched by double-click. |
| `IGNORE_PATH_PATTERNS` | `true` | Enable the ignore list below. |
| `IGNORE_PATTERNS` | `[".git", ".zig-cache", ".gitignore", "zig-out", ".svn", ".hg", "__pycache__", "node_modules"]` | Skip every path containing one of these substrings. |

### Thresholds and patterns

| Key | Default | Meaning |
|---|---|---|
| `LARGE_FILE_SIZE` | `107374182400` | Bytes (100 GiB) above which a file counts as large. |
| `LAST_ACCESS_TIME` | `31536000000000000` | Nanoseconds (365 days) since last access. |
| `FILE_TIME` | `0` | Unix time in nanoseconds for the newer/older checks. `0` disables them. |
| `MAX_DIR_FILE_NAME_SIZE` | `200` | Longest allowed file or directory name, in bytes. |
| `MAX_FULL_PATH_SIZE` | `1024` | Longest allowed absolute path, in bytes. |
| `MAX_ITEMS_DIRECTORIES` | `10000` | Most entries a directory may hold. |
| `EOL_CHARS` | `"\n"` | Expected line terminator: `"\n"`, `"\r\n"`, `"\r"` or `"\n\r"`. |
| `PATTERNS` | 200+ strings | Strings searched by `--confidential`. |
| `PATTERN_BASE64_BYTES` | 6 PEM headers | Base64-encoded byte sequences searched by `--confidential`. |

### Per-check switches

Every check has a boolean switch named after it. All are `true` by default, except the single-threaded `DUPLICATE_FILES` and `INTEGRITY_FILES`, which are `false` because their parallel counterparts are on. A switch that is off shows as `DISABLED` in the full scan.

<details>
<summary>All switches</summary>

`COMPRESSED_FILES`, `CONFIDENTIAL_FILES`, `DEBUG_INFO`, `DIRECTORY_FILE_NAME_SIZE`, `DUPLICATE_CHARS_FILES`, `DUPLICATE_FILES_PARALLEL`, `DUPLICATE_FILES`, `EMPTY_FILES`, `EMPTY_DIRECTORIES`, `END_OF_LINE`, `FILES_NEWER_ATIME`, `FILES_NEWER_CTIME`, `FILES_NEWER_MTIME`, `FILES_OLDER_ATIME`, `FILES_OLDER_CTIME`, `FILES_OLDER_MTIME`, `FULL_PATH_SIZE`, `INTEGRITY_FILES_PARALLEL`, `INTEGRITY_FILES`, `LARGE_FILES`, `LAST_ACCESS_FILES`, `LEGACY_FILES`, `LINKS_SHORTCUTS`, `MAGIC_NUMBERS`, `MANY_ITEMS_DIRECTORIES`, `NO_EXTENSION`, `NONPORTABLE_CHARS`, `ONE_ITEM_DIRECTORIES`, `OWNERSHIPS_PERMISSIONS`, `TEMPORARY_FILES`, `UTF8_ENCODING`, `WRONG_DATES`.

</details>

The switches control the full scan only. Naming a command explicitly always runs it.

## Output and exit codes

Every finding carries a status, shown in the terminal and stored in the JSON report:

| Status | Meaning |
|---|---|
| `OK` | Nothing found, or a hash was verified. |
| `CHECK` | Informational: worth a look (a hash was created, a likely file type, repeated characters in a name). |
| `WARNING` | Something to review or fix. |
| `ERROR` | A real problem: an unreadable, corrupt or mismatched file, a wrong hash, an invalid config. |
| `FOUND` | A match for a newer/older time check. |
| `REMOVING` | A cleanup command deleted this (`REMOVED` in the JSON report). |
| `DISABLED` | The check is switched off in `config.json`. |

| Exit code | Meaning |
|---|---|
| `0` | No problems. |
| `1` | At least one error. |
| `2` | Warnings, but no errors. |

## Good to know

- **Scans are read-only.** Only the `*_rm` commands delete anything. The integrity check writes a hash only into an empty sidecar file that you created.
- **`config.json` comes from the current directory**, not from the binary's folder. If it can't be parsed, DataChecker stops with an error instead of guessing.
- **Pattern matching is plain text.** There are no regular expressions, and matching is case-sensitive. `IGNORE_PATTERNS` entries match as substrings of the full path, so `.git` also matches `.github`.
- **Memory cap.** Checks that read a whole file (`-pf`, `-u`) are limited to half of the machine's RAM. Larger files are reported as larger than the buffer.
- **The JSON report covers every check,** including duplicate groups and what the cleanup commands removed.
- **Colors need an ANSI-compatible terminal** (kitty, xterm, alacritty, Windows Terminal, …). The output also uses cursor movement, so for logs use the JSON report rather than redirecting the terminal output.
- **The lookup tables are editable.** The data behind the extension, name and signature checks (legacy formats, temporary files, text files, magic numbers) lives in [`src/data.zig`](src/data.zig). Adjust it and rebuild to match your own policy.
- **Tested on x86_64.** Other targets are cross-compiled; please report problems.

## Development

```sh
zig build                  # install the host build to zig-out/bin
zig build run -- -d .      # build and run; everything after -- goes to datachecker
zig build test             # run the unit tests of every module
zig build check            # compile only, nothing installed (editors and CI)
zig build all              # build every target into zig-out/<triple>/
```

`all` and `deploy` can be limited to some targets: a target is built when its triple contains any of the given texts. Repeat the option to give several.

```sh
zig build deploy -p download -Dtarget-filter=linux-musl -Dtarget-filter=windows
```

<details>
<summary>Release flow</summary>

Releases are built in `ReleaseSmall` mode, compressed with `xz` (it must be in your `PATH`), and checksummed by DataChecker itself:

```sh
zig build deploy -p download         # build every target and compress it
zig build run -- -i download         # fill in the SHA3-256 sidecar files
zig build run -- -drm download       # remove duplicate files
zig build run -- -edrm download      # remove empty directories
```

</details>

### Compile-time switches

[`src/config.zig`](src/config.zig) starts with a block of `COMPTIME_*` constants, one per feature. Setting one to `false` compiles that feature out: its check, its `--help` entry, its messages and its place in the JSON report all disappear from the binary, and running its command reports `Command not found`. That is a simple way to build a leaner tool that does only what you need.

- `COMPTIME_STDOUT = false`, together with `COMPTIME_EMOJI_COLOR = false`, builds a **silent** binary that prints nothing to stdout or stderr. Read its results from the JSON report and the exit code.
- Incompatible combinations stop the build with a clear message: colors without stdout, JSON output without its compressed variant, or an I/O buffer under 16384 bytes.

### Project layout

```text
build.zig / build.zig.zon     build graph and package manifest (name, version, minimum Zig)
src/
├── main.zig                  entry point: argument parsing, command table, config loading
├── config.zig                compile-time switches, config.json schema and report types
├── data.zig                  lookup tables: magic numbers, legacy, temporary and text extensions
├── decorators.zig            walk the tree (or replay the stat cache) and feed entries to a check
├── file_iterator.zig         file iteration, stat caching and ignore-pattern handling
├── ahocorasick.zig           multi-pattern matcher used by several checks
├── globals.zig               global variables
├── i18n.zig                  every user-facing string, and the command table behind --help
├── output.zig                JSON report writer
├── print.zig                 terminal output
└── modules/
    ├── core.zig              check wrappers and the full-scan sequence
    ├── compressed.zig        search for optimization opportunities in lossless compressed files
    ├── confidential.zig      search for confidential data in files
    ├── integrity.zig         create or verify file hashes
    ├── magic_numbers.zig     search for files with mismatched magic numbers
    ├── parser.zig            parse files looking for errors
    ├── stats.zig             operations like empty directories and file size
    ├── text.zig              check text file encoding and line endings
    ├── useless.zig           search for temporary files and legacy formats
    └── duplicate_files/      single-threaded and parallel duplicate finders
tests/                        sample files, valid and deliberately broken, for trying each check
download/<target>/            prebuilt datachecker.xz and its .sha3_256 checksum
docs/                         the project website (built output)
resources/                    logo and Windows icon
```

## Contributing

Issues and pull requests are welcome. Before opening a pull request, run `zig build test` and `zig build check`.

Adding a check touches five places:

1. **`src/modules/`**: the check itself (see `stats.zig` for small examples).
2. **`src/modules/core.zig`**: a wrapper that runs it through the helpers in `src/decorators.zig`, and a call in `run()`.
3. **`src/main.zig`**: an entry in the `commands` table (long name and short alias).
4. **`src/config.zig`**: a `COMPTIME_*` switch, a `config.json` field with its default, and a field in the JSON report type.
5. **`src/i18n.zig`**: an entry in the command table (it generates `--help`), plus the header and result messages. Keep all user-facing text there.

Please add the new command to the tables in this README.

## License

Released under the [MIT License](LICENSE) © Marcos Mazoti.
