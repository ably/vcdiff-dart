import 'dart:typed_data';

import 'constants.dart';
import 'exceptions.dart';
import 'types.dart';
import 'varint.dart';

/// Parses a VCDIFF delta and returns a structured representation
ParsedDelta parseDelta(Uint8List delta) {
  if (delta.length < minimumFileSize) {
    throw InvalidFormatException(
      'VCDIFF file too small: expected at least $minimumFileSize bytes, got ${delta.length}',
    );
  }

  int offset = 0;

  // Parse header
  final header = _parseHeader(delta, offset);
  offset += minimumFileSize; // magic (3) + version (1) + indicator (1)

  // Check if header indicator has additional data we don't support
  if (header.indicator & vcdDecompress != 0) {
    throw InvalidFormatException(
      'Secondary compression (VCD_DECOMPRESS) is not supported',
    );
  }

  if (header.indicator & vcdCodetable != 0) {
    throw InvalidFormatException(
      'Custom code tables (VCD_CODETABLE) are not supported',
    );
  }

  if (header.indicator & vcdAppHeader != 0) {
    throw InvalidFormatException(
      'Application headers (VCD_APPHEADER) are not supported',
    );
  }

  // Parse windows
  final windows = <Window>[];

  while (offset < delta.length) {
    final window = _parseWindow(delta, offset);
    windows.add(window);

    // Calculate total window size: indicator + optional source info + delta encoding
    int windowSize = 1; // window indicator byte

    if (window.winIndicator & vcdSource != 0) {
      // Need to recalculate the varint sizes for source segment
      int tempOffset = offset + 1;
      final sourceSizeResult = VarintReader.readVarint(delta, tempOffset);
      windowSize += sourceSizeResult.bytesRead;
      tempOffset += sourceSizeResult.bytesRead;

      final sourcePosResult = VarintReader.readVarint(delta, tempOffset);
      windowSize += sourcePosResult.bytesRead;
      tempOffset += sourcePosResult.bytesRead;
    }

    // Add delta encoding length varint size
    int tempOffset = offset + windowSize;
    final deltaLengthResult = VarintReader.readVarint(delta, tempOffset);
    windowSize += deltaLengthResult.bytesRead;

    // Add the delta encoding data itself
    windowSize += window.deltaEncodingLength;

    offset += windowSize;
  }

  return ParsedDelta(header: header, windows: windows);
}

/// Parses the VCDIFF header section
Header _parseHeader(Uint8List delta, int offset) {
  if (offset + minimumFileSize > delta.length) {
    throw InvalidFormatException(
      'Unexpected EOF while reading VCDIFF magic bytes: need ${minimumFileSize - (delta.length - offset)} bytes',
    );
  }

  // Read and validate magic bytes
  final magic = delta.sublist(offset, offset + 3).toList();

  if (magic[0] != vcdiffMagic1 ||
      magic[1] != vcdiffMagic2 ||
      magic[2] != vcdiffMagic3) {
    throw InvalidMagicException(
      'Invalid VCDIFF magic bytes at offset 0: expected '
      '${vcdiffMagic1.toRadixString(16).padLeft(2, '0')}'
      '${vcdiffMagic2.toRadixString(16).padLeft(2, '0')}'
      '${vcdiffMagic3.toRadixString(16).padLeft(2, '0')} but got '
      '${magic[0].toRadixString(16).padLeft(2, '0')}'
      '${magic[1].toRadixString(16).padLeft(2, '0')}'
      '${magic[2].toRadixString(16).padLeft(2, '0')}',
    );
  }

  // Read version
  final version = delta[offset + 3];

  if (version != vcdiffVersion) {
    throw InvalidVersionException(
      'Invalid version at offset 3: expected $vcdiffVersion, got $version',
    );
  }

  // Read header indicator (always present in VCDIFF format)
  final indicator = delta[offset + 4];

  // Check for reserved bits in header indicator
  final validHeaderBits = vcdDecompress | vcdCodetable | vcdAppHeader;
  if (indicator & ~validHeaderBits != 0) {
    throw InvalidFormatException(
      'Invalid header indicator at offset 4: reserved bits must be zero, got $indicator',
    );
  }

  return Header(magic: magic, version: version, indicator: indicator);
}

