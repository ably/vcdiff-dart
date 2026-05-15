import 'dart:typed_data';

import 'constants.dart';
import 'exceptions.dart';
import 'varint.dart';

/// Address cache for COPY instruction decoding - RFC 3284 Section 5.3
class AddressCache {
  final int nearSize;
  final int sameSize;
  final List<int> _near;
  final List<int> _same;
  int _nextNearSlot = 0;

  late Uint8List _addressStream;
  int _addressOffset = 0;

  AddressCache({required this.nearSize, required this.sameSize})
      : _near = List.filled(nearSize, 0),
        _same = List.filled(sameSize * 256, 0);

  /// Resets the address cache for a new window with the given address data
  void reset(Uint8List addresses) {
    _nextNearSlot = 0;

    // Clear near cache
    for (int i = 0; i < _near.length; i++) {
      _near[i] = 0;
    }

    // Clear same cache
    for (int i = 0; i < _same.length; i++) {
      _same[i] = 0;
    }

    _addressStream = addresses;
    _addressOffset = 0;
  }

  /// Decodes an address using the specified mode
  int decodeAddress(int here, int mode) {
    // Validate addressing mode
    if (mode > addressModeMax) {
      throw InvalidFormatException(
        'Invalid address cache mode $mode: valid modes are 0-$addressModeMax',
      );
    }

    int addr;

    if (mode == addressModeSelf) {
      // Mode 0: SELF - direct address from stream
      final result = VarintReader.readVarint(_addressStream, _addressOffset);
      _addressOffset += result.bytesRead;
      addr = result.value;
    } else if (mode == addressModeHere) {
      // Mode 1: HERE - offset from current position
      final result = VarintReader.readVarint(_addressStream, _addressOffset);
      _addressOffset += result.bytesRead;
      final offset = result.value;

      if (offset > here) {
        throw InvalidFormatException(
          'HERE mode offset $offset exceeds current position $here',
        );
      }
      addr = here - offset;
    } else if (mode < 2 + nearSize) {
      // Modes 2-5: Near cache with offset
      final cacheIndex = mode - 2;

      if (_near[cacheIndex] == 0) {
        throw InvalidFormatException(
          'Near cache slot $cacheIndex is uninitialized',
        );
      }

      final result = VarintReader.readVarint(_addressStream, _addressOffset);
      _addressOffset += result.bytesRead;
      final offset = result.value;

      addr = _near[cacheIndex] + offset;
    } else {
      // Modes 6-8: Same cache
      final m = mode - (2 + nearSize);

      if (m >= sameSize) {
        throw InvalidFormatException(
          'Same cache mode $mode exceeds available slots (max ${2 + nearSize + sameSize - 1})',
        );
      }

      if (_addressOffset >= _addressStream.length) {
        throw CorruptedDataException(
          'Unexpected EOF while reading same cache byte at offset $_addressOffset',
        );
      }

      final b = _addressStream[_addressOffset];
      _addressOffset++;

      addr = _same[m * 256 + b];
    }

    update(addr);
    return addr;
  }

  /// Updates the address cache with a new address
  void update(int address) {
    if (nearSize > 0) {
      _near[_nextNearSlot] = address;
      _nextNearSlot = (_nextNearSlot + 1) % nearSize;
    }

    if (sameSize > 0) {
      _same[address % (sameSize * 256)] = address;
    }
  }
}
