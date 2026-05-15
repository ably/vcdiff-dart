# Contributing to vcdiff-dart

Thank you for your interest in contributing! This guide covers everything you need to get started.

## Getting Started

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
5. **Make your changes**, then run checks before pushing:
   ```bash
   dart analyze && dart format . && dart test
   ```
6. **Submit a pull request** against `main`

## Development

### Running Tests

```bash
# All tests
dart test

# Integration tests only
dart test test/vcdiff_test.dart

# Fuzz tests only
dart test test/fuzz_test.dart

# Watch mode
dart test --watch

# Filter by name
dart test --name "varint"
```

### Generating Coverage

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

## Standards

### Code Style

- Follow [Effective Dart](https://dart.dev/guides/language/effective-dart) guidelines
- Run `dart format .` before committing
- Run `dart analyze --fatal-infos` — no warnings or infos permitted

### Testing

- Write tests for all new features and bug fixes
- All existing tests must pass before submitting
- Add fuzz tests for complex parsing logic
- Aim for >90% code coverage

### Documentation

- Update `README.md` for any API changes
- Add dartdoc comments to all public APIs
- Update `CHANGELOG.md` following [Keep a Changelog](https://keepachangelog.com/)
- Include code examples for new features

### Commit Messages

Format: `type: description`

| Type | When to use |
|------|-------------|
| `feat` | New feature |
| `fix` | Bug fix |
| `docs` | Documentation only |
| `test` | Tests only |
| `refactor` | No behavior change |
| `perf` | Performance improvement |
| `chore` | Tooling, dependencies |

Example: `feat: add support for custom code tables`

## Pre-submission Checklist

- [ ] `dart analyze --fatal-infos` passes with no issues
- [ ] `dart format .` has been run
- [ ] `dart test` passes all tests
- [ ] New code has test coverage
- [ ] `CHANGELOG.md` updated under `[Unreleased]`
- [ ] Public APIs have dartdoc comments
- [ ] `README.md` updated if API changed

## Reporting Issues

Please include:

- **Dart version**: `dart --version`
- **OS**: e.g. macOS 14, Ubuntu 22.04
- **Minimal reproduction**: smallest code that reproduces the issue
- **Expected vs actual behavior**
- **Sample files**: attach or link VCDIFF delta files if applicable

```dart
import 'package:vcdiff/vcdiff.dart';

void main() {
  final source = Uint8List.fromList([1, 2, 3]);
  final delta = Uint8List.fromList([...]); // your delta

  // Expected: decodes successfully
  // Actual: throws InvalidFormatException
  final result = decode(source, delta);
}
```

## Feature Requests

When requesting new features:

1. **Check existing issues** to avoid duplicates
2. **Describe the use case**: why is this feature needed?
3. **Reference RFC 3284** if the feature relates to the spec
4. **Consider backwards compatibility**
5. **Propose an API**: what should the interface look like?

## Limitations in Scope

This is a decoder-only library. The following are out of scope by design:

- Encoding / creating VCDIFF deltas
- Application header support
- Secondary compression (gzip, bzip2, etc.)
- Custom instruction code tables (VCD_CODETABLE)