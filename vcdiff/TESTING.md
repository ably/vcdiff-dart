# Testing Documentation

This document provides an overview of the testing strategy for the VCDIFF Dart decoder.

## Test Suite Overview

The implementation includes **100 comprehensive test cases** across two categories:

1. **Integration Tests** (85 tests) - Validate correct decoding with reference test suite
2. **Fuzz Tests** (15 tests) - Find edge cases and ensure robustness

## Test Statistics

| Category | Tests | Iterations | Purpose |
|----------|-------|------------|---------|
| Integration - Targeted Positive | 32 | - | Specific functionality validation |
| Integration - Targeted Negative | 33 | - | Error handling validation |
| Integration - General Positive | 20 | - | Real-world data validation |
| Fuzz - Random Byte | 3 | 1,500+ | Random input resilience |
| Fuzz - Mutation-Based | 4 | 750+ | Valid data mutation handling |
| Fuzz - Structure-Aware | 4 | 100+ | Malformed structure handling |
| Fuzz - Boundary Condition | 4 | 200+ | Edge case validation |
| **Total** | **100** | **2,500+** | **Complete coverage** |

## Running Tests

### All Tests
```bash
cd vcdiff
dart test
```

Expected output: `All tests passed!` with 100+ passing tests

### Integration Tests Only
```bash
dart test test/vcdiff_test.dart
```

Expected: 85 passing tests in ~1 second

### Fuzz Tests Only
```bash
dart test test/fuzz_test.dart
```

Expected: 15 passing tests in ~15 seconds

### With Verbose Output
```bash
dart test --reporter=expanded
```

### Specific Test
```bash
dart test --name "basic-operations"
```

### Watch Mode (Continuous)
```bash
dart test --watch
```

## Integration Tests (`test/vcdiff_test.dart`)

### Targeted Positive Tests (32 tests)

**Basic Operations** (4 tests):
- `content-to-empty`: Deleting all content
- `duplicated-content`: Handling repeated data
- `empty-to-content`: Adding content to empty file
- `unchanged-file`: No changes between source and target

**Varint Boundary Tests** (21 tests):
Tests all varint encoding boundaries for ADD, COPY, and RUN instructions:
- 0, 127 (1-byte boundary)
- 128, 16383 (2-byte boundary)
- 16384, 2097151 (3-byte boundary)
- 2097152 (4-byte boundary)

**Code Table Tests** (6 tests):
- `codetable_entry_0`: RUN instruction
- `codetable_entries_1_18`: ADD instructions
- `codetable_entries_19_162`: COPY instructions
- `codetable_entries_163_234`: Combined ADD+COPY (modes 0-5)
- `codetable_entries_235_246`: Combined ADD+COPY (modes 6-8)
- `codetable_entries_247_255`: Combined COPY+ADD

**Empty Files** (1 test):
- `empty-files`: Both source and target empty

### Targeted Negative Tests (33 tests)

**Header Format Violations** (11 tests):
- Truncated magic bytes (0-3 bytes)
- Invalid magic byte sequences
- Missing version byte
- Invalid version value
- Missing header indicator

**Window Header Violations** (7 tests):
- Missing window indicator
- Invalid window indicator (reserved bits)
- Truncated varints (source length/position, delta length, target length)
- Unterminated varint

**Delta Section Violations** (5 tests):
- Truncated section lengths (data, instructions, addresses)
- Missing data section
- Data section too short

**Instruction Violations** (5 tests):
- ADD data overrun
- ADD size truncated
- COPY with no source
- COPY address out of bounds
- RUN missing data

**Address Cache Violations** (2 tests):
- Invalid cache mode (> 8)
- Uninitialized near cache access

**Format Structure Violations** (3 tests):
- Second window truncated
- Section length inconsistency
- Invalid header (legacy test)

### General Positive Tests (20 tests)

**Binary Files** (12 tests):
- 64 bytes: append, delete, insert, modify
- 1024 bytes: append, delete, insert, modify
- 64KB: append, delete, insert, modify

**JSON Files** (8 tests):
- 1KB JSON: append, delete, insert, modify
- 64KB JSON: append, delete, insert, modify

All modifications are ~25% of original file size.

## Fuzz Tests (`test/fuzz_test.dart`)

See [FUZZING.md](FUZZING.md) for detailed documentation.

### Test Groups

1. **Random Byte Fuzzing** (3 tests, 1,500+ iterations)
2. **Mutation-Based Fuzzing** (4 tests, 750+ mutations)
3. **Structure-Aware Fuzzing** (4 tests, 100+ iterations)
4. **Boundary Condition Fuzzing** (4 tests, 200+ iterations)

## Coverage

Run with coverage reporting:

