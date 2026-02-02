# VCDIFF Dart Implementation

This document describes the implementation details of the VCDIFF (RFC 3284) decoder in Dart.

## Architecture

The implementation follows a clean, modular architecture with the following components:

### Core Components

#### 1. Constants (`lib/src/constants.dart`)
All RFC 3284 constants are defined with descriptive names and comments referencing their origin:
- Magic bytes and version
- Header and window indicator flags
- Varint encoding constants
- Address cache configuration
- Adler32 checksum constants

#### 2. Exceptions (`lib/src/exceptions.dart`)
Hierarchical exception types for detailed error reporting:
- `VcdiffException` - Base exception
- `InvalidMagicException` - Wrong magic bytes
- `InvalidVersionException` - Unsupported version
- `InvalidFormatException` - Malformed VCDIFF data
- `CorruptedDataException` - Truncated or corrupted data
- `InvalidChecksumException` - Checksum validation failure

#### 3. Types (`lib/src/types.dart`)
Immutable data structures representing VCDIFF components:
- `Header` - File header (magic, version, indicator)
- `Window` - Delta window with all sections
- `InstructionType` - Enum for ADD, RUN, COPY, NOOP
- `Instruction` - Code table entry
- `RuntimeInstruction` - Instruction with resolved size and data
- `ParsedDelta` - Complete parsed delta structure

#### 4. Varint Reader (`lib/src/varint.dart`)
Variable-length integer decoder:
- Reads up to 5 bytes for 32-bit integers
- Handles continuation bit (0x80)
- Returns both value and bytes consumed
- Validates terminated varints

#### 5. Adler32 (`lib/src/adler32.dart`)
Checksum implementation for VCD_ADLER32 extension:
- Base 65521 modulo arithmetic
- Optimized batch processing (NMAX = 5552)
- Computes checksum with initial value

#### 6. Code Table (`lib/src/code_table.dart`)
Default RFC 3284 instruction code table:
- 256 entries, 2 slots each
- Entry 0: RUN with size 0
- Entries 1-18: ADD with sizes 0-17
- Entries 19-162: COPY with modes 0-8, sizes 0,4-18
- Entries 163-234: Combined ADD+COPY (modes 0-5)
- Entries 235-246: Combined ADD+COPY (modes 6-8)
- Entries 247-255: Combined COPY+ADD

#### 7. Address Cache (`lib/src/address_cache.dart`)
Efficient address decoding for COPY instructions:
- **Near cache**: 4 slots, most recently used addresses
- **Same cache**: 3×256 slots, modulo-based addressing
- **Mode 0 (SELF)**: Direct address from stream
- **Mode 1 (HERE)**: Offset from current position  
- **Modes 2-5**: Near cache with offset
- **Modes 6-8**: Same cache with byte index

#### 8. Parser (`lib/src/parser.dart`)
Parses VCDIFF file structure:
- Validates header (magic bytes, version, indicator)
- Rejects unsupported features (compression, custom tables, app headers)
- Parses windows with all sections
- Handles VCD_ADLER32 checksum extension
- Validates all varints and section lengths

#### 9. Decoder (`lib/src/decoder.dart`)
Main decoding logic:
- Processes all windows sequentially
- Executes instructions:
  - **ADD**: Append data to target
  - **RUN**: Repeat byte n times
  - **COPY**: Copy from source or target (handles self-referential copies)
- Validates Adler32 checksums
- Accumulates target data across windows

## Implementation Decisions

### 1. Immutable Data Structures
All parsed structures are immutable (`final` fields) following Dart best practices. This simplifies reasoning about state and prevents accidental mutations.

### 2. Typed Lists (Uint8List)
Binary data is represented using `Uint8List` for:
- Efficient memory usage
- Compatibility with dart:io File APIs
- Type safety for binary operations

### 3. Exception-based Error Handling
Errors are reported through typed exceptions rather than error codes:
- More idiomatic Dart
- Provides detailed context in error messages
- Allows for specific exception handling

### 4. Records for Return Values
Dart 3 records are used where multiple values need to be returned:
```dart
({int value, int bytesRead}) readVarint(...)
```

### 5. No Hard-coded Literals
All numeric values are defined as named constants with RFC references:
```dart
/// First magic byte: 'V' with high bit set
const int vcdiffMagic1 = 0xD6;
```

### 6. Self-referential COPY Handling
COPY instructions that reference the target being built are handled byte-by-byte to support overlapping copies (required by RFC 3284).

## Test Coverage

The implementation passes all 85 tests from the vcdiff-tests suite:

### Targeted Positive Tests (32 tests)
- Basic operations (4 tests)
- Varint boundary tests (21 tests): 0, 127, 128, 16383, 16384, 2097151, 2097152
- Code table coverage (6 tests): All 256 code table entries
- Empty files test

### General Positive Tests (20 tests)
- Binary data: 64 bytes, 1KB, 64KB
- JSON data: 1KB, 64KB
- Modifications: append, delete, insert, modify

### Targeted Negative Tests (33 tests)
- Invalid headers (11 tests)
- Window violations (7 tests)
- Delta section errors (5 tests)
- Instruction errors (5 tests)
- Address cache errors (2 tests)
- Format violations (3 tests)

## Compatibility

Works with VCDIFF files created by xdelta3:
```bash
xdelta3 -e -S -A -s source.txt target.txt delta.vcdiff
```

Flags:
- `-e`: encode (create delta)
- `-S`: no secondary compression
- `-A`: no application header

## Performance Considerations

1. **BytesBuilder**: Used for efficient byte accumulation
2. **Batch Adler32**: Processes up to 5552 bytes before modulo operation
3. **Pre-allocated Caches**: Near and same caches allocated once per window
4. **Direct Array Access**: Minimizes overhead in hot paths

## File Structure

```
lib/
  src/
    constants.dart       # RFC 3284 constants
    exceptions.dart      # Exception types
    types.dart          # Data structures
    varint.dart         # Variable-length integers
    adler32.dart        # Checksum computation
    code_table.dart     # Instruction code table
    address_cache.dart  # Address decoding
    parser.dart         # File structure parsing
    decoder.dart        # Instruction execution
  vcdiff.dart           # Public API

test/
  vcdiff_test.dart      # 85 integration tests
```

## Limitations

1. **No Encoder**: This is a decoder-only implementation
2. **No Secondary Compression**: gzip, bzip2 not supported
3. **No Custom Code Tables**: Only default RFC 3284 table
4. **No Application Headers**: Custom headers not supported

These limitations match the test suite requirements and simplify the implementation while maintaining RFC 3284 compliance for core functionality.

## Future Enhancements

Potential improvements (not currently planned):
- Streaming decoder for large files
- Encoder implementation
- Performance optimizations with native extensions
- Support for custom code tables
- CLI tool for command-line decoding

## References

- [RFC 3284](https://tools.ietf.org/html/rfc3284) - The VCDIFF specification
- [vcdiff-go](https://github.com/ably-forks/vcdiff-go) - Go reference implementation
- [vcdiff-tests](https://github.com/ably-forks/vcdiff-tests) - Test suite
