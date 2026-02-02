import 'dart:typed_data';

import 'constants.dart';

/// Adler32 checksum implementation
class Adler32 {
  /// Computes the Adler32 checksum for the given data with an initial value
  ///
  /// The initial value is typically 1 for a new checksum computation.
  /// This follows the Adler32 algorithm as used in the VCD_ADLER32 extension.
  static int compute(int initial, Uint8List data) {
    if (data.isEmpty) {
      return initial;
    }

    int s1 = initial & 0xFFFF;
    int s2 = (initial >> 16) & 0xFFFF;

    int index = 0;
    int length = data.length;

    while (length > 0) {
      int k = length;
      if (k > adler32NMax) {
        k = adler32NMax;
      }
      length -= k;

      for (int i = 0; i < k; i++) {
        s1 += data[index];
        s2 += s1;
        index++;
      }

      s1 %= adler32Base;
      s2 %= adler32Base;
    }

    return (s2 << 16) | s1;
  }
}
