import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:vcdiff_decoder/vcdiff_decoder.dart';

void main() {
  group('Fuzz Tests', () {
    final random = Random(42); // Seeded for reproducibility

    group('Random Byte Fuzzing', () {
      test('Completely random bytes should not crash decoder', () {
        for (int i = 0; i < 1000; i++) {
          final deltaSize = random.nextInt(1000);
          final sourceSize = random.nextInt(500);

          final delta = Uint8List.fromList(
            List.generate(deltaSize, (_) => random.nextInt(256)),
          );
          final source = Uint8List.fromList(
            List.generate(sourceSize, (_) => random.nextInt(256)),
          );

          // Should either succeed or throw VcdiffException, never crash
          try {
            decode(source, delta);
            // Success is fine
          } on VcdiffException {
            // Proper exception is expected and fine
          } catch (e) {
            fail('Unexpected exception type: ${e.runtimeType}: $e');
          }
        }
      });

      test('Random bytes with valid magic should not crash', () {
        for (int i = 0; i < 500; i++) {
          final size = 5 + random.nextInt(500);
          final delta = Uint8List(size);

          // Set valid magic bytes and version
          delta[0] = 0xD6;
          delta[1] = 0xC3;
          delta[2] = 0xC4;
          delta[3] = 0x00;
          delta[4] = 0x00; // No flags

          // Random rest
          for (int j = 5; j < size; j++) {
            delta[j] = random.nextInt(256);
          }

          final source = Uint8List(random.nextInt(100));

          try {
            decode(source, delta);
          } on VcdiffException {
            // Expected
          } catch (e) {
            fail('Unexpected exception type: ${e.runtimeType}: $e');
          }
        }
      });

      test('Empty and minimal inputs should not crash', () {
        final testCases = [
          (Uint8List(0), Uint8List(0)),
          (Uint8List(0), Uint8List(1)),
          (Uint8List(1), Uint8List(0)),
          (Uint8List(100), Uint8List(3)),
          (Uint8List(3), Uint8List(100)),
        ];

        for (final (source, delta) in testCases) {
          try {
            decode(source, delta);
          } on VcdiffException {
            // Expected
          } catch (e) {
            fail(
              'Unexpected exception for empty/minimal: ${e.runtimeType}: $e',
            );
          }
        }
      });
    });

    group('Mutation-Based Fuzzing', () {
      late List<File> validDeltaFiles;

      setUpAll(() {
        // Collect all valid delta files from test suite
        validDeltaFiles = [];
        final testDirs = [
          '../../vcdiff-tests/targeted-positive',
          '../../vcdiff-tests/general-positive',
        ];

        for (final dir in testDirs) {
          final directory = Directory(dir);
          if (directory.existsSync()) {
            for (final entity in directory.listSync(recursive: true)) {
              if (entity is File && entity.path.endsWith('delta.vcdiff')) {
                validDeltaFiles.add(entity);
              }
            }
          }
        }
      });

      test('Single byte mutations should not crash', () {
        if (validDeltaFiles.isEmpty) {
          return;
        }

        for (final deltaFile in validDeltaFiles.take(10)) {
          final validDelta = deltaFile.readAsBytesSync();
          final source = Uint8List(0); // Most tests use empty source

          // Try mutating each byte position
          for (int pos = 0; pos < validDelta.length && pos < 50; pos++) {
            final mutated = Uint8List.fromList(validDelta);
            mutated[pos] = (mutated[pos] + 1) % 256; // Flip byte value

            try {
              decode(source, mutated);
            } on VcdiffException {
              // Expected
            } catch (e) {
              fail('Single mutation at $pos in ${deltaFile.path} crashed: $e');
            }
          }
        }
      });

      test('Multiple byte mutations should not crash', () {
        if (validDeltaFiles.isEmpty) {
          return;
        }

        for (final deltaFile in validDeltaFiles.take(5)) {
          final validDelta = deltaFile.readAsBytesSync();
          final source = Uint8List(0);

          for (int iteration = 0; iteration < 50; iteration++) {
            final mutated = Uint8List.fromList(validDelta);

            // Mutate 1-5 random bytes
            final mutations = 1 + random.nextInt(5);
            for (int i = 0; i < mutations; i++) {
              final pos = random.nextInt(mutated.length);
              mutated[pos] = random.nextInt(256);
            }

            try {
              decode(source, mutated);
            } on VcdiffException {
              // Expected
            } catch (e) {
              fail('Multiple mutations in ${deltaFile.path} crashed: $e');
            }
          }
        }
      });

      test('Byte deletions should not crash', () {
        if (validDeltaFiles.isEmpty) {
          return;
        }

        for (final deltaFile in validDeltaFiles.take(5)) {
          final validDelta = deltaFile.readAsBytesSync();
          final source = Uint8List(0);

          // Try deleting bytes at various positions
          for (
            int deleteCount = 1;
            deleteCount <= 10 && deleteCount < validDelta.length;
            deleteCount++
          ) {
            for (
              int startPos = 0;
              startPos < validDelta.length - deleteCount && startPos < 20;
              startPos++
            ) {
              final truncated = Uint8List.fromList([
                ...validDelta.sublist(0, startPos),
                ...validDelta.sublist(startPos + deleteCount),
              ]);

              try {
                decode(source, truncated);
              } on VcdiffException {
                // Expected
              } catch (e) {
                fail('Deletion at $startPos in ${deltaFile.path} crashed: $e');
              }
            }
          }
        }
      });

      test('Byte insertions should not crash', () {
        if (validDeltaFiles.isEmpty) {
          return;
        }

        for (final deltaFile in validDeltaFiles.take(5)) {
          final validDelta = deltaFile.readAsBytesSync();
          final source = Uint8List(0);

          // Try inserting random bytes at various positions
          for (int pos = 0; pos < validDelta.length && pos < 20; pos += 5) {
            final insertCount = 1 + random.nextInt(5);
            final inserted = Uint8List(validDelta.length + insertCount);

            // Copy before insertion point
            inserted.setRange(0, pos, validDelta);

            // Insert random bytes
            for (int i = 0; i < insertCount; i++) {
              inserted[pos + i] = random.nextInt(256);
            }

            // Copy after insertion point
            inserted.setRange(
              pos + insertCount,
              inserted.length,
              validDelta.sublist(pos),
            );

            try {
              decode(source, inserted);
            } on VcdiffException {
              // Expected
            } catch (e) {
              fail('Insertion at $pos in ${deltaFile.path} crashed: $e');
            }
          }
        }
      });
    });

    group('Structure-Aware Fuzzing', () {
      test('Invalid magic bytes should throw InvalidMagicException', () {
        final invalidMagics = [
          [0x00, 0x00, 0x00, 0x00, 0x00],
          [0xFF, 0xFF, 0xFF, 0x00, 0x00],
          [0xD6, 0x00, 0x00, 0x00, 0x00], // Wrong second byte
          [0xD6, 0xC3, 0x00, 0x00, 0x00], // Wrong third byte
        ];

        for (final magic in invalidMagics) {
          final delta = Uint8List.fromList(magic);
          final source = Uint8List(0);

          expect(
            () => decode(source, delta),
            throwsA(isA<InvalidMagicException>()),
            reason:
                'Magic ${magic.map((b) => b.toRadixString(16)).join()} should throw InvalidMagicException',
          );
        }
      });

      test('Invalid version should throw InvalidVersionException', () {
        final delta = Uint8List.fromList([
          0xD6, 0xC3, 0xC4, // Valid magic
          0x01, // Invalid version (only 0x00 is valid)
          0x00, // Indicator
        ]);
        final source = Uint8List(0);

        expect(
          () => decode(source, delta),
          throwsA(isA<InvalidVersionException>()),
        );
      });

      test('Malformed varints should be handled gracefully', () {
        // Create delta with unterminated varint
        final delta = Uint8List.fromList([
          0xD6, 0xC3, 0xC4, 0x00, 0x00, // Valid header
          0x00, // Window indicator
          0x80,
          0x80,
          0x80,
          0x80,
          0x80, // Unterminated varint (all continuation bits set)
        ]);
        final source = Uint8List(0);

        expect(() => decode(source, delta), throwsA(isA<VcdiffException>()));
      });

      test('Out-of-bounds section references should not crash', () {
        for (int i = 0; i < 100; i++) {
          // Valid header
          final parts = <int>[0xD6, 0xC3, 0xC4, 0x00, 0x00];

          // Window indicator
          parts.add(0x00);

          // Generate random varints for delta encoding length and sections
          final deltaEncLength = random.nextInt(10000);
          parts.addAll(_encodeVarint(deltaEncLength));

          // Now create delta encoding section with random section lengths
          final deltaEncoding = <int>[];

          // Target window length
          deltaEncoding.addAll(_encodeVarint(random.nextInt(10000)));

          // Delta indicator
          deltaEncoding.add(0x00);

          // Section lengths (often inconsistent with actual data)
          deltaEncoding.addAll(_encodeVarint(random.nextInt(1000))); // data
          deltaEncoding.addAll(
            _encodeVarint(random.nextInt(1000)),
          ); // instructions
          deltaEncoding.addAll(
            _encodeVarint(random.nextInt(1000)),
          ); // addresses

          // Add some random data (might be less than declared lengths)
          final randomDataSize = random.nextInt(50);
          for (int j = 0; j < randomDataSize; j++) {
            deltaEncoding.add(random.nextInt(256));
          }

          // Pad or truncate to match declared delta encoding length
          if (deltaEncoding.length < deltaEncLength) {
            deltaEncoding.addAll(
              List.filled(deltaEncLength - deltaEncoding.length, 0),
            );
          } else if (deltaEncoding.length > deltaEncLength) {
            deltaEncoding.removeRange(deltaEncLength, deltaEncoding.length);
          }

          parts.addAll(deltaEncoding);

          final delta = Uint8List.fromList(parts);
          final source = Uint8List(0);

          try {
            decode(source, delta);
          } on VcdiffException {
            // Expected
          } catch (e) {
            fail('Out-of-bounds section test crashed: $e');
          }
        }
      });
    });

    group('Boundary Condition Fuzzing', () {
      test('Maximum varint values should not crash', () {
        final maxValues = [
          127, // 1-byte max
          16383, // 2-byte max
          2097151, // 3-byte max
          268435455, // 4-byte max
        ];

        for (final maxVal in maxValues) {
          // Create delta with this value in various positions
          final parts = <int>[0xD6, 0xC3, 0xC4, 0x00, 0x00];
          parts.add(0x00); // Window indicator
          parts.addAll(_encodeVarint(maxVal)); // Delta encoding length

          // Add dummy delta encoding
          final deltaEnc = <int>[];
          deltaEnc.addAll(_encodeVarint(100)); // target length
          deltaEnc.add(0x00); // delta indicator
          deltaEnc.addAll(_encodeVarint(0)); // data length
          deltaEnc.addAll(_encodeVarint(0)); // instruction length
          deltaEnc.addAll(_encodeVarint(0)); // address length

          // Pad to match declared length if needed
          if (deltaEnc.length < maxVal) {
            deltaEnc.addAll(List.filled(maxVal - deltaEnc.length, 0));
          }

          parts.addAll(deltaEnc.take(maxVal));

          final delta = Uint8List.fromList(parts);
          final source = Uint8List(0);

          try {
            decode(source, delta);
          } on VcdiffException {
            // Expected
          } catch (e) {
            fail('Max varint value $maxVal crashed: $e');
          }
        }
      });

      test('Large source offsets should be handled', () {
        final largeOffsets = [1000, 10000, 100000, 1000000];

        for (final offset in largeOffsets) {
          final parts = <int>[0xD6, 0xC3, 0xC4, 0x00, 0x00];
          parts.add(0x01); // VCD_SOURCE flag
          parts.addAll(_encodeVarint(100)); // source segment size
          parts.addAll(_encodeVarint(offset)); // Large offset
          parts.addAll(_encodeVarint(10)); // delta encoding length

          // Minimal delta encoding
          final deltaEnc = <int>[];
          deltaEnc.addAll(_encodeVarint(0)); // target length
          deltaEnc.add(0x00);
          deltaEnc.addAll(_encodeVarint(0));
          deltaEnc.addAll(_encodeVarint(0));
          deltaEnc.addAll(_encodeVarint(0));

          parts.addAll(deltaEnc);

          final delta = Uint8List.fromList(parts);
          final source = Uint8List(10); // Small source

          try {
            decode(source, delta);
          } on VcdiffException {
            // Expected - offset exceeds source
          } catch (e) {
            fail('Large offset $offset crashed: $e');
          }
        }
      });

      test('Maximum address cache modes should be handled', () {
        // Modes 0-8 are valid, 9+ should be rejected
        for (int mode = 0; mode <= 10; mode++) {
          final parts = <int>[0xD6, 0xC3, 0xC4, 0x00, 0x00];
          parts.add(0x00); // No source
          parts.addAll(_encodeVarint(20)); // delta encoding length

          final deltaEnc = <int>[];
          deltaEnc.addAll(_encodeVarint(10)); // target length
          deltaEnc.add(0x00); // delta indicator
          deltaEnc.addAll(_encodeVarint(0)); // data length
          deltaEnc.addAll(_encodeVarint(5)); // instruction length
          deltaEnc.addAll(_encodeVarint(5)); // address length

          // Data section (empty)

          // Instruction section - COPY with mode
          deltaEnc.add(19 + mode * 16); // COPY instruction with mode

          // Address section
          deltaEnc.addAll([0, 0, 0, 0, 0]);

          parts.addAll(deltaEnc);

          final delta = Uint8List.fromList(parts);
          final source = Uint8List(10);

          try {
            decode(source, delta);
          } on VcdiffException {
            // Expected for invalid modes
          } catch (e) {
            fail('Address mode $mode test crashed: $e');
          }
        }
      });

      test('Deeply nested or large window counts', () {
        // Create delta with many windows
        final parts = <int>[0xD6, 0xC3, 0xC4, 0x00, 0x00];

        // Add 100 minimal windows
        for (int i = 0; i < 100; i++) {
          parts.add(0x00); // Window indicator
          parts.addAll(_encodeVarint(10)); // delta encoding length

          final deltaEnc = <int>[];
          deltaEnc.addAll(_encodeVarint(0)); // target length
          deltaEnc.add(0x00);
          deltaEnc.addAll(_encodeVarint(0));
          deltaEnc.addAll(_encodeVarint(0));
          deltaEnc.addAll(_encodeVarint(0));

          parts.addAll(deltaEnc);
        }

        final delta = Uint8List.fromList(parts);
        final source = Uint8List(0);

        try {
          decode(source, delta);
        } on VcdiffException {
          // Expected
        } catch (e) {
          fail('Many windows test crashed: $e');
        }
      });
    });
  });
}

/// Encodes an integer as a varint
List<int> _encodeVarint(int value) {
  if (value == 0) {
    return [0];
  }

  final bytes = <int>[];
  while (value > 0) {
    bytes.insert(0, value & 0x7F);
    value >>= 7;
  }

  // Set continuation bit on all but last byte
  for (int i = 0; i < bytes.length - 1; i++) {
    bytes[i] |= 0x80;
  }

  return bytes;
}
