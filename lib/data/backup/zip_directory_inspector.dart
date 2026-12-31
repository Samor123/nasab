import 'dart:convert';
import 'dart:typed_data';

import '../../domain/backup/backup_errors.dart';
import '../../domain/backup/backup_limits.dart';

class ZipRawEntry {
  const ZipRawEntry({
    required this.name,
    required this.flags,
    required this.method,
    required this.compressedSize,
    required this.uncompressedSize,
    required this.versionMadeBy,
    required this.externalAttributes,
  });

  final String name;
  final int flags;
  final int method;
  final int compressedSize;
  final int uncompressedSize;
  final int versionMadeBy;
  final int externalAttributes;

  bool get isEncrypted =>
      (flags & 0x1) != 0 || (flags & 0x40) != 0 || method == 99;

  bool get isSymlink {
    final int host = (versionMadeBy >> 8) & 0xff;
    if (host != 3) return false;
    return ((externalAttributes >> 16) & 0xF000) == 0xA000;
  }

  bool get isDirectory => name.endsWith('/');
}

class ZipDirectoryInspection {
  const ZipDirectoryInspection({
    required this.entries,
    required this.anyEncrypted,
  });

  final List<ZipRawEntry> entries;
  final bool anyEncrypted;
}

/// Lightweight raw ZIP central-directory inspector that rejects duplicate,
/// unsafe, symlink and directory entries and enforces size/count limits
/// before the archive is decoded/decompressed.
class ZipDirectoryInspector {
  const ZipDirectoryInspector();

  ZipDirectoryInspection inspect(Uint8List bytes, BackupLimits limits) {
    if (bytes.length < 22) {
      throw const BackupCorruptException('zip too short');
    }
    int eocd = -1;
    final int minOffset = bytes.length - 22 - 65535 < 0
        ? 0
        : bytes.length - 22 - 65535;
    for (int i = bytes.length - 22; i >= minOffset; i--) {
      if (_u32(bytes, i) == 0x06054b50) {
        final int commentLength = _u16(bytes, i + 20);
        if (i + 22 + commentLength == bytes.length) {
          eocd = i;
          break;
        }
      }
    }
    if (eocd < 0) {
      throw const BackupCorruptException('missing zip end record');
    }
    final int totalEntries = _u16(bytes, eocd + 10);
    final int centralSize = _u32(bytes, eocd + 12);
    final int centralOffset = _u32(bytes, eocd + 16);
    if (totalEntries == 0xffff ||
        centralSize == 0xffffffff ||
        centralOffset == 0xffffffff) {
      throw const BackupLimitExceededException('zip64');
    }
    if (totalEntries > limits.maxEntries) {
      throw const BackupLimitExceededException('entryCount');
    }
    if (centralOffset + centralSize > eocd || centralSize > bytes.length) {
      throw const BackupCorruptException('central directory out of bounds');
    }

    final List<ZipRawEntry> entries = <ZipRawEntry>[];
    final Set<String> names = <String>{};
    int offset = centralOffset;
    int totalUncompressed = 0;
    bool anyEncrypted = false;

    for (int index = 0; index < totalEntries; index++) {
      if (offset + 46 > eocd || _u32(bytes, offset) != 0x02014b50) {
        throw const BackupCorruptException('bad central directory entry');
      }
      final int versionMadeBy = _u16(bytes, offset + 4);
      final int flags = _u16(bytes, offset + 8);
      final int method = _u16(bytes, offset + 10);
      final int compressedSize = _u32(bytes, offset + 20);
      final int uncompressedSize = _u32(bytes, offset + 24);
      final int nameLength = _u16(bytes, offset + 28);
      final int extraLength = _u16(bytes, offset + 30);
      final int commentLength = _u16(bytes, offset + 32);
      final int externalAttributes = _u32(bytes, offset + 38);
      final int nameStart = offset + 46;
      final int next = nameStart + nameLength + extraLength + commentLength;
      if (next > eocd) {
        throw const BackupCorruptException('central entry out of bounds');
      }
      if (compressedSize == 0xffffffff || uncompressedSize == 0xffffffff) {
        throw const BackupLimitExceededException('zip64');
      }
      final String name;
      try {
        name = utf8.decode(
          Uint8List.sublistView(bytes, nameStart, nameStart + nameLength),
          allowMalformed: false,
        );
      } catch (_) {
        throw const BackupCorruptException('invalid utf8 entry name');
      }
      if (name.isEmpty ||
          name.contains('\\') ||
          name.startsWith('/') ||
          name.contains('..') ||
          name.codeUnits.any((int c) => c < 0x20 || c == 0x7f)) {
        throw BackupValidationException(
          BackupValidationKind.manifest,
          treeId: 'unsafeEntryName',
        );
      }
      final ZipRawEntry entry = ZipRawEntry(
        name: name,
        flags: flags,
        method: method,
        compressedSize: compressedSize,
        uncompressedSize: uncompressedSize,
        versionMadeBy: versionMadeBy,
        externalAttributes: externalAttributes,
      );
      if (entry.isDirectory || entry.isSymlink) {
        throw BackupValidationException(
          BackupValidationKind.manifest,
          treeId: 'unsafeEntryType',
        );
      }
      if (!names.add(name)) {
        throw BackupValidationException(
          BackupValidationKind.manifest,
          treeId: 'duplicateEntry',
        );
      }
      if (uncompressedSize > limits.maxEntryBytes) {
        throw const BackupLimitExceededException('entrySize');
      }
      totalUncompressed += uncompressedSize;
      if (totalUncompressed > limits.maxTotalUncompressedBytes) {
        throw const BackupLimitExceededException('totalUncompressed');
      }
      if (entry.isEncrypted) {
        anyEncrypted = true;
      }
      entries.add(entry);
      offset = next;
    }
    return ZipDirectoryInspection(entries: entries, anyEncrypted: anyEncrypted);
  }

  static int _u16(Uint8List b, int i) => b[i] | (b[i + 1] << 8);

  static int _u32(Uint8List b, int i) =>
      b[i] | (b[i + 1] << 8) | (b[i + 2] << 16) | (b[i + 3] << 24);
}
