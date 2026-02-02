// VCDIFF exception hierarchy

/// Base exception for all VCDIFF errors
class VcdiffException implements Exception {
  final String message;

  VcdiffException(this.message);

  @override
  String toString() => 'VcdiffException: $message';
}

/// Invalid VCDIFF magic bytes
class InvalidMagicException extends VcdiffException {
  InvalidMagicException(super.message);

  @override
  String toString() => 'InvalidMagicException: $message';
}

/// Unsupported VCDIFF version
class InvalidVersionException extends VcdiffException {
  InvalidVersionException(super.message);

  @override
  String toString() => 'InvalidVersionException: $message';
}

/// Invalid VCDIFF format
class InvalidFormatException extends VcdiffException {
  InvalidFormatException(super.message);

  @override
  String toString() => 'InvalidFormatException: $message';
}

/// Corrupted VCDIFF data
class CorruptedDataException extends VcdiffException {
  CorruptedDataException(super.message);

  @override
  String toString() => 'CorruptedDataException: $message';
}

/// Invalid checksum
class InvalidChecksumException extends VcdiffException {
  InvalidChecksumException(super.message);

  @override
  String toString() => 'InvalidChecksumException: $message';
}
