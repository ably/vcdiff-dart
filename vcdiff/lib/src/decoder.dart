import 'dart:typed_data';

import 'adler32.dart';
import 'address_cache.dart';
import 'code_table.dart';
import 'constants.dart';
import 'exceptions.dart';
import 'parser.dart';
import 'types.dart';
import 'varint.dart';

/// VCDIFF decoder interface
abstract class Decoder {
  /// Creates a decoder with the specified source data
  factory Decoder(Uint8List source) = _DecoderImpl;

  /// Decodes a VCDIFF delta and returns the target data
  Uint8List decode(Uint8List delta);
}

/// Internal decoder implementation
class _DecoderImpl implements Decoder {
  final Uint8List source;

  _DecoderImpl(this.source);

  @override
  Uint8List decode(Uint8List delta) {
    // Parse the delta to get structured information
    final parsed = parseDelta(delta);

    // Process all windows and accumulate target data
    final targetBuilder = BytesBuilder();

    for (final window in parsed.windows) {
      // Decode this window's target data
      final windowTarget = _decodeWindow(window, source);
      targetBuilder.add(windowTarget);
    }

    return targetBuilder.toBytes();
  }

  /// Decodes a single window using the source data
  Uint8List _decodeWindow(Window window, Uint8List source) {
    // Initialize address cache
    final addressCache = AddressCache(
      nearSize: nearCacheSize,
      sameSize: sameCacheSize,
    );
    addressCache.reset(window.addressSection);

    // Get source segment for this window
    Uint8List sourceSegment;
    int sourceLength;

    if (window.winIndicator & vcdSource != 0) {
      // Use source data
      final start = window.sourceSegmentPosition;
      final end = start + window.sourceSegmentSize;

      if (end > source.length) {
        throw InvalidFormatException(
          'Source segment position $start + size ${window.sourceSegmentSize} = $end '
          'exceeds source length ${source.length}',
        );
      }

      sourceSegment = source.sublist(start, end);
      sourceLength = sourceSegment.length;
    } else {
      sourceSegment = Uint8List(0);
      sourceLength = 0;
    }

    // Create target buffer
    final targetBuilder = BytesBuilder();

    // Parse and execute instructions
    final instructions = _parseInstructions(
      window.instructionSection,
      window.dataSection,
      addressCache,
    );

    // Execute each instruction
    for (final instruction in instructions) {
      switch (instruction.type) {
        case InstructionType.noop:
          // Skip
          continue;

        case InstructionType.add:
          // Add data from the instruction's data
          if (instruction.data == null ||
              instruction.data!.length != instruction.size) {
            throw InvalidFormatException(
              'ADD instruction size mismatch: expected ${instruction.size} bytes, '
              'got ${instruction.data?.length ?? 0}',
            );
          }
          targetBuilder.add(instruction.data!);
          break;

        case InstructionType.run:
          // Repeat a single byte
          if (instruction.data == null || instruction.data!.length != 1) {
            throw InvalidFormatException(
              'RUN instruction requires exactly 1 byte of data, got ${instruction.data?.length ?? 0}',
            );
          }
          final runByte = instruction.data![0];
          targetBuilder.add(
            Uint8List.fromList(List.filled(instruction.size, runByte)),
          );
          break;

        case InstructionType.copy:
          // Decode the address using the address cache
          final targetBytes = targetBuilder.toBytes();
          final here = targetBytes.length + sourceLength;
          final addr = addressCache.decodeAddress(here, instruction.mode);

          // Determine if copying from source or target
          if (addr < sourceLength) {
            // Copy from source segment
            final end = addr + instruction.size;
            if (end > sourceLength) {
              throw InvalidFormatException(
                'COPY instruction address $addr + size ${instruction.size} = $end '
                'exceeds source segment length $sourceLength',
              );
            }
            targetBuilder.add(sourceSegment.sublist(addr, end));
          } else {
            // Copy from target data (self-referential copy)
            final targetAddr = addr - sourceLength;

            if (targetAddr >= targetBytes.length) {
              throw InvalidFormatException(
                'COPY instruction address $addr references target position $targetAddr '
                'but target only has ${targetBytes.length} bytes',
              );
            }

            // Handle overlapping copies byte by byte
            // This is necessary when copying from a position that overlaps with the destination
            for (int i = 0; i < instruction.size; i++) {
              final currentTarget = targetBuilder.toBytes();
              final copyPos = targetAddr + i;

              if (copyPos >= currentTarget.length) {
                throw InvalidFormatException(
                  'COPY instruction would read beyond target bounds: '
                  'position $copyPos, target size ${currentTarget.length}',
                );
              }

              targetBuilder.addByte(currentTarget[copyPos]);
            }
          }
          break;
      }
    }

    final target = targetBuilder.toBytes();

    // Validate Adler32 checksum if present
    if (window.hasChecksum) {
      final computed = Adler32.compute(
        1,
        target,
      ); // Adler32 starts with initial value 1
      if (computed != window.checksum) {
        throw InvalidChecksumException(
          'Checksum validation failed: expected 0x${window.checksum!.toRadixString(16).padLeft(8, '0')}, '
          'got 0x${computed.toRadixString(16).padLeft(8, '0')}',
        );
      }
    }

    return target;
  }

  /// Parses instructions from the instruction section
  List<RuntimeInstruction> _parseInstructions(
    Uint8List instructionData,
    Uint8List dataSection,
    AddressCache addressCache,
  ) {
    final instructions = <RuntimeInstruction>[];
    int instructionOffset = 0;
    int dataIndex = 0;

    while (instructionOffset < instructionData.length) {
      final code = instructionData[instructionOffset];
      instructionOffset++;

      // Each code can have up to 2 instructions
      for (int slot = 0; slot < 2; slot++) {
        final instruction = defaultCodeTable.get(code, slot);

        if (instruction.type == InstructionType.noop) {
          continue;
        }

        int size = instruction.size;

        // If size is 0, read it from the instruction stream as a varint
        if (size == 0 && instruction.type != InstructionType.noop) {
          final sizeResult = VarintReader.readVarint(
            instructionData,
            instructionOffset,
          );
          size = sizeResult.value;
          instructionOffset += sizeResult.bytesRead;
        }

        Uint8List? data;

        // Handle instruction-specific data
        switch (instruction.type) {
          case InstructionType.add:
            if (dataIndex + size > dataSection.length) {
              throw CorruptedDataException(
                'ADD instruction at offset $instructionOffset requires $size bytes '
                'but only ${dataSection.length - dataIndex} available in data section',
              );
            }
            data = dataSection.sublist(dataIndex, dataIndex + size);
            dataIndex += size;
            break;

          case InstructionType.run:
            if (dataIndex >= dataSection.length) {
              throw CorruptedDataException(
                'RUN instruction at offset $instructionOffset requires 1 byte '
                'but no data available in data section',
              );
            }
            data = Uint8List.fromList([dataSection[dataIndex]]);
            dataIndex++;
            break;

          case InstructionType.copy:
            // Address will be decoded when needed during execution
            data = null;
            break;

          case InstructionType.noop:
            // Should not reach here
            continue;
        }

        instructions.add(
          RuntimeInstruction(
            type: instruction.type,
            size: size,
            mode: instruction.mode,
            data: data,
          ),
        );
      }
    }

    return instructions;
  }
}

/// Decodes a VCDIFF delta using the provided source data
///
/// Returns the reconstructed target data.
/// Throws [VcdiffException] on invalid format or checksum failure.
Uint8List decode(Uint8List source, Uint8List delta) {
  final decoder = Decoder(source);
  return decoder.decode(delta);
}
