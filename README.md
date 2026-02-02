# VCDIFF Dart Decoder

A Dart implementation of a VCDIFF (RFC 3284) decoder for efficient binary differencing and compression.

## Overview

This library provides a VCDIFF decoder that can decode delta files created according to RFC 3284 - The VCDIFF Generic Differencing and Compression Data Format. VCDIFF is a format for expressing one data stream as a variant of another data stream, commonly used for binary differencing, compression, and patch applications.

## Features

- **RFC 3284 Compliant**: Full implementation of the VCDIFF decoding specification including support for all VCDIFF instruction types (ADD, COPY, RUN)
- **Address Caching**: Efficient decoding with address cache implementation
- **Checksum Validation**: Adler-32 checksum validation support
- **Robust Error Handling**: Detailed error messages for debugging malformed files
- **Extensive Testing**: 85 test cases with reference test suite validation

## Limitations

- **Application Headers**: This implementation does not handle application header information
- **Secondary Compression**: This decoder does not support secondary compression (eg, gzip, bzip2)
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

This implementation has been tested via a combination of the tests in https://github.com/ably/vcdiff-tests plus fuzz tests.See [FUZZING.md](FUZZING.md) for detailed fuzzing documentation.

Run tests:

```bash
# Run all tests (integration + fuzz)
dart test

# Run only integration tests
dart test test/vcdiff_test.dart

# Run only fuzz tests
dart test test/fuzz_test.dart
```

## Creating VCDIFF Deltas

This is a decoder-only library. To create compatible VCDIFF delta files, use tools such as [xdelta3](https://github.com/xorgy/xdelta3):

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
- [xdelta3: VCDIFF binary diff tool](https://github.com/xorgy/xdelta3)
- [VCDIFF Test Suite](https://github.com/ably-forks/vcdiff-tests)

## Contributing

Contributions are welcomed. Please follow these guidelines.

### Getting Started

1. **Fork the repository** on GitHub
2. **Clone your fork** with submodules:
   ```bash
   git clone --recursive https://github.com/YOUR_USERNAME/vcdiff-dart.git
   cd vcdiff-dart/vcdiff
   ```
3. **Install dependencies**:
   ```bash
   dart pub get
   ```
4. **Create a feature branch**:
   ```bash
   git checkout -b feature/your-feature-name
   ```
5. **Make your changes** and commit them with clear messages
6. **Run tests** to ensure everything works:
   ```bash
   dart test
   ```
7. **Submit a pull request** to the main repository

### Development Standards

#### Code Style
- Follow [Effective Dart](https://dart.dev/guides/language/effective-dart) guidelines
- Use `dart format .` to format code automatically
- Keep functions focused and well-documented
- Use descriptive variable and function names

#### Testing
- Write tests for all new features and bug fixes
- Ensure all existing tests pass before submitting
- Add fuzz tests for complex parsing logic
- Aim for >90% code coverage

#### Documentation
- Update README.md for API changes
- Add dartdoc comments for public APIs
- Update CHANGELOG.md following [Keep a Changelog](https://keepachangelog.com/)
- Include code examples for new features

#### Commit Messages
- Use clear, descriptive commit messages
- Format: `type: description` (e.g., `feat: add support for custom code tables`)
- Types: `feat`, `fix`, `docs`, `test`, `refactor`, `perf`, `chore`

### Pre-submission Checklist

Before submitting your pull request, verify:

- [ ] `dart analyze` passes with no warnings
- [ ] `dart format .` has been run
- [ ] `dart test` passes all tests (100/100)
- [ ] New code has test coverage
- [ ] Documentation is updated
- [ ] CHANGELOG.md is updated
- [ ] Commit messages are clear and descriptive

Run all checks at once:
```bash
dart analyze && dart format . && dart test
```

### Reporting Issues

When reporting bugs, please include:

- **Dart version**: Output of `dart --version`
- **Operating system**: e.g., macOS 14.0, Ubuntu 22.04
- **Minimal reproduction**: Smallest code that reproduces the issue
- **Expected behavior**: What should happen
- **Actual behavior**: What actually happens
- **Sample files**: VCDIFF delta files if applicable (attach or link)

Example:
```dart
import 'package:vcdiff/vcdiff.dart';

void main() {
  final source = Uint8List.fromList([1, 2, 3]);
  final delta = Uint8List.fromList([...]); // Your delta
  
  // Expected: Should decode successfully
  // Actual: Throws InvalidFormatException
  final result = decode(source, delta);
}
```

### Feature Requests

When requesting new features:

1. **Check existing issues** to avoid duplicates
2. **Describe the use case**: Why is this feature needed?
3. **Reference RFC 3284** if the feature relates to the spec
4. **Consider backwards compatibility**: Will this break existing code?
5. **Propose an API**: What should the interface look like?

Example:
```
Title: Add support for VCD_CODETABLE (custom code tables)

Use case: Need to decode VCDIFF files with custom instruction tables
from a specific encoder.

RFC reference: RFC 3284 Section 7 (Application-Defined Code Tables)

Proposed API:
```dart
final codeTable = CodeTable.fromBytes(customTableData);
final decoder = Decoder(source, codeTable: codeTable);
```

Impact: This is a new optional feature, no breaking changes.
```

### Development Setup

#### Running Tests Continuously
```bash
dart test --watch
```

#### Running Specific Tests
```bash
dart test --name "varint"
dart test test/fuzz_test.dart
```

#### Generating Coverage
```bash
dart test --coverage=coverage
dart pub global activate coverage
dart pub global run coverage:format_coverage \
  --lcov \
  --in=coverage \
  --out=coverage.lcov \
  --packages=.dart_tool/package_config.json \
  --report-on=lib
```
