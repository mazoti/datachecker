//! Compile time features and JSON configuration values
//!
//! Copyright © 2025-present Marcos Mazoti

const std  = @import("std");

/// Version in the banner and JSON output
pub const COMPTIME_VERSION:                     []const u8 = "0.3.2";

/// Configuration file, looked up in the current working directory
pub const COMPTIME_CONFIG_FILE_NAME:            []const u8 = "config.json";

/// Compile-time flags to determine which features are compiled into the binary
pub const COMPTIME_IO_BUFFER_SIZE:                   usize = 16384;
pub const COMPTIME_IGNORE_PATH_PATTERNS:              bool = true;
pub const COMPTIME_STDOUT:                            bool = true;
    pub const COMPTIME_EMOJI_COLOR:                   bool = true;
pub const COMPTIME_SYSTEM_EXIT_CODE:                  bool = true;

// -----------------------------------------------------------------------------
// Compile-time feature flags.
//
// Setting a flag to `false` removes the feature from the binary: its help text
// (see `HELP`) and its result storage (see `Output`) disappear with it.
// -----------------------------------------------------------------------------

pub const COMPTIME_COMPRESSED_FILES:                bool = true;
pub const COMPTIME_CONFIDENTIAL_FILES:              bool = true;
pub const COMPTIME_DEBUG_INFO:                      bool = true;
pub const COMPTIME_DIRECTORY_FILE_NAME_SIZE:        bool = true;
pub const COMPTIME_DUPLICATE_CHARS_FILES:           bool = true;
pub const COMPTIME_DUPLICATE_FILES:                 bool = true;
pub const COMPTIME_DUPLICATE_FILES_REMOVE:          bool = true;
pub const COMPTIME_DUPLICATE_FILES_PARALLEL:        bool = true;
pub const COMPTIME_DUPLICATE_FILES_PARALLEL_REMOVE: bool = true;
pub const COMPTIME_EMPTY_DIRECTORIES:               bool = true;
pub const COMPTIME_EMPTY_DIRECTORIES_REMOVE:        bool = true;
pub const COMPTIME_EMPTY_FILES:                     bool = true;
pub const COMPTIME_EMPTY_FILES_REMOVE:              bool = true;
pub const COMPTIME_END_OF_LINE:                     bool = true;
pub const COMPTIME_FILES_NEWER_ATIME:               bool = true;
pub const COMPTIME_FILES_NEWER_CTIME:               bool = true;
pub const COMPTIME_FILES_NEWER_MTIME:               bool = true;
pub const COMPTIME_FILES_OLDER_ATIME:               bool = true;
pub const COMPTIME_FILES_OLDER_CTIME:               bool = true;
pub const COMPTIME_FILES_OLDER_MTIME:               bool = true;
pub const COMPTIME_FULL_PATH_SIZE:                  bool = true;
pub const COMPTIME_INTEGRITY_FILES:                 bool = true;
pub const COMPTIME_INTEGRITY_FILES_PARALLEL:        bool = true;
pub const COMPTIME_JSON_OUTPUT:                     bool = true;
    pub const COMPTIME_JSON_OUTPUT_COMPRESSED:      bool = true;
pub const COMPTIME_LARGE_FILES:                     bool = true;
pub const COMPTIME_LAST_ACCESS_FILES:               bool = true;
pub const COMPTIME_LEGACY_FILES:                    bool = true;
pub const COMPTIME_LINKS_SHORTCUTS:                 bool = true;
pub const COMPTIME_LINKS_SHORTCUTS_REMOVE:          bool = true;
pub const COMPTIME_MAGIC_NUMBERS:                   bool = true;
pub const COMPTIME_MANY_ITEMS_DIRECTORIES:          bool = true;
pub const COMPTIME_NO_EXTENSION:                    bool = true;
pub const COMPTIME_NONPORTABLE_CHARS:               bool = true;
pub const COMPTIME_ONE_ITEM_DIRECTORIES:            bool = true;
pub const COMPTIME_OWNERSHIPS_PERMISSIONS:          bool = true;
pub const COMPTIME_PARSE_FILES:                     bool = true;
pub const COMPTIME_TEMPORARY_FILES:                 bool = true;
pub const COMPTIME_TEMPORARY_FILES_REMOVE:          bool = true;
pub const COMPTIME_UTF8_ENCODING:                   bool = true;
pub const COMPTIME_WRONG_DATES:                     bool = true;

