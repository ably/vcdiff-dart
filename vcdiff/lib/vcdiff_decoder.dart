/// VCDIFF (RFC 3284) decoder implementation in Dart
///
/// This library provides a decoder for VCDIFF delta files, which express
/// one data stream as a variant of another data stream. VCDIFF is commonly
/// used for binary differencing, compression, and patch applications.
///
/// Example usage:
/// ```dart
/// import 'dart:io';
/// import 'dart:typed_data';
/// import 'package:vcdiff_decoder/vcdiff_decoder.dart';
///
/// void main() {
///   // Read files
///   final source = File('original.txt').readAsBytesSync();
///   final delta = File('changes.vcdiff').readAsBytesSync();
///
///   // Decode the delta
///   final target = decode(source, delta);
///
///   // Write result
///   File('result.txt').writeAsBytesSync(target);
/// }
/// ```
library;

export 'src/decoder.dart' show Decoder, decode;
export 'src/exceptions.dart';
