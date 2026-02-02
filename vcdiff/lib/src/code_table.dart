import 'constants.dart';
import 'types.dart';

/// VCDIFF instruction code table - RFC 3284 Section 5
class CodeTable {
  final List<List<Instruction>> _entries;

  CodeTable._(this._entries);

  /// Gets the instruction at the specified code and slot
  Instruction get(int code, int slot) {
    return _entries[code][slot];
  }

  /// Builds and returns the default RFC 3284 code table
  static CodeTable buildDefault() {
    // Initialize all entries to NoOp (256 codes, 2 slots each)
    final entries = List.generate(
      instructionTableSize,
      (_) => [
        const Instruction(type: InstructionType.noop, size: 0, mode: 0),
        const Instruction(type: InstructionType.noop, size: 0, mode: 0),
      ],
    );

    // Entry 0: RUN with size 0
    entries[0][0] = const Instruction(
      type: InstructionType.run,
      size: 0,
      mode: 0,
    );

    // Entries 1-18: ADD with sizes 0-17
    for (int i = 0; i < 18; i++) {
      entries[i + 1][0] = Instruction(
        type: InstructionType.add,
        size: i,
        mode: 0,
      );
    }

    int index = 19;

    // Entries 19-162: COPY instructions with different modes and sizes
    for (int mode = 0; mode < 9; mode++) {
      // COPY with size 0 (size will be read from stream)
      entries[index][0] = Instruction(
        type: InstructionType.copy,
        size: 0,
        mode: mode,
      );
      index++;

      // COPY with sizes 4-18
      for (int size = 4; size < 19; size++) {
        entries[index][0] = Instruction(
          type: InstructionType.copy,
          size: size,
          mode: mode,
        );
        index++;
      }
    }

    // Entries 163-234: Combined ADD+COPY instructions (modes 0-5)
    for (int mode = 0; mode < 6; mode++) {
      for (int addSize = 1; addSize < 5; addSize++) {
        for (int copySize = 4; copySize < 7; copySize++) {
          entries[index][0] = Instruction(
            type: InstructionType.add,
            size: addSize,
            mode: 0,
          );
          entries[index][1] = Instruction(
            type: InstructionType.copy,
            size: copySize,
            mode: mode,
          );
          index++;
        }
      }
    }

    // Entries 235-246: More combined ADD+COPY instructions (modes 6-8)
    for (int mode = 6; mode < 9; mode++) {
      for (int addSize = 1; addSize < 5; addSize++) {
        entries[index][0] = Instruction(
          type: InstructionType.add,
          size: addSize,
          mode: 0,
        );
        entries[index][1] = Instruction(
          type: InstructionType.copy,
          size: 4,
          mode: mode,
        );
        index++;
      }
    }

    // Entries 247-255: COPY+ADD combinations
    for (int mode = 0; mode < 9; mode++) {
      entries[index][0] = Instruction(
        type: InstructionType.copy,
        size: 4,
        mode: mode,
      );
      entries[index][1] = const Instruction(
        type: InstructionType.add,
        size: 1,
        mode: 0,
      );
      index++;
    }

    return CodeTable._(entries);
  }
}

/// Default code table instance
final defaultCodeTable = CodeTable.buildDefault();