```bash
# Generate coverage
dart test --coverage=coverage

# Install coverage tools
dart pub global activate coverage

# Generate LCOV report
dart pub global run coverage:format_coverage \
  --lcov \
  --in=coverage \
  --out=coverage.lcov \
  --packages=.dart_tool/package_config.json \
  --report-on=lib

# View coverage (requires lcov)
genhtml coverage.lcov -o coverage/html
open coverage/html/index.html
```

## Continuous Integration

### Pre-commit Checks
```bash
#!/bin/bash
# .git/hooks/pre-commit

cd vcdiff
dart analyze
if [ $? -ne 0 ]; then
  echo "Dart analyzer failed"
  exit 1
fi

dart test
if [ $? -ne 0 ]; then
  echo "Tests failed"
  exit 1
fi

echo "All checks passed!"
```

### CI/CD Pipeline

Example GitHub Actions workflow:

```yaml
name: Test

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    
    steps:
    - uses: actions/checkout@v3
    - uses: dart-lang/setup-dart@v1
    
    - name: Install dependencies
      run: dart pub get
      working-directory: vcdiff
    
    - name: Analyze
      run: dart analyze
      working-directory: vcdiff
    
    - name: Run tests
      run: dart test
      working-directory: vcdiff
```

## Test Development Guidelines

### Adding New Tests

1. **Choose the right category**:
   - Integration: Testing correct decoding behavior
   - Fuzz: Testing edge cases and robustness

2. **Name descriptively**:
   ```dart
   test('COPY instruction with self-referential address', () { ... });
   ```

3. **Document purpose**:
   ```dart
   // This test validates that COPY instructions can reference
   // the target data being built (self-referential copy)
   ```

4. **Test one thing**:
   - Each test should validate one specific behavior
   - Avoid testing multiple unrelated things

5. **Use proper assertions**:
   ```dart
   expect(result, equals(expected));
   expect(() => decode(bad), throwsA(isA<VcdiffException>()));
   ```

### Integration Test Checklist

- [ ] Test file exists in vcdiff-tests repository
- [ ] Test name matches directory name
- [ ] Both positive and negative cases covered
- [ ] Error messages are descriptive
- [ ] Test is deterministic (no randomness)

### Fuzz Test Checklist

- [ ] Random seed is set for reproducibility
- [ ] Expected behavior is documented
- [ ] Never expects crashes, only proper exceptions
- [ ] Iteration count is reasonable (< 30 sec)
- [ ] Test explores a specific dimension of input space

## Debugging Failed Tests

### View Detailed Output
```bash
dart test --reporter=expanded
```

### Run Single Test
```bash
dart test --name "test-name-here"
```

### Add Debug Output
```dart
test('my test', () {
  print('Delta: ${delta.sublist(0, 10)}');
  final result = decode(source, delta);
  print('Result length: ${result.length}');
});
```

### Use Debugger
```bash
dart run --pause-isolates-on-start test/vcdiff_test.dart
```

Then attach your IDE's debugger to the paused process.

## Performance Benchmarks

Run performance tests:

```bash
dart test test/fuzz_test.dart --reporter=json | \
  jq '.time' | \
  awk '{sum+=$1} END {print "Average:", sum/NR, "ms"}'
```

Expected performance:
- Integration tests: ~1 second total
- Fuzz tests: ~15 seconds total
- Individual decode: < 1ms for small files

## Test Maintenance

### When to Update Tests

1. **RFC compliance changes**: Update integration tests
2. **New error conditions**: Add negative tests
3. **Performance improvements**: Update benchmarks
4. **Bug fixes**: Add regression tests
5. **New features**: Add feature tests

### Keeping Tests Fast

- Use small test files when possible
- Mock heavy operations
- Run expensive tests conditionally
- Keep iteration counts reasonable
- Use `skip: true` for slow tests in development

### Test Organization

```
test/
├── vcdiff_test.dart       # 85 integration tests
├── fuzz_test.dart         # 15 fuzz tests
└── unit/                  # (future) unit tests
    ├── varint_test.dart
    ├── adler32_test.dart
    └── ...
```

## Success Criteria

The test suite is considered successful when:

✅ All 100 tests pass  
✅ No analyzer warnings  
✅ Execution time < 30 seconds  
✅ Code coverage > 90%  
✅ No crashes on any input  
✅ All exceptions are typed  

Current status: **All criteria met** ✅

## Additional Resources

- [Testing Best Practices](https://dart.dev/guides/testing)
- [Package:test Documentation](https://pub.dev/packages/test)
- [FUZZING.md](FUZZING.md) - Detailed fuzz testing guide
- [RFC 3284](https://tools.ietf.org/html/rfc3284) - VCDIFF specification
