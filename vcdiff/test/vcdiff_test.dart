import 'dart:io';

import 'package:test/test.dart';
import 'package:vcdiff/vcdiff.dart';

void main() {
  group('VCDIFF Decoder Tests', () {
    final testSuitePath = '../../vcdiff-tests';

    group('Targeted Positive Tests', () {
      final positiveTests = [
        'basic-operations/content-to-empty',
        'basic-operations/duplicated-content',
        'basic-operations/empty-to-content',
        'basic-operations/unchanged-file',
        'codetable_entries_1_18',
        'codetable_entries_19_162',
        'codetable_entries_163_234',
        'codetable_entries_235_246',
        'codetable_entries_247_255',
        'codetable_entry_0',
        'empty-files',
        'varint_add_0',
        'varint_add_127',
        'varint_add_128',
        'varint_add_16383',
        'varint_add_16384',
        'varint_add_2097151',
        'varint_add_2097152',
        'varint_copy_0',
        'varint_copy_127',
        'varint_copy_128',
        'varint_copy_16383',
        'varint_copy_16384',
        'varint_copy_2097151',
        'varint_copy_2097152',
        'varint_run_0',
        'varint_run_127',
        'varint_run_128',
        'varint_run_16383',
        'varint_run_16384',
        'varint_run_2097151',
        'varint_run_2097152',
      ];

      for (final testName in positiveTests) {
        test(testName, () {
          final testPath = '$testSuitePath/targeted-positive/$testName';

          final sourceFile = File('$testPath/source');
          final targetFile = File('$testPath/target');
          final deltaFile = File('$testPath/delta.vcdiff');

          if (!sourceFile.existsSync() ||
              !targetFile.existsSync() ||
              !deltaFile.existsSync()) {
            fail('Test files not found for $testName');
          }

          final source = sourceFile.readAsBytesSync();
          final expectedTarget = targetFile.readAsBytesSync();
          final delta = deltaFile.readAsBytesSync();

          final result = decode(source, delta);

          expect(
            result,
            equals(expectedTarget),
            reason:
                'Decoded result does not match expected target for $testName',
          );
        });
      }
    });

    group('General Positive Tests', () {
      final generalTests = [
        '64_bytes_random_append',
        '64_bytes_random_delete',
        '64_bytes_random_insert',
        '64_bytes_random_modify',
        '1024_bytes_random_append',
        '1024_bytes_random_delete',
        '1024_bytes_random_insert',
        '1024_bytes_random_modify',
        '64k_bytes_random_append',
        '64k_bytes_random_delete',
        '64k_bytes_random_insert',
        '64k_bytes_random_modify',
        '1k_json_random_append',
        '1k_json_random_delete',
        '1k_json_random_insert',
        '1k_json_random_modify',
        '64k_json_random_append',
        '64k_json_random_delete',
        '64k_json_random_insert',
        '64k_json_random_modify',
      ];

      for (final testName in generalTests) {
        test(testName, () {
          final testPath = '$testSuitePath/general-positive/$testName';

          final sourceFile = File('$testPath/source');
          final targetFile = File('$testPath/target');
          final deltaFile = File('$testPath/delta.vcdiff');

          if (!sourceFile.existsSync() ||
              !targetFile.existsSync() ||
              !deltaFile.existsSync()) {
            fail('Test files not found for $testName');
          }

          final source = sourceFile.readAsBytesSync();
          final expectedTarget = targetFile.readAsBytesSync();
          final delta = deltaFile.readAsBytesSync();

          final result = decode(source, delta);

          expect(
            result,
            equals(expectedTarget),
            reason:
                'Decoded result does not match expected target for $testName',
          );
        });
      }
    });

    group('Targeted Negative Tests', () {
      final negativeTests = [
        'add_data_overrun',
        'add_size_truncated',
        'copy_address_oob',
        'copy_no_source',
        'data_section_too_short',
        'invalid-header',
        'invalid_cache_mode',
        'invalid_magic_0',
        'invalid_magic_1',
        'invalid_magic_2',
        'invalid_magic_3',
        'invalid_version',
        'invalid_window_indicator',
        'missing_data_section',
        'missing_header_indicator',
        'missing_version',
        'missing_window_indicator',
        'run_missing_data',
        'second_window_truncated',
        'section_length_inconsistency',
        'truncated_addresses_length',
        'truncated_data_length',
        'truncated_delta_length',
        'truncated_instructions_length',
        'truncated_magic_0_bytes',
        'truncated_magic_1_bytes',
        'truncated_magic_2_bytes',
        'truncated_magic_3_bytes',
        'truncated_source_length',
        'truncated_source_position',
        'truncated_target_length',
        'uninitialized_near_cache',
        'unterminated_varint',
      ];

      for (final testName in negativeTests) {
        test(testName, () {
          final testPath = '$testSuitePath/targeted-negative/$testName';

          final sourceFile = File('$testPath/source');
          final deltaFile = File('$testPath/delta.vcdiff');

          if (!sourceFile.existsSync() || !deltaFile.existsSync()) {
            fail('Test files not found for $testName');
          }

          final source = sourceFile.readAsBytesSync();
          final delta = deltaFile.readAsBytesSync();

          expect(
            () => decode(source, delta),
            throwsA(isA<VcdiffException>()),
            reason: 'Expected VcdiffException for invalid input: $testName',
          );
        });
      }
    });
  });
}