pub const DEFAULT_JSON_CONFIG: []const u8 =
    \\{
    \\    "INPUT_FOLDER":                    "."
    \\
++ (if (COMPTIME_JSON_OUTPUT)
    \\,   "JSON_OUTPUT":                     ""
    \\
else "") ++ (if (COMPTIME_JSON_OUTPUT_COMPRESSED)
    \\,       "JSON_OUTPUT_COMPRESSED":      false
    \\
else "") ++
    \\,   "BUFFER_SIZE":                     65536
    \\,   "ENABLE_CACHE":                    true
    \\,   "ENTER_TO_QUIT":                   false
    \\,   "MAX_JOBS":                        0
    \\
++ (if (COMPTIME_COMPRESSED_FILES)
    \\,   "COMPRESSED_FILES":                true
    \\
else "") ++ (if (COMPTIME_CONFIDENTIAL_FILES)
    \\,   "CONFIDENTIAL_FILES":              true
    \\,       "PATTERNS":                    [
    \\            "access code",                         "Access code",                         "Access Code",                       "ACCESS CODE",
    \\            "account number",                      "Account number",                      "Account Number",                    "ACCOUNT NUMBER",
    \\            "api key",                             "API Key",                             "API key",                           "API KEY",
    \\            "attorney eyes only",                  "Attorney eyes only",                  "ATTORNEY EYES ONLY",
    \\            "attorney-client",                     "ATTORNEY-CLIENT",
    \\            "authentication",                      "Authentication",                      "AUTHENTICATION",
    \\            "bank account",                        "Bank Account",                        "BANK ACCOUNT",
    \\            "burn after reading",                  "Burn after reading",                  "BURN AFTER READING",
    \\            "card number",                         "Card number",                         "Card Number",                       "CARD NUMBER",
    \\            "classified",                          "Classified",                          "CLASSIFIED",
    \\            "clearance level",                     "Clearance level",                     "Clearance Level",                   "CLEARANCE LEVEL",
    \\            "compensation",                        "Compensation",                        "COMPENSATION",
    \\            "confidential",                        "Confidential",                        "CONFIDENTIAL",
    \\            "contract terms",                      "Contract terms",                      "Contract Terms",                    "CONTRACT TERMS",
    \\            "controlled unclassified information", "Controlled Unclassified Information", "CUI",
    \\            "credentials",                         "Credentials",                         "CREDENTIALS",
    \\            "credit card",                         "Credit card",                         "Credit Card",                       "CREDIT CARD",
    \\            "customer list",                       "Customer List",                       "CUSTOMER LIST",
    \\            "card verification value",             "Card Verification Value",             "CARD VERIFICATION VALUE",           "CVV",
    \\            "date of birth",                       "Date of Birth",                       "DATE OF BIRTH",                     "DOB",
    \\            "delete this email",                   "Delete this email",                   "DELETE THIS EMAIL",
    \\            "deposition",                          "Deposition",                          "DEPOSITION",
    \\            "destroy after",                       "Destroy After",                       "DESTROY AFTER",
    \\            "do not distribute",                   "Do not distribute",                   "DO NOT DISTRIBUTE",                 "DND",
    \\            "don't forward",                       "Don't forward",                       "DON'T FORWARD",
    \\            "driver's license",                    "Driver's license",                    "Driver's License",                  "DRIVER'S LICENSE",
    \\            "employer identification number",      "Employer Identification Number",      "EMPLOYER IDENTIFICATION NUMBER",    "EIN",
    \\            "encryption key",                      "Encryption Key",                      "ENCRYPTION KEY",
    \\            "for internal use only",               "For internal use only",               "FOR INTERNAL USE ONLY",
    \\            "for official use only",               "For Official Use Only",               "FOR OFFICIAL USE ONLY",             "FOUO",
    \\            "health record",                       "Health record",                       "Health Record",                     "HEALTH RECORD",
    \\            "home address",                        "Home address",                        "Home Address",                      "HOME ADDRESS",
    \\            "international bank account number",   "International Bank Account Number",   "INTERNATIONAL BANK ACCOUNT NUMBER", "IBAN",
    \\            "insider trading",                     "Insider trading",                     "Insider Trading",                   "INSIDER TRADING",
    \\            "internal only",                       "Internal only",                       "Internal Only",                     "INTERNAL ONLY",
    \\            "keep this quiet",                     "Keep this quiet",                     "Keep This Quiet",                   "KEEP THIS QUIET",
    \\            "legal hold",                          "Legal hold",                          "Legal Hold",                        "LEGAL HOLD",
    \\            "loan application",                    "Loan application",                    "Loan Application",                  "LOAN APPLICATION",
    \\            "material non-public",                 "Material non-public",                 "MATERIAL NON-PUBLIC",               "MNPI",
    \\            "medical record",                      "Medical record",                      "Medical Record",                    "MEDICAL RECORD",
    \\            "medical history",                     "Medical history",                     "Medical History",                   "MEDICAL HISTORY",
    \\            "motion in limine",                    "Motion in limine",                    "Motion In Limine",                  "MOTION IN LIMINE",
    \\            "national ID",                         "National ID",                         "NATIONAL ID",
    \\            "non-disclosure",                      "Non-disclosure",                      "NON-DISCLOSURE",                    "NDA",
    \\            "not for distribution",                "Not for distribution",                "Not For Distribution",              "NOT FOR DISTRIBUTION",
    \\            "off the record",                      "Off the record",                      "Off The Record",                    "OFF THE RECORD",
    \\            "passphrase",                          "Passphrase",                          "PASSPHRASE",
    \\            "password",                            "Password",                            "PASSWORD",
    \\            "patent pending",                      "Patent pending",                      "Patent Pending",                    "PATENT PENDING",
    \\            "patient ID",                          "Patient ID",                          "PATIENT ID",
    \\            "personal email",                      "Personal email",                      "Personal Email",                    "PERSONAL EMAIL",
    \\            "phone number",                        "Phone number",                        "Phone Number",                      "PHONE NUMBER",
    \\            "personal identification number",      "Personal Identification Number",      "PERSONAL IDENTIFICATION NUMBER",    "PIN",
    \\            "private key",                         "Private key",                         "Private Key",                       "PRIVATE KEY",
    \\            "private repository",                  "Private repository",                  "Private Repository",                "PRIVATE REPOSITORY",
    \\            "protected health information",        "Protected health information",        "Protected Health Information",      "PROTECTED HEALTH INFORMATION",
    \\            "routing number",                      "Routing number",                      "Routing Number",                    "ROUTING NUMBER",
    \\            "secret key",                          "Secret key",                          "Secret Key",                        "SECRET KEY",
    \\            "SSH key",                             "SSH Key",                             "SSH KEY",
    \\            "social security number",              "Social Security Number",              "SOCIAL SECURITY NUMBER",            "SSN",
    \\            "swift",                               "SWIFT",
    \\            "tax ID",                              "Tax ID",                              "TAX ID",
    \\            "top secret",                          "Top secret",                          "Top Secret",                        "TOP SECRET",
    \\            "trade secret",                        "Trade secret",                        "Trade Secret",                      "TRADE SECRET",
    \\            "under seal",                          "Under seal",                          "Under Seal",                        "UNDER SEAL"
    \\                                       ]
    \\,       "PATTERN_BASE64_BYTES":        [
    \\            "LS0tLS1CRUdJTiBEU0EgUFJJVkFURSBLRVktLS0tLQ==",
    \\            "LS0tLS1CRUdJTiBFQyBQUklWQVRFIEtFWS0tLS0t",
    \\            "LS0tLS1CRUdJTiBFTkNSWVBURUQgUFJJVkFURSBLRVktLS0tLQ==",
    \\            "LS0tLS1CRUdJTiBPUEVOU1NIIFBSSVZBVEUgS0VZLS0tLS0=",
    \\            "LS0tLS1CRUdJTiBQUklWQVRFIEtFWS0tLS0t",
    \\            "LS0tLS1CRUdJTiBSU0EgUFJJVkFURSBLRVktLS0tLQ=="
    \\                                       ]
    \\
else "") ++ (if (COMPTIME_DEBUG_INFO)
    \\,   "DEBUG_INFO":                      true
    \\
else "") ++ (if (COMPTIME_DIRECTORY_FILE_NAME_SIZE)
    \\,   "DIRECTORY_FILE_NAME_SIZE":        true
    \\,       "MAX_DIR_FILE_NAME_SIZE":      200
    \\
else "") ++ (if (COMPTIME_DUPLICATE_CHARS_FILES)
    \\,   "DUPLICATE_CHARS_FILES":           true
    \\
else "") ++ (if (COMPTIME_DUPLICATE_FILES)
    \\,   "DUPLICATE_FILES":                 true
    \\
else "") ++ (if (COMPTIME_DUPLICATE_FILES_PARALLEL)
    \\,   "DUPLICATE_FILES_PARALLEL":        true
    \\
else "") ++ (if (COMPTIME_EMPTY_DIRECTORIES)
    \\,   "EMPTY_DIRECTORIES":               true
    \\
else "") ++ (if (COMPTIME_EMPTY_FILES)
    \\,   "EMPTY_FILES":                     true
    \\
else "") ++ (if (COMPTIME_END_OF_LINE)
    \\,   "END_OF_LINE":                     true
    \\,       "EOL_CHARS":                   "\n"
    \\
else "") ++ (if (COMPTIME_FILES_NEWER_ATIME)
    \\,   "FILES_NEWER_ATIME":               true
    \\
else "") ++ (if (COMPTIME_FILES_NEWER_CTIME)
    \\,   "FILES_NEWER_CTIME":               true
    \\
else "") ++ (if (COMPTIME_FILES_NEWER_MTIME)
    \\,   "FILES_NEWER_MTIME":               true
    \\
else "") ++ (if (COMPTIME_FILES_OLDER_ATIME)
    \\,   "FILES_OLDER_ATIME":               true
    \\
else "") ++ (if (COMPTIME_FILES_OLDER_CTIME)
    \\,   "FILES_OLDER_CTIME":               true
    \\
else "") ++ (if (COMPTIME_FILES_OLDER_MTIME)
    \\,   "FILES_OLDER_MTIME":               true
    \\
else "") ++ (if (COMPTIME_FILES_NEWER_ATIME or COMPTIME_FILES_NEWER_CTIME or COMPTIME_FILES_NEWER_MTIME or COMPTIME_FILES_OLDER_ATIME or COMPTIME_FILES_OLDER_CTIME or COMPTIME_FILES_OLDER_MTIME)
    \\,       "FILE_TIME":                   0
    \\
else "") ++ (if (COMPTIME_FULL_PATH_SIZE)
    \\,   "FULL_PATH_SIZE":                  true
    \\,       "MAX_FULL_PATH_SIZE":          1024
    \\
else "") ++ (if (COMPTIME_IGNORE_PATH_PATTERNS)
    \\,   "IGNORE_PATH_PATTERNS":            true
    \\,       "IGNORE_PATTERNS":             [".git", ".zig-cache", ".gitignore", "zig-out", ".svn", ".hg", "__pycache__", "node_modules", "config.json" ]
    \\
else "") ++ (if (COMPTIME_INTEGRITY_FILES)
    \\,   "INTEGRITY_FILES":                 true
    \\
else "") ++ (if (COMPTIME_INTEGRITY_FILES_PARALLEL)
    \\,   "INTEGRITY_FILES_PARALLEL":        true
    \\
else "") ++ (if (COMPTIME_LARGE_FILES)
    \\,   "LARGE_FILES":                     true
    \\,       "LARGE_FILE_SIZE":             107374182400
    \\
else "") ++ (if (COMPTIME_LAST_ACCESS_FILES)
    \\,   "LAST_ACCESS_FILES":               true
    \\,       "LAST_ACCESS_TIME":            31536000000000000
    \\
else "") ++ (if (COMPTIME_LEGACY_FILES)
    \\,   "LEGACY_FILES":                    true
    \\
else "") ++ (if (COMPTIME_LINKS_SHORTCUTS)
    \\,   "LINKS_SHORTCUTS":                 true
    \\
else "") ++ (if (COMPTIME_MAGIC_NUMBERS)
    \\,   "MAGIC_NUMBERS":                   true
    \\
else "") ++ (if (COMPTIME_MANY_ITEMS_DIRECTORIES)
    \\,   "MANY_ITEMS_DIRECTORIES":          true
    \\,       "MAX_ITEMS_DIRECTORIES":       10000
    \\
else "") ++ (if (COMPTIME_NO_EXTENSION)
    \\,   "NO_EXTENSION":                    true
    \\
else "") ++ (if (COMPTIME_NONPORTABLE_CHARS)
    \\,   "NONPORTABLE_CHARS":               true
    \\
else "") ++ (if (COMPTIME_ONE_ITEM_DIRECTORIES)
    \\,   "ONE_ITEM_DIRECTORIES":            true
    \\
else "") ++ (if (COMPTIME_OWNERSHIPS_PERMISSIONS)
    \\,   "OWNERSHIPS_PERMISSIONS":          true
    \\
else "") ++ (if (COMPTIME_PARSE_FILES)
    \\,   "PARSE_FILES":                     true
    \\
else "") ++ (if (COMPTIME_TEMPORARY_FILES)
    \\,   "TEMPORARY_FILES":                 true
    \\
else "") ++ (if (COMPTIME_UTF8_ENCODING)
    \\,   "UTF8_ENCODING":                   true
    \\
else "") ++ (if (COMPTIME_WRONG_DATES)
    \\,   "WRONG_DATES":                     true
    \\
else "") ++ "}\n";

/// Configuration structure that holds runtime-configurable parameters
const ConfigAll = struct {
    INPUT_FOLDER:                 []const u8   = ".",
    JSON_OUTPUT:                  []const u8   = "",
        JSON_OUTPUT_COMPRESSED:         bool   = true,
    BUFFER_SIZE:                  usize        = 65536,
    ENABLE_CACHE:                 bool         = true,
    ENTER_TO_QUIT:                bool         = false,
    MAX_JOBS:                     usize        = 0, // Uses maximum number of threads

    // Runtime toggles for each check type (can be overridden by config.json)
    COMPRESSED_FILES:             bool         = true,
    CONFIDENTIAL_FILES:           bool         = true,
        PATTERNS:                 [][]const u8 = &[_][]const u8{},
        PATTERN_BASE64_BYTES:     [][]const u8 = &[_][]const u8{},
    DEBUG_INFO:                   bool         = true,
    DIRECTORY_FILE_NAME_SIZE:     bool         = true,
        MAX_DIR_FILE_NAME_SIZE:   u32          = 200,
    DUPLICATE_CHARS_FILES:        bool         = true,
    DUPLICATE_FILES:              bool         = true,
    DUPLICATE_FILES_PARALLEL:     bool         = true,
    EMPTY_DIRECTORIES:            bool         = true,
    EMPTY_FILES:                  bool         = true,
    END_OF_LINE:                  bool         = true,
        EOL_CHARS:                []const u8   = "\n",
    FILES_NEWER_ATIME:            bool         = true,
    FILES_NEWER_CTIME:            bool         = true,
    FILES_NEWER_MTIME:            bool         = true,
    FILES_OLDER_ATIME:            bool         = true,
    FILES_OLDER_CTIME:            bool         = true,
    FILES_OLDER_MTIME:            bool         = true,
        FILE_TIME:                u64          = 0,
    FULL_PATH_SIZE:               bool         = true, // Checks for deeply nested paths
        MAX_FULL_PATH_SIZE:       u32          = 1024,
    IGNORE_PATH_PATTERNS:         bool         = true,
        IGNORE_PATTERNS:          [][]const u8 = &[_][]const u8{},
    INTEGRITY_FILES:              bool         = false,
    INTEGRITY_FILES_PARALLEL:     bool         = true,
    LARGE_FILES:                  bool         = true,
        LARGE_FILE_SIZE:          u64          = 107374182400, // 100 GiB
    LAST_ACCESS_FILES:            bool         = true,
        LAST_ACCESS_TIME:         u64          = 31536000000000000, // ~1 year in nanoseconds
    LEGACY_FILES:                 bool         = true,
    LINKS_SHORTCUTS:              bool         = true,
    MAGIC_NUMBERS:                bool         = true, // Validates file signatures
    MANY_ITEMS_DIRECTORIES:       bool         = true,
        MAX_ITEMS_DIRECTORIES:    u32          = 10000,
    NO_EXTENSION:                 bool         = true,
    NONPORTABLE_CHARS:            bool         = true,
    ONE_ITEM_DIRECTORIES:         bool         = true, // Detects unnecessary directory nesting
    OWNERSHIPS_PERMISSIONS:       bool         = true,
    PARSE_FILES:                  bool         = true,
    TEMPORARY_FILES:              bool         = true, // Looks for for .tmp, .temp, ~ and .swp
    UTF8_ENCODING:                bool         = true,
    WRONG_DATES:                  bool         = true,
};

/// Checks whether a field name belongs to a group.
fn isOneOf(comptime name: []const u8, comptime names: []const []const u8) bool {
    inline for (names) |candidate| { if (std.mem.eql(u8, name, candidate)) return true; }
    return false;
}

/// Returns whether a Config field should exist in this build.
fn configFieldEnabled(comptime name: []const u8) bool {
    if (isOneOf(name, &.{ "COMPRESSED_FILES" }))                                       return COMPTIME_COMPRESSED_FILES;
    if (isOneOf(name, &.{ "CONFIDENTIAL_FILES", "PATTERNS", "PATTERN_BASE64_BYTES" })) return COMPTIME_CONFIDENTIAL_FILES;
    if (isOneOf(name, &.{ "DEBUG_INFO" }))                                             return COMPTIME_DEBUG_INFO;
    if (isOneOf(name, &.{ "DIRECTORY_FILE_NAME_SIZE", "MAX_DIR_FILE_NAME_SIZE"}))      return COMPTIME_DIRECTORY_FILE_NAME_SIZE;
    if (isOneOf(name, &.{ "DUPLICATE_CHARS_FILES" }))                                  return COMPTIME_DUPLICATE_CHARS_FILES;
    if (isOneOf(name, &.{ "DUPLICATE_FILES" }))                                        return COMPTIME_DUPLICATE_FILES;
    if (isOneOf(name, &.{ "DUPLICATE_FILES_PARALLEL" }))                               return COMPTIME_DUPLICATE_FILES_PARALLEL;
    if (isOneOf(name, &.{ "EMPTY_DIRECTORIES" }))                                      return COMPTIME_EMPTY_DIRECTORIES;
    if (isOneOf(name, &.{ "EMPTY_FILES" }))                                            return COMPTIME_EMPTY_FILES;
    if (isOneOf(name, &.{ "END_OF_LINE", "EOL_CHARS" }))                               return COMPTIME_END_OF_LINE;
    if (isOneOf(name, &.{ "FILES_NEWER_ATIME" }))                                      return COMPTIME_FILES_NEWER_ATIME;
    if (isOneOf(name, &.{ "FILES_NEWER_CTIME" }))                                      return COMPTIME_FILES_NEWER_CTIME;
    if (isOneOf(name, &.{ "FILES_NEWER_MTIME" }))                                      return COMPTIME_FILES_NEWER_MTIME;
    if (isOneOf(name, &.{ "FILES_OLDER_ATIME" }))                                      return COMPTIME_FILES_OLDER_ATIME;
    if (isOneOf(name, &.{ "FILES_OLDER_CTIME" }))                                      return COMPTIME_FILES_OLDER_CTIME;
    if (isOneOf(name, &.{ "FILES_OLDER_MTIME" }))                                      return COMPTIME_FILES_OLDER_MTIME;
    if (isOneOf(name, &.{ "FULL_PATH_SIZE", "MAX_FULL_PATH_SIZE" }))                   return COMPTIME_FULL_PATH_SIZE;
    if (isOneOf(name, &.{ "IGNORE_PATH_PATTERNS", "IGNORE_PATTERNS" }))                return COMPTIME_IGNORE_PATH_PATTERNS;
    if (isOneOf(name, &.{ "INTEGRITY_FILES" }))                                        return COMPTIME_INTEGRITY_FILES;
    if (isOneOf(name, &.{ "INTEGRITY_FILES_PARALLEL" }))                               return COMPTIME_INTEGRITY_FILES_PARALLEL;
    if (isOneOf(name, &.{ "JSON_OUTPUT" }))                                            return COMPTIME_JSON_OUTPUT;
    if (isOneOf(name, &.{ "JSON_OUTPUT_COMPRESSED" }))                                 return COMPTIME_JSON_OUTPUT and COMPTIME_JSON_OUTPUT_COMPRESSED;
    if (isOneOf(name, &.{ "LARGE_FILES", "LARGE_FILE_SIZE" }))                         return COMPTIME_LARGE_FILES;
    if (isOneOf(name, &.{ "LAST_ACCESS_FILES", "LAST_ACCESS_TIME" }))                  return COMPTIME_LAST_ACCESS_FILES;
    if (isOneOf(name, &.{ "LEGACY_FILES" }))                                           return COMPTIME_LEGACY_FILES;
    if (isOneOf(name, &.{ "LINKS_SHORTCUTS" }))                                        return COMPTIME_LINKS_SHORTCUTS;
    if (isOneOf(name, &.{ "MAGIC_NUMBERS" }))                                          return COMPTIME_MAGIC_NUMBERS;
    if (isOneOf(name, &.{ "MANY_ITEMS_DIRECTORIES", "MAX_ITEMS_DIRECTORIES" }))        return COMPTIME_MANY_ITEMS_DIRECTORIES;
    if (isOneOf(name, &.{ "NO_EXTENSION" }))                                           return COMPTIME_NO_EXTENSION;
    if (isOneOf(name, &.{ "NONPORTABLE_CHARS" }))                                      return COMPTIME_NONPORTABLE_CHARS;
    if (isOneOf(name, &.{ "ONE_ITEM_DIRECTORIES" }))                                   return COMPTIME_ONE_ITEM_DIRECTORIES;
    if (isOneOf(name, &.{ "OWNERSHIPS_PERMISSIONS" }))                                 return COMPTIME_OWNERSHIPS_PERMISSIONS;
    if (isOneOf(name, &.{ "PARSE_FILES" }))                                            return COMPTIME_PARSE_FILES;
    if (isOneOf(name, &.{ "TEMPORARY_FILES" }))                                        return COMPTIME_TEMPORARY_FILES;
    if (isOneOf(name, &.{ "UTF8_ENCODING" }))                                          return COMPTIME_UTF8_ENCODING;
    if (isOneOf(name, &.{ "WRONG_DATES" }))                                            return COMPTIME_WRONG_DATES;

    if (isOneOf(name, &.{ "FILE_TIME" })) {
        return COMPTIME_FILES_NEWER_ATIME or
            COMPTIME_FILES_NEWER_CTIME or
            COMPTIME_FILES_NEWER_MTIME or
            COMPTIME_FILES_OLDER_ATIME or
            COMPTIME_FILES_OLDER_CTIME or
            COMPTIME_FILES_OLDER_MTIME;
    }

    // Fields without a corresponding COMPTIME flag remain enabled.
    return true;
}

/// Generates a Config structure containing only enabled fields.
fn FilterConfig(comptime Source: type) type {
    @setEvalBranchQuota(20_000);

    const info = @typeInfo(Source).@"struct";

    // Calculate the number of enabled fields.
    const field_count = comptime blk: {
        var count: usize = 0;

        for (info.field_names) |name| {
            if (configFieldEnabled(name)) count += 1;
        }

        break :blk count;
    };

    // Allocate compile-time field metadata.
    var field_names: [field_count][]const u8 = undefined;
    var field_types: [field_count]type = undefined;
    var field_attrs: [field_count]std.lang.Type.Struct.FieldAttributes = undefined;

    var index: usize = 0;

    // Copy only enabled fields.
    for (info.field_names, info.field_types, info.field_attrs) |name, T, attrs| {
        if (configFieldEnabled(name)) {
            field_names[index] = name;
            field_types[index] = T;

            // Preserve original default values.
            field_attrs[index] = attrs;
            index += 1;
        }
    }

    // Generate the final struct.
    return @Struct(.auto, null, &field_names, &field_types, &field_attrs);
}

/// Final configuration structure.
pub const Config = FilterConfig(ConfigAll);

/// Default configurations parsed from JSON
pub var config_parsed: std.json.Parsed(Config) = undefined;
pub var config_file: []const u8 = "";

pub fn deinit(alloc: std.mem.Allocator, must_clean: bool) void {
    config_parsed.deinit();
    if (must_clean) alloc.free(config_file);
}

pub const Status = enum { CHECK, ERROR, FOUND, OK, REMOVED, WARNING };

pub const DuplicateResult = struct {
    file_size_bytes:  u64,
    files_duplicated: std.ArrayList([]u8),
};

pub const FileResult = struct {
    status:  Status,
    message: []const u8,
};

pub const Output = if (COMPTIME_JSON_OUTPUT) struct {
    version: []const u8,

    compressed_files:              if (COMPTIME_COMPRESSED_FILES)             std.ArrayList(FileResult) else void,
    confidential_files:            if (COMPTIME_CONFIDENTIAL_FILES)           std.ArrayList(FileResult) else void,
    debug_information:             if (COMPTIME_DEBUG_INFO)                   std.ArrayList(FileResult) else void,
    directory_file_name_size:      if (COMPTIME_DIRECTORY_FILE_NAME_SIZE)     std.ArrayList(FileResult) else void,
    duplicate_chars_files:         if (COMPTIME_DUPLICATE_CHARS_FILES)        std.ArrayList(FileResult) else void,
    duplicate_files:               if (COMPTIME_DUPLICATE_FILES or COMPTIME_DUPLICATE_FILES_PARALLEL)   std.ArrayList(DuplicateResult) else void,
    duplicate_files_remove:        if (COMPTIME_DUPLICATE_FILES_REMOVE or COMPTIME_DUPLICATE_FILES_PARALLEL_REMOVE) std.ArrayList(FileResult)      else void,
    empty_files:                   if (COMPTIME_EMPTY_FILES)                  std.ArrayList(FileResult) else void,
    empty_files_remove:            if (COMPTIME_EMPTY_FILES_REMOVE)           std.ArrayList(FileResult) else void,
    end_of_line:                   if (COMPTIME_END_OF_LINE)                  std.ArrayList(FileResult) else void,
    empty_directories:             if (COMPTIME_EMPTY_DIRECTORIES)            std.ArrayList(FileResult) else void,
    empty_directories_remove:      if (COMPTIME_EMPTY_DIRECTORIES_REMOVE)     std.ArrayList(FileResult) else void,
    files_newer_atime:             if (COMPTIME_FILES_NEWER_ATIME)            std.ArrayList(FileResult) else void,
    files_newer_ctime:             if (COMPTIME_FILES_NEWER_CTIME)            std.ArrayList(FileResult) else void,
    files_newer_mtime:             if (COMPTIME_FILES_NEWER_MTIME)            std.ArrayList(FileResult) else void,
    files_older_atime:             if (COMPTIME_FILES_OLDER_ATIME)            std.ArrayList(FileResult) else void,
    files_older_ctime:             if (COMPTIME_FILES_OLDER_CTIME)            std.ArrayList(FileResult) else void,
    files_older_mtime:             if (COMPTIME_FILES_OLDER_MTIME)            std.ArrayList(FileResult) else void,
    full_path_size:                if (COMPTIME_FULL_PATH_SIZE)               std.ArrayList(FileResult) else void,
    integrity_files:               if (COMPTIME_INTEGRITY_FILES_PARALLEL or COMPTIME_INTEGRITY_FILES) std.ArrayList(FileResult) else void,
    large_files:                   if (COMPTIME_LARGE_FILES)                  std.ArrayList(FileResult) else void,
    last_access_files:             if (COMPTIME_LAST_ACCESS_FILES)            std.ArrayList(FileResult) else void,
    legacy_files:                  if (COMPTIME_LEGACY_FILES)                 std.ArrayList(FileResult) else void,
    links_shortcuts:               if (COMPTIME_LINKS_SHORTCUTS)              std.ArrayList(FileResult) else void,
    links_shortcuts_remove:        if (COMPTIME_LINKS_SHORTCUTS_REMOVE)       std.ArrayList(FileResult) else void,
    magic_numbers:                 if (COMPTIME_MAGIC_NUMBERS)                std.ArrayList(FileResult) else void,
    many_items_directories:        if (COMPTIME_MANY_ITEMS_DIRECTORIES)       std.ArrayList(FileResult) else void,
    no_extension:                  if (COMPTIME_NO_EXTENSION)                 std.ArrayList(FileResult) else void,
    nonportable_chars:             if (COMPTIME_NONPORTABLE_CHARS)            std.ArrayList(FileResult) else void,
    one_item_directories:          if (COMPTIME_ONE_ITEM_DIRECTORIES)         std.ArrayList(FileResult) else void,
    ownerships_permissions:        if (COMPTIME_OWNERSHIPS_PERMISSIONS)       std.ArrayList(FileResult) else void,
    parse_files:                   if (COMPTIME_PARSE_FILES)                  std.ArrayList(FileResult) else void,
    temporary_files:               if (COMPTIME_TEMPORARY_FILES)              std.ArrayList(FileResult) else void,
    temporary_files_remove:        if (COMPTIME_TEMPORARY_FILES_REMOVE)       std.ArrayList(FileResult) else void,
    utf8_encoding:                 if (COMPTIME_UTF8_ENCODING)                std.ArrayList(FileResult) else void,
    wrong_dates:                   if (COMPTIME_WRONG_DATES)                  std.ArrayList(FileResult) else void,
} else void;

/// One command: its aliases are derived as `--long, -short, long, /short`, so they cannot drift apart
const Command = struct {
    on:    bool, // built in? (COMPTIME_*)
    long:  []const u8,
    short: []const u8,
    info:  []const u8,
    cfg:   []const u8 = "", // what config.json can customize, if anything
};

// A message stays available when any command that can print it is built in; the
// multithreaded (_mt) and removal (_rm) variants count as their base command.
const empty_on:     bool = COMPTIME_EMPTY_FILES     or COMPTIME_EMPTY_DIRECTORIES or COMPTIME_EMPTY_FILES_REMOVE or COMPTIME_EMPTY_DIRECTORIES_REMOVE;
const integrity_on: bool = COMPTIME_INTEGRITY_FILES or COMPTIME_INTEGRITY_FILES_PARALLEL;
const links_on:     bool = COMPTIME_LINKS_SHORTCUTS or COMPTIME_LINKS_SHORTCUTS_REMOVE;
const temp_on:      bool = COMPTIME_TEMPORARY_FILES or COMPTIME_TEMPORARY_FILES_REMOVE;

/// Spacing constant for alignment - matches the largest header string size in output
pub const ALIGNED_SPACES: u32 = 52;

pub const HEADER_START = if (COMPTIME_STDOUT) "DataChecker v"                                            else "";
pub const HEADER_END   = if (COMPTIME_STDOUT) " by Marcos Mazoti - https://mazoti.github.io/datachecker" else "";

pub const USAGE = if (COMPTIME_STDOUT)
    \\Usage:
    \\
    \\    datachecker <folder>
    \\              or
    \\    datachecker <command> <folder>
    \\              or
    \\    datachecker config
    \\        Create a config.json file with the default configuration
    \\
    \\Commands/Aliases:
    \\
    \\
    else "";

// The order of this table is the order of the help text.
const commands = [_]Command {
    .{ .on = COMPTIME_COMPRESSED_FILES,                .long = "compressed",             .short = "c",    .info = "Search for optimization opportunities in lossless compressed files"                          },
    .{ .on = COMPTIME_CONFIDENTIAL_FILES,              .long = "confidential",           .short = "conf", .info = "Search for confidential data in files",                       .cfg = "search patterns"       },
    .{ .on = COMPTIME_DEBUG_INFO,                      .long = "debuginfo",              .short = "di",   .info = "Search for binary files with debug information"                                              },
    .{ .on = COMPTIME_DIRECTORY_FILE_NAME_SIZE,        .long = "dirsize",                .short = "ds",   .info = "Search for directories or files with excessively long names", .cfg = "length threshold"      },
    .{ .on = COMPTIME_DUPLICATE_CHARS_FILES,           .long = "dupchars",               .short = "dc",   .info = "Search for duplicate characters in file names"                                               },
    .{ .on = COMPTIME_DUPLICATE_FILES_PARALLEL,        .long = "duplicate_mt",           .short = "dmt",  .info = "Search for duplicate files using multithreading"                                             },
    .{ .on = COMPTIME_DUPLICATE_FILES_REMOVE,          .long = "duplicate_rm",           .short = "drm",  .info = "Remove duplicate files"                                                                      },
    .{ .on = COMPTIME_DUPLICATE_FILES_PARALLEL_REMOVE, .long = "duplicate_rmt",          .short = "drmt", .info = "Remove duplicate files using multithreading"                                                 },
    .{ .on = COMPTIME_DUPLICATE_FILES,                 .long = "duplicate",              .short = "d",    .info = "Search for duplicate files"                                                                  },
    .{ .on = COMPTIME_EMPTY_FILES_REMOVE,              .long = "empty_rm",               .short = "efrm", .info = "Remove empty files"                                                                          },
    .{ .on = COMPTIME_EMPTY_FILES,                     .long = "empty_files",            .short = "ef",   .info = "Search for empty files"                                                                      },
    .{ .on = COMPTIME_EMPTY_DIRECTORIES_REMOVE,        .long = "empty_dirs_rm",          .short = "edrm", .info = "Remove empty directories"                                                                    },
    .{ .on = COMPTIME_EMPTY_DIRECTORIES,               .long = "empty_dirs",             .short = "ed",   .info = "Search for empty directories"                                                                },
    .{ .on = COMPTIME_END_OF_LINE,                     .long = "end_of_line",            .short = "eol",  .info = "Search for wrong line terminator in text files",              .cfg = "terminator"            },
    .{ .on = COMPTIME_FILES_NEWER_ATIME,               .long = "files_newer_atime",      .short = "fna",  .info = "Search for files with newer access time",                     .cfg = "time"                  },
    .{ .on = COMPTIME_FILES_NEWER_CTIME,               .long = "files_newer_ctime",      .short = "fnc",  .info = "Search for files with newer change time",                     .cfg = "time"                  },
    .{ .on = COMPTIME_FILES_NEWER_MTIME,               .long = "files_newer_mtime",      .short = "fnm",  .info = "Search for files with newer modified time",                   .cfg = "time"                  },
    .{ .on = COMPTIME_FILES_OLDER_ATIME,               .long = "files_older_atime",      .short = "foa",  .info = "Search for files with older access time",                     .cfg = "time"                  },
    .{ .on = COMPTIME_FILES_OLDER_CTIME,               .long = "files_older_ctime",      .short = "foc",  .info = "Search for files with older change time",                     .cfg = "time"                  },
    .{ .on = COMPTIME_FILES_OLDER_MTIME,               .long = "files_older_mtime",      .short = "fom",  .info = "Search for files with older modified time",                   .cfg = "time"                  },
    .{ .on = COMPTIME_FULL_PATH_SIZE,                  .long = "full_path_size",         .short = "fps",  .info = "Search for excessively long absolute paths",                  .cfg = "path length threshold" },
    .{ .on = COMPTIME_INTEGRITY_FILES_PARALLEL,        .long = "integrity_mt",           .short = "imt",  .info = "Create/verify file hashes using multithreading"                                              },
    .{ .on = COMPTIME_INTEGRITY_FILES,                 .long = "integrity",              .short = "i",    .info = "Create/verify file hashes"                                                                   },
    .{ .on = COMPTIME_LARGE_FILES,                     .long = "large_files",            .short = "lf",   .info = "Search for large files",                                      .cfg = "size threshold"        },
    .{ .on = COMPTIME_LAST_ACCESS_FILES,               .long = "last_access",            .short = "la",   .info = "Search for files not accessed recently",                      .cfg = "time period"           },
    .{ .on = COMPTIME_LEGACY_FILES,                    .long = "legacy_files",           .short = "lef",  .info = "Search for files using outdated formats"                                                     },
    .{ .on = COMPTIME_LINKS_SHORTCUTS_REMOVE,          .long = "links_rm",               .short = "lrm",  .info = "Remove links and shortcuts"                                                                  },
    .{ .on = COMPTIME_LINKS_SHORTCUTS,                 .long = "links",                  .short = "l",    .info = "Search for links and shortcuts"                                                              },
    .{ .on = COMPTIME_MAGIC_NUMBERS,                   .long = "magic_numbers",          .short = "mn",   .info = "Search for files with mismatched magic numbers"                                              },
    .{ .on = COMPTIME_MANY_ITEMS_DIRECTORIES,          .long = "many_items",             .short = "mi",   .info = "Search for directories with an excessive number of items",    .cfg = "item threshold"        },
    .{ .on = COMPTIME_NO_EXTENSION,                    .long = "no_extension",           .short = "ne",   .info = "Search for files without extensions and attempt to identify them"                            },
    .{ .on = COMPTIME_NONPORTABLE_CHARS,               .long = "nonportable_chars",      .short = "nc",   .info = "Search for non-portable characters in absolute paths"                                        },
    .{ .on = COMPTIME_ONE_ITEM_DIRECTORIES,            .long = "one_item_dir",           .short = "oid",  .info = "Search for directories containing only one item"                                             },
    .{ .on = COMPTIME_OWNERSHIPS_PERMISSIONS,          .long = "ownerships_permissions", .short = "op",   .info = "Search for invalid user, group or overly permissive items (e.g., 777)"                       },
    .{ .on = COMPTIME_PARSE_FILES,                     .long = "parse_files",            .short = "pf",   .info = "Parse files looking for errors"                                                              },
    .{ .on = COMPTIME_TEMPORARY_FILES_REMOVE,          .long = "temp_rm",                .short = "trm",  .info = "Remove temporary files"                                                                      },
    .{ .on = COMPTIME_TEMPORARY_FILES,                 .long = "temp_files",             .short = "tf",   .info = "Search for temporary files"                                                                  },
    .{ .on = COMPTIME_UTF8_ENCODING,                   .long = "utf8",                   .short = "u",    .info = "Search for non-UTF8 encoded text files"                                                      },
    .{ .on = COMPTIME_WRONG_DATES,                     .long = "wrong_dates",            .short = "wd",   .info = "Search for files with timestamps in the future"                                              },
};

/// Usage followed by one entry for every command that is built in.
pub const HELP = blk: {
    if (!COMPTIME_STDOUT) break :blk "";
    var text: []const u8 = USAGE;
    for (commands) |c| { if (c.on) text = text ++ helpEntry(c); }
    break :blk text;
};

pub const CONFIG_MESSAGE_CREATE              = console("Creating config.json...");

// Summary messages
pub const BYTES_TOTAL                        = console("byte");
pub const BYTES_TOTALS                       = console("bytes");

pub const DIRECTORIES_TOTAL                  = console("directory");
pub const DIRECTORIES_TOTALS                 = console("directories");

pub const FILES_TOTAL                        = console("file");
pub const FILES_TOTALS                       = console("files");

pub const DIR_FILE_NAME_SIZE_TOTAL           = console("file or directory");
pub const DIR_FILE_NAME_SIZE_TOTALS          = console("files or directories");

pub const DUPLICATE_CHARS_FILES_TOTAL        = console("item with duplicate characters");
pub const DUPLICATE_CHARS_FILES_TOTALS       = console("items with duplicate characters");

pub const LINKS_SHORTCUTS_TOTAL              = console("link/shortcut");
pub const LINKS_SHORTCUTS_TOTALS             = console("links/shortcuts");

pub const FULL_PATH_SIZE_TOTAL               = console("path found");
pub const FULL_PATH_SIZE_TOTALS              = console("paths found");

pub const INTEGRITY_FILES_TOTAL              = console("hash processed");
pub const INTEGRITY_FILES_TOTALS             = console("hashes processed");

pub const NONPORTABLE_CHARS_TOTAL            = console("item with non-portable characters");
pub const NONPORTABLE_CHARS_TOTALS           = console("items with non-portable characters");

pub const PARSE_FILES_TOTAL                  = console("error found");
pub const PARSE_FILES_TOTALS                 = console("errors found");

// Header messages
pub const CONFIG_MESSAGE_HEADER              = header("Loading config.json...");
pub const CONFIG_MESSAGE_HEADER_DEFAULT      = header("Loading default configuration...");
pub const COMPRESSED_FILES_HEADER            = header("Looking for compressed files...");
pub const CONFIDENTIAL_FILES_HEADER          = header("Looking for confidential files...");
pub const DEBUG_INFO_HEADER                  = header("Looking for debug info in binary files...");
pub const DIR_FILE_NAME_SIZE_HEADER          = header("Looking for long names...");
pub const DUPLICATE_CHARS_FILES_HEADER       = header("Looking for duplicate characters...");
pub const DUPLICATE_FILES_HEADER             = header("Looking for duplicate files...");
pub const DUPLICATE_FILES_PARALLEL_HEADER    = header("Looking for duplicate files in parallel...");
pub const FILES_NEWER_ATIME_HEADER           = header("Looking for files with newer access time...");
pub const FILES_NEWER_CTIME_HEADER           = header("Looking for files with newer change time...");
pub const FILES_NEWER_MTIME_HEADER           = header("Looking for files with newer modified time...");
pub const FILES_OLDER_ATIME_HEADER           = header("Looking for files with older access time...");
pub const FILES_OLDER_CTIME_HEADER           = header("Looking for files with older change time...");
pub const FILES_OLDER_MTIME_HEADER           = header("Looking for files with older modified time...");
pub const LINKS_SHORTCUTS_HEADER             = header("Looking for links and shortcuts...");
pub const EMPTY_DIRECTORIES_HEADER           = header("Looking for empty directories...");
pub const EMPTY_FILES_HEADER                 = header("Looking for empty files...");
pub const END_OF_LINE_HEADER                 = header("Looking for wrong line terminators in text files...");
pub const INTEGRITY_FILES_HEADER             = header("Checking file integrity...");
pub const INTEGRITY_FILES_PARALLEL_HEADER    = header("Checking file integrity in parallel...");
pub const FULL_PATH_SIZE_HEADER              = header("Looking for long paths...");
pub const JSON_OUTPUT_HEADER                 = header("Writing results in JSON output...");
pub const LARGE_FILES_HEADER                 = header("Looking for large files...");
pub const LAST_ACCESS_HEADER                 = header("Looking for files accessed a long time ago...");
pub const LEGACY_FILES_HEADER                = header("Looking for legacy files...");
pub const MAGIC_NUMBERS_HEADER               = header("Looking for files with wrong magic numbers...");
pub const MANY_ITEMS_DIRECTORIES_HEADER      = header("Looking for directories with many items...");
pub const NO_EXTENSION_HEADER                = header("Looking for files with no extension...");
pub const NONPORTABLE_CHARS_HEADER           = header("Looking for non-portable characters...");
pub const OWNERSHIPS_PERMISSIONS_HEADER      = header("Checking ownerships and permissions...");
pub const ONE_ITEM_DIRECTORIES_HEADER        = header("Looking for directories with one item...");
pub const PARSE_FILES_HEADER                 = header("Looking for errors while parsing files...");
pub const TEMPORARY_FILES_HEADER             = header("Looking for temporary files...");
pub const UTF8_ENCODING_HEADER               = header("Looking for text files not encoded in UTF-8...");
pub const WRONG_DATES_HEADER                 = header("Looking for files with wrong dates...");

// Warning messages
pub const COMPRESSED_FILES_WARNING           = report(COMPTIME_COMPRESSED_FILES,         "\"{s}\" compression could be improved");
pub const CONFIDENTIAL_FILES_WARNING         = report(COMPTIME_CONFIDENTIAL_FILES,       "\"{s}\" has confidential data");
pub const DEBUG_INFO_WARNING                 = report(COMPTIME_DEBUG_INFO,               "\"{s}\" has debug/symbol information");
pub const DIRECTORY_FILE_NAME_SIZE_WARNING   = report(COMPTIME_DIRECTORY_FILE_NAME_SIZE, "\"{s}\" is longer than {d} characters");
pub const EMPTY_WARNING                      = report(empty_on,                          "\"{s}\" is empty");
pub const END_OF_LINE_WARNING                = report(COMPTIME_END_OF_LINE,              "\"{s}\" has an invalid end-of-line terminator");
pub const FULL_PATH_SIZE_WARNING             = report(COMPTIME_FULL_PATH_SIZE,           "Path \"{s}\" is longer than {d} characters");
pub const LINKS_SHORTCUTS_WARNING            = report(links_on,                          "\"{s}\" is not portable");
pub const LARGE_FILES_WARNING                = report(COMPTIME_LARGE_FILES,              "File \"{s}\" is larger than {d} bytes");
pub const LAST_ACCESS_FILES_WARNING          = report(COMPTIME_LAST_ACCESS_FILES,        "\"{s}\" last access was {d} ns ago");
pub const LEGACY_FILES_WARNING               = report(COMPTIME_LEGACY_FILES,             "\"{s}\" has a legacy format \"{s}\"");
pub const MANY_ITEMS_DIRECTORIES_WARNING     = report(COMPTIME_MANY_ITEMS_DIRECTORIES,   "\"{s}\" has more than {d} items");
pub const NO_EXTENSION_WARNING               = report(COMPTIME_NO_EXTENSION,             "Format of \"{s}\" was not found");
pub const NONPORTABLE_CHARS_WARNING          = report(COMPTIME_NONPORTABLE_CHARS,        "\"{s}\" has a non-portable character");
pub const ONE_ITEM_DIRECTORIES_WARNING       = report(COMPTIME_ONE_ITEM_DIRECTORIES,     "\"{s}\" has one item");
pub const OWNERSHIPS_PERMISSIONS_WARNING     = report(COMPTIME_OWNERSHIPS_PERMISSIONS,   "\"{s}\" has permission 777");
pub const OWNERSHIPS_PERMISSIONS_GID_WARNING = report(COMPTIME_OWNERSHIPS_PERMISSIONS,   "\"{s}\" has invalid group ID \"{d}\"");
pub const OWNERSHIPS_PERMISSIONS_UID_WARNING = report(COMPTIME_OWNERSHIPS_PERMISSIONS,   "\"{s}\" has invalid user ID \"{d}\"");
pub const TEMPORARY_FILES_WARNING            = report(temp_on,                           "\"{s}\" is a temporary file");
pub const UTF8_ENCODING_WARNING              = report(COMPTIME_UTF8_ENCODING,            "\"{s}\" is not encoded in UTF-8");
pub const WRONG_DATES_WARNING                = report(COMPTIME_WRONG_DATES,              "File \"{s}\" has a date in the future");

// Check messages
pub const COMPRESSED_FILES_CHECK             = report(COMPTIME_COMPRESSED_FILES,         "\"{s}\" has an uncommon compression method");
pub const DUPLICATE_CHARS_FILES_CHECK        = report(COMPTIME_DUPLICATE_CHARS_FILES,    "\"{s}\" has a duplicate character");
pub const DUPLICATE_CHARS_FILES_CHECK_EXT    = report(COMPTIME_DUPLICATE_CHARS_FILES,    "\"{s}\" has a duplicate extension");
pub const INTEGRITY_FILES_CHECK              = report(integrity_on,                      "\"{s}\" {s} hash created");
pub const NO_EXTENSION_CHECK                 = report(COMPTIME_NO_EXTENSION,             "Format of \"{s}\" could be \"{s}\"");

// Error messages
pub const END_OF_LINE_ERROR                  = console("Invalid line terminator in configuration");
pub const INTEGRITY_FILES_ERROR              = report(integrity_on,                      "\"{s}\" has a different {s} hash");
pub const INTEGRITY_FILES_ERROR_CHAR         = report(integrity_on,                      "\"{s}\" has an invalid character in its hash");
pub const LINKS_SHORTCUTS_ERROR              = report(links_on,                          "\"{s}\" target was not found");
pub const MAGIC_NUMBERS_ERROR                = report(COMPTIME_MAGIC_NUMBERS,            "\"{s}\" has a wrong magic number");
pub const PARSE_FILES_ERROR                  = report(COMPTIME_PARSE_FILES,              "Can't parse \"{s}\"");

// Ok message
pub const INTEGRITY_FILES_OK                 = report(integrity_on, "\"{s}\" {s} verified");

// System messages
pub const OK_MESSAGE                         = console("OK");
pub const DISABLED_MESSAGE                   = console("DISABLED");
pub const QUIT_MESSAGE                       = console("Press Enter to quit");
pub const TOTAL_MESSAGE                      = console(" Total:");
pub const CHECK_MESSAGE                      = console(" CHECK  ");
pub const ERROR_MESSAGE                      = console(" ERROR  ");
pub const FOUND_MESSAGE                      = console(" FOUND  ");
pub const KEEPING_MESSAGE                    = console(" KEEPING ");
pub const OK_MESSAGE_FILE                    = console("   OK   ");

pub const REMOVING_MESSAGE                   = console("REMOVING ");
pub const WARNING_MESSAGE                    = console("WARNING ");

// System error messages
pub const ERROR_ACCESS_DENIED_PATH           = "\"{s}\": access denied";
pub const ERROR_ALLOC_MEM                    = "Failed to allocate memory for path \"{s}\": \"{}\"";
pub const ERROR_APPEND_PATH                  = "Failed to append path to list: \"{}\"";
pub const ERROR_COMMAND_NOT_FOUND            = "Command \"{s}\" not found";
pub const ERROR_CONFIG_FILE                  = "config.json already exists";
pub const ERROR_CONFIG_FILE_PARSE            = "Can't parse config.json";
pub const ERROR_EMPTY_PATH                   = "Input folder is empty in config.json";
pub const ERROR_FILE_BUSY                    = "\"{s}\" is busy";
pub const ERROR_HASH_FILE                    = "Failed to hash file \"{s}\": \"{}\"";
pub const ERROR_INPUT_DIRECTORY              = "Can't read input directory";
pub const ERROR_INSERT_HASHMAP               = "Failed to insert into hash map: \"{}\"";
pub const ERROR_PERMISSION_DENIED            = "\"{s}\": permission denied";
pub const ERROR_READING_FILE                 = "\"{s}\" is unreadable";
pub const ERROR_READ_ONLY_FS                 = "\"{s}\" is on a read-only filesystem";
pub const ERROR_STREAM_TOO_LONG              = "\"{s}\" is larger than the buffer";
pub const ERROR_UNEXPECTED_FILE              = "Unexpected error processing file \"{s}\"";

fn helpEntry(comptime c: Command) []const u8 {
    return "    --" ++ c.long ++ ", -" ++ c.short ++ ", " ++ c.long ++ ", /" ++ c.short ++ "\n" ++
        "        " ++ c.info ++ "\n" ++
        (if (c.cfg.len > 0) "        (create config.json to customize " ++ c.cfg ++ ")\n" else "") ++
        "\n";
}

fn gate(comptime on: bool, comptime text: []const u8) []const u8      { return if (on) text else "";                        }
fn console(comptime text: []const u8) []const u8                      { return gate(COMPTIME_STDOUT, text);          }
fn report(comptime check: bool, comptime text: []const u8) []const u8 { return gate(COMPTIME_STDOUT or check, text); }

fn header(comptime text: []const u8) []const u8 {
    if (text.len >= ALIGNED_SPACES) @compileError("header is wider than ALIGNED_SPACES: " ++ text);
    return console(text);
}

comptime {
    // No two commands may share a name or an alias
    @setEvalBranchQuota(100_000);
    for (commands, 0..) |a, i| {
        for (commands[i + 1 ..]) |b| {
            if (std.mem.eql(u8, a.long, b.long))   @compileError("duplicate command: --" ++ a.long);
            if (std.mem.eql(u8, a.short, b.short)) @compileError("duplicate alias: -"    ++ a.short);
        }
    }

    if (COMPTIME_EMOJI_COLOR and !COMPTIME_STDOUT)                                       @compileError("COMPTIME_EMOJI_COLOR requires COMPTIME_STDOUT to be true");
    if (COMPTIME_JSON_OUTPUT_COMPRESSED and !COMPTIME_JSON_OUTPUT)                       @compileError("COMPTIME_JSON_OUTPUT_COMPRESSED requires COMPTIME_JSON_OUTPUT to be true");
    if (COMPTIME_IO_BUFFER_SIZE < DEFAULT_JSON_CONFIG.len)                               @compileError("COMPTIME_IO_BUFFER_SIZE must be at least DEFAULT_JSON_CONFIG.len");
    if (COMPTIME_DUPLICATE_FILES_REMOVE and !COMPTIME_DUPLICATE_FILES)                   @compileError("COMPTIME_DUPLICATE_FILES_REMOVE requires COMPTIME_DUPLICATE_FILES to be true");
    if (COMPTIME_DUPLICATE_FILES_PARALLEL_REMOVE and !COMPTIME_DUPLICATE_FILES_PARALLEL) @compileError("COMPTIME_DUPLICATE_FILES_PARALLEL_REMOVE requires COMPTIME_DUPLICATE_FILES_PARALLEL to be true");
    if (COMPTIME_LINKS_SHORTCUTS != COMPTIME_LINKS_SHORTCUTS_REMOVE)                     @compileError("COMPTIME_LINKS_SHORTCUTS must be equal to COMPTIME_LINKS_SHORTCUTS_REMOVE");
    if (!COMPTIME_STDOUT and !COMPTIME_SYSTEM_EXIT_CODE and !COMPTIME_JSON_OUTPUT)       @compileError("NO OUTPUT: at least one of COMPTIME_STDOUT/COMPTIME_SYSTEM_EXIT_CODE/COMPTIME_JSON_OUTPUT must be true");
}

// ---------------------------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------------------------

// Declarations are analysed lazily; this forces every string (and header-width guard) to be checked.
test "every string is valid" {
    std.testing.refAllDecls(@This());
}
