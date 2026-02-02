import 'dart:typed_data';

import 'constants.dart';
import 'exceptions.dart';

/// Variable-length integer decoder as defined in RFC 3284 Section 2
class VarintReader {
  /// Reads a variable-length integer from the buffer starting at offset
  /// Returns a record with the decoded value and the number of bytes consumed
  static ({int value, int bytesRead}) readVarint(Uint8List buffer, int offset) {
    if (offset >= buffer.length) {
      throw CorruptedDataException(
        'Unexpected EOF while reading varint at offset $offset',
      );
    }

    int result = 0;
    int bytesRead = 0;
    final startOffset = offset;

    // Maximum 5 bytes for 32-bit integer
    for (int i = 0; i < varintMaxBytes; i++) {
      if (offset + bytesRead >= buffer.length) {
        throw CorruptedDataException(
          'Unexpected EOF while reading varint at offset $startOffset: '
          'expected continuation or termination byte',
        );
      }

      final b = buffer[offset + bytesRead];
      bytesRead++;

      // Shift previous result left by 7 bits and add the new 7-bit value
      result = (result << varintShiftIncrement) | (b & varintValueMask);

      // Check if continuation bit is clear (end of varint)
      if ((b & varintContinuationBit) == 0) {
        return (value: result, bytesRead: bytesRead);
      }
    }

    // If we've read 5 bytes without finding the end, the data is invalid
    throw CorruptedDataException(
      'Invalid varint at offset $startOffset: exceeds maximum $varintMaxBytes-byte '
      'encoding (continuation bit never cleared)',
    );
  }
}
