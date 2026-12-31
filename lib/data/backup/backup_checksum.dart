import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Computes the canonical SHA-256 checksum of a v2 backup manifest payload.
///
/// The checksum covers the manifest (without its `checksum` field) and every
/// payload entry, sorted by entry name, with explicit length framing.
String computeBackupChecksum({
  required Map<String, dynamic> manifestWithoutChecksum,
  required Map<String, List<int>> entries,
}) {
  final Sha256 hasher = Sha256();

  void add(List<int> bytes) {
    final Uint8List data = bytes is Uint8List
        ? bytes
        : Uint8List.fromList(bytes);
    hasher.update(data, 0, data.length);
  }

  add(utf8.encode('nasab-backup-v2\n'));
  final Map<String, dynamic> manifest = Map<String, dynamic>.of(
    manifestWithoutChecksum,
  )..remove('checksum');
  add(utf8.encode(jsonEncode(_canonicalize(manifest))));
  add(<int>[0]);

  final List<String> names = entries.keys.toList()..sort();
  for (final String name in names) {
    final List<int> bytes = entries[name]!;
    add(utf8.encode(name));
    add(<int>[0]);
    add(utf8.encode(bytes.length.toString()));
    add(<int>[0]);
    add(bytes);
    add(<int>[0]);
  }
  final Uint8List digest = hasher.digest();
  final StringBuffer hex = StringBuffer();
  for (final int byte in digest) {
    hex.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return hex.toString();
}

Object? _canonicalize(Object? value) {
  if (value is Map) {
    final List<String> keys =
        value.keys.map((Object? k) => k.toString()).toList()..sort();
    return <String, Object?>{
      for (final String key in keys) key: _canonicalize(value[key]),
    };
  }
  if (value is List) {
    return value.map(_canonicalize).toList();
  }
  return value;
}
