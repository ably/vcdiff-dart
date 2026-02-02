import 'dart:typed_data';

/// VCDIFF file header - RFC 3284 Section 4.1
class Header {
  final List<int> magic;
  final int version;
  final int indicator;

  const Header({
    required this.magic,
    required this.version,
    required this.indicator,
  });
}

/// VCDIFF window - RFC 3284 Section 4.2
class Window {
  final int winIndicator;
  final int sourceSegmentSize;
  final int sourceSegmentPosition;
  final int targetWindowLength;
  final int deltaEncodingLength;
  final int deltaIndicator;
  final int dataSectionLength;
  final int instructionSectionLength;
  final int addressSectionLength;
  final Uint8List dataSection;
  final Uint8List instructionSection;
  final Uint8List addressSection;
  final int? checksum;
  final bool hasChecksum;

  const Window({
    required this.winIndicator,
    required this.sourceSegmentSize,
    required this.sourceSegmentPosition,
    required this.targetWindowLength,
    required this.deltaEncodingLength,
    required this.deltaIndicator,
    required this.dataSectionLength,
    required this.instructionSectionLength,
    required this.addressSectionLength,
    required this.dataSection,
    required this.instructionSection,
    required this.addressSection,
    this.checksum,
    required this.hasChecksum,
  });
}

/// Instruction type enumeration
enum InstructionType { noop, add, run, copy }

/// Code table entry from RFC 3284 default table
class Instruction {
  final InstructionType type;
  final int size;
  final int mode;

  const Instruction({
    required this.type,
    required this.size,
    required this.mode,
  });
}

/// Runtime instruction with resolved size and data
class RuntimeInstruction {
  final InstructionType type;
  final int size;
  final int mode;
  final Uint8List? data;

  const RuntimeInstruction({
    required this.type,
    required this.size,
    required this.mode,
    this.data,
  });
}

/// Parsed delta structure
class ParsedDelta {
  final Header header;
  final List<Window> windows;

  const ParsedDelta({required this.header, required this.windows});
}
