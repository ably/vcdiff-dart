// VCDIFF constants as defined in RFC 3284

// VCDIFF magic bytes and version - RFC 3284 Section 4.1
/// First magic byte: 'V' with high bit set
const int vcdiffMagic1 = 0xD6;

/// Second magic byte: 'C' with high bit set
const int vcdiffMagic2 = 0xC3;

/// Third magic byte: 'D' with high bit set
const int vcdiffMagic3 = 0xC4;

/// Version 0 as defined in RFC 3284
const int vcdiffVersion = 0x00;

/// Expected magic number sequence - RFC 3284 Section 4.1
const List<int> vcdiffMagic = [vcdiffMagic1, vcdiffMagic2, vcdiffMagic3];

// Header indicator flags - RFC 3284 Section 4.1
/// VCD_DECOMPRESS: secondary compression used
const int vcdDecompress = 0x01;

/// VCD_CODETABLE: custom instruction table used
const int vcdCodetable = 0x02;

/// VCD_APPHEADER: application header present
const int vcdAppHeader = 0x04;

// Window indicator flags - RFC 3284 Section 4.2
/// VCD_SOURCE: window uses source data
const int vcdSource = 0x01;

/// VCD_TARGET: window uses target data
const int vcdTarget = 0x02;

/// VCD_ADLER32: window includes Adler-32 checksum (non-standard extension)
const int vcdAdler32 = 0x04;

// Variable-length integer encoding constants - RFC 3284 Section 2
/// High bit indicates continuation
const int varintContinuationBit = 0x80;

/// Mask for 7-bit value portion
const int varintValueMask = 0x7F;

/// Maximum number of bytes for 32-bit varint
const int varintMaxBytes = 5;

/// Bits to shift for each byte
const int varintShiftIncrement = 7;

// Address cache configuration - RFC 3284 Section 5.3
/// Size of "near" address cache
const int nearCacheSize = 4;

/// Size of "same" address cache
const int sameCacheSize = 3 * 256;

/// Size of instruction code table
const int instructionTableSize = 256;

// File format validation constants
/// Minimum VCDIFF file size (magic + version + indicator)
const int minimumFileSize = 5;

// Adler32 checksum constants
/// Base for modulo arithmetic
const int adler32Base = 65521;

/// Number of iterations we can safely do before applying the modulo
const int adler32NMax = 5552;

/// Adler32 checksum size in bytes
const int adler32ChecksumSize = 4;

// Address cache modes - RFC 3284 Section 5.3
/// Mode 0: SELF - direct address from stream
const int addressModeSelf = 0;

/// Mode 1: HERE - offset from current position
const int addressModeHere = 1;

/// Maximum valid address mode
const int addressModeMax = 8;