/// Parses a single VCDIFF window
Window _parseWindow(Uint8List delta, int offset) {
  if (offset >= delta.length) {
    throw InvalidFormatException(
      'Unexpected EOF: expected window indicator at offset $offset',
    );
  }

  final startOffset = offset;

  // Read window indicator
  final winIndicator = delta[offset];
  offset++;

  // Check for reserved bits in window indicator
  final validBits = vcdSource | vcdTarget | vcdAdler32;
  if (winIndicator & ~validBits != 0) {
    throw InvalidFormatException(
      'Invalid window indicator at offset $startOffset: reserved bits must be zero, got $winIndicator',
    );
  }

  int sourceSegmentSize = 0;
  int sourceSegmentPosition = 0;

  // Read source segment info if VCD_SOURCE is set
  if (winIndicator & vcdSource != 0) {
    final sizeResult = VarintReader.readVarint(delta, offset);
    sourceSegmentSize = sizeResult.value;
    offset += sizeResult.bytesRead;

    final posResult = VarintReader.readVarint(delta, offset);
    sourceSegmentPosition = posResult.value;
    offset += posResult.bytesRead;
  }

  // Read delta encoding length
  final deltaLengthResult = VarintReader.readVarint(delta, offset);
  final deltaEncodingLength = deltaLengthResult.value;
  offset += deltaLengthResult.bytesRead;

  // Read the delta encoding section
  if (offset + deltaEncodingLength > delta.length) {
    throw InvalidFormatException(
      'Unexpected EOF: delta encoding at offset $offset requires $deltaEncodingLength bytes '
      'but only ${delta.length - offset} available',
    );
  }

  final deltaData = delta.sublist(offset, offset + deltaEncodingLength);
  offset += deltaEncodingLength;

  // Parse the delta encoding
  int deltaOffset = 0;

  // 1. Target window length
  final targetLengthResult = VarintReader.readVarint(deltaData, deltaOffset);
  final targetWindowLength = targetLengthResult.value;
  deltaOffset += targetLengthResult.bytesRead;

  // 2. Delta indicator byte
  if (deltaOffset >= deltaData.length) {
    throw InvalidFormatException(
      'Unexpected EOF while reading delta indicator at window offset $startOffset',
    );
  }
  final deltaIndicator = deltaData[deltaOffset];
  deltaOffset++;

  // 3. Data section length
  final dataLengthResult = VarintReader.readVarint(deltaData, deltaOffset);
  final dataSectionLength = dataLengthResult.value;
  deltaOffset += dataLengthResult.bytesRead;

  // 4. Instruction section length
  final instructionLengthResult = VarintReader.readVarint(
    deltaData,
    deltaOffset,
  );
  final instructionSectionLength = instructionLengthResult.value;
  deltaOffset += instructionLengthResult.bytesRead;

  // 5. Address section length
  final addressLengthResult = VarintReader.readVarint(deltaData, deltaOffset);
  final addressSectionLength = addressLengthResult.value;
  deltaOffset += addressLengthResult.bytesRead;

  // 6. Optional Adler32 checksum (VCD_ADLER32 extension)
  bool hasChecksum = false;
  int? checksum;

  if (winIndicator & vcdAdler32 != 0) {
    hasChecksum = true;

    if (deltaOffset + adler32ChecksumSize > deltaData.length) {
      throw InvalidFormatException(
        'Unexpected EOF while reading Adler32 checksum at window offset $startOffset',
      );
    }

    // Read 4-byte checksum (big-endian)
    checksum =
        (deltaData[deltaOffset] << 24) |
        (deltaData[deltaOffset + 1] << 16) |
        (deltaData[deltaOffset + 2] << 8) |
        deltaData[deltaOffset + 3];
    deltaOffset += adler32ChecksumSize;
  }

  // 7. Data section
  if (deltaOffset + dataSectionLength > deltaData.length) {
    throw InvalidFormatException(
      'Unexpected EOF while reading data section at window offset $startOffset: '
      'need $dataSectionLength bytes but only ${deltaData.length - deltaOffset} available',
    );
  }
  final dataSection = deltaData.sublist(
    deltaOffset,
    deltaOffset + dataSectionLength,
  );
  deltaOffset += dataSectionLength;

  // 8. Instruction section
  if (deltaOffset + instructionSectionLength > deltaData.length) {
    throw InvalidFormatException(
      'Unexpected EOF while reading instruction section at window offset $startOffset: '
      'need $instructionSectionLength bytes but only ${deltaData.length - deltaOffset} available',
    );
  }
  final instructionSection = deltaData.sublist(
    deltaOffset,
    deltaOffset + instructionSectionLength,
  );
  deltaOffset += instructionSectionLength;

  // 9. Address section
  if (deltaOffset + addressSectionLength > deltaData.length) {
    throw InvalidFormatException(
      'Unexpected EOF while reading address section at window offset $startOffset: '
      'need $addressSectionLength bytes but only ${deltaData.length - deltaOffset} available',
    );
  }
  final addressSection = deltaData.sublist(
    deltaOffset,
    deltaOffset + addressSectionLength,
  );

  return Window(
    winIndicator: winIndicator,
    sourceSegmentSize: sourceSegmentSize,
    sourceSegmentPosition: sourceSegmentPosition,
    targetWindowLength: targetWindowLength,
    deltaEncodingLength: deltaEncodingLength,
    deltaIndicator: deltaIndicator,
    dataSectionLength: dataSectionLength,
    instructionSectionLength: instructionSectionLength,
    addressSectionLength: addressSectionLength,
    dataSection: dataSection,
    instructionSection: instructionSection,
    addressSection: addressSection,
    checksum: checksum,
    hasChecksum: hasChecksum,
  );
}
