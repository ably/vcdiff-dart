# VCDIFF Dart Decoder

A Dart implementation of a VCDIFF (RFC 3284) decoder for efficient binary differencing and compression.

## Overview

This library provides a VCDIFF decoder that can decode delta files created according to RFC 3284 - The VCDIFF Generic Differencing and Compression Data Format. VCDIFF is a format for expressing one data stream as a variant of another data stream, commonly used for binary differencing, compression, and patch applications.

## Features

- **RFC 3284 Compliant**: Full implementation of the VCDIFF decoding specification
- **Comprehensive Validation**: Support for all VCDIFF instruction types (ADD, COPY, RUN)
- **Address Caching**: Efficient decoding with proper address cache implementation
- **Checksum Validation**: Full Adler-32 checksum validation support
- **Robust Error Handling**: Detailed error messages for debugging malformed files
- **Extensive Testing**: 85 test cases with reference test suite validation

## Limitations

- **Application Headers**: This implementation does not handle application header information
- **Secondary Compression**: This decoder does not support secondary compression (e.g., gzip, bzip2)
- **Custom Code Tables**: This decoder does not support custom instruction code tables
- **Compatibility**: Works with VCDIFF deltas created using `xdelta3 -e -S -A` (no secondary compression, no application header)

## Installation

Add this to your package's `pubspec.yaml` file:

```yaml
dependencies:
  vcdiff: ^0.1.0
```

## Usage

### Basic Decoding

```dart
import 'dart:io';
import 'package:vcdiff/vcdiff.dart';

void main() {
  // Read the source file
  final source = File('original.txt').readAsBytesSync();

  // Read the VCDIFF delta file
  final delta = File('changes.vcdiff').readAsBytesSync();

  // Decode the delta to reconstruct the target
  final target = decode(source, delta);

  // Write the result
  File('result.txt').writeAsBytesSync(target);
}
```

### Reusable Decoder

For decoding multiple deltas against the same source:

```dart
import 'dart:io';
import 'package:vcdiff/vcdiff.dart';

void main() {
  final source = File('original.txt').readAsBytesSync();
  final decoder = Decoder(source);

  // Decode multiple deltas
  final target1 = decoder.decode(File('delta1.vcdiff').readAsBytesSync());
  final target2 = decoder.decode(File('delta2.vcdiff').readAsBytesSync());
}
```

### Error Handling

The decoder provides specific exception types for different error conditions:

```dart
import 'package:vcdiff/vcdiff.dart';

void main() {
  try {
    final target = decode(source, delta);
  } on InvalidMagicException catch (e) {
    print('Invalid VCDIFF file: $e');
  } on InvalidVersionException catch (e) {
    print('Unsupported VCDIFF version: $e');
  } on InvalidChecksumException catch (e) {
    print('Checksum validation failed: $e');
  } on VcdiffException catch (e) {
    print('VCDIFF error: $e');
  }
}
```

## API Reference

### Core Functions

#### `decode(Uint8List source, Uint8List delta) → Uint8List`

Decodes a VCDIFF delta file using the provided source data and returns the reconstructed target data.

**Parameters:**
- `source`: The original source data (may be empty for deltas that don't reference source)
- `delta`: The VCDIFF delta file data

**Returns:**
- Decoded target data as Uint8List

**Throws:**
- `VcdiffException` if decoding fails (malformed delta, checksum validation failure, etc.)

#### `Decoder(Uint8List source)`

Creates a new decoder instance with the specified source data. Useful for decoding multiple deltas against the same source.

**Parameters:**
- `source`: The source data for decoding operations

**Methods:**
- `decode(Uint8List delta) → Uint8List`: Decodes a single VCDIFF delta using the decoder's source data

### Exception Types

- **`VcdiffException`**: Base exception for all VCDIFF errors
- **`InvalidMagicException`**: Invalid VCDIFF magic bytes
- **`InvalidVersionException`**: Unsupported VCDIFF version
- **`InvalidFormatException`**: Invalid VCDIFF format
- **`CorruptedDataException`**: Corrupted VCDIFF data
- **`InvalidChecksumException`**: Checksum validation failure

## Checksum Support

- **VCD_ADLER32**: This implementation detects and parses the VCD_ADLER32 extension (bit 0x04 in window indicator)
- **Non-standard Extension**: The Adler-32 checksum is not part of RFC 3284 but is supported by some implementations
- **Validation**: Full Adler-32 checksum validation is implemented and performed during decoding

## Testing

This implementation has been extensively tested with **100 total test cases**:

### Integration Tests (85 tests)
- **32 Targeted Positive Tests**: Exercise specific functionality (basic operations, varint boundaries, code table entries, etc.)
- **33 Targeted Negative Tests**: Validate proper error handling for malformed input
- **20 General Positive Tests**: Test with real-world binary and JSON data modifications

### Fuzz Tests (15 tests)
- **Random Byte Fuzzing**: 1,500+ iterations with random data
- **Mutation-Based Fuzzing**: ~750 mutations of valid deltas
- **Structure-Aware Fuzzing**: Malformed VCDIFF structures
- **Boundary Condition Fuzzing**: Edge cases and maximum values

See [FUZZING.md](FUZZING.md) for detailed fuzzing documentation.

Run tests:

```bash
# Run all tests (integration + fuzz)
dart test

# Run only integration tests
dart test test/vcdiff_test.dart

# Run only fuzz tests
dart test test/fuzz_test.dart
```

## Implementation Details

The decoder follows a clean architecture with separate components:

- **Varint Reader**: Variable-length integer decoding (RFC 3284 Section 2)
- **Adler32**: Checksum computation for VCD_ADLER32 extension
- **Code Table**: Default RFC 3284 instruction code table (256 entries)
- **Address Cache**: Efficient address decoding with near/same caches
- **Parser**: Header and window structure parsing
- **Decoder**: Instruction execution (ADD, COPY, RUN)

All numeric values are defined as named constants with RFC section references for maintainability.

## Creating VCDIFF Deltas

This is a decoder-only library. To create VCDIFF delta files, use tools like xdelta3:

```bash
# Create a VCDIFF delta (compatible with this decoder)
xdelta3 -e -S -A -s original.txt modified.txt delta.vcdiff

# Decode using this library
dart run your_script.dart
```

## License

This project is licensed under the Apache 2 License.

## References

- [RFC 3284: The VCDIFF Generic Differencing and Compression Data Format](https://tools.ietf.org/html/rfc3284)
- [xdelta3: VCDIFF binary diff tool](https://github.com/jmacd/xdelta)
- [VCDIFF Test Suite](https://github.com/ably-forks/vcdiff-tests)

## Contributing

Contributions are welcome. Please feel free to submit issues or pull requests.
