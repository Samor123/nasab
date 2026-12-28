import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Delivers an already-rendered, privacy-safe PNG to the operating system.
///
/// The implementation only writes bytes to a temporary file and returns its
/// path. It never reads the original tree, never stores metadata in the file
/// name beyond a sanitized base name, and never keeps a copy after the system
/// share sheet is dismissed.
class ImageShare {
  const ImageShare();

  Future<String> sharePng({
    required Uint8List bytes,
    String fileName = 'nasab-tree-export.png',
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError('bytes must not be empty');
    }
    final String safeName = _sanitizeFileName(fileName);
    final Directory directory = await getTemporaryDirectory();
    final File file = File(p.join(directory.path, safeName));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  static String _sanitizeFileName(String fileName) {
    final StringBuffer buffer = StringBuffer();
    for (final int codeUnit in fileName.codeUnits) {
      final String char = String.fromCharCode(codeUnit);
      if (RegExp(r'[A-Za-z0-9._-]').hasMatch(char)) {
        buffer.write(char);
      }
    }
    String name = buffer.toString();
    if (name.isEmpty) {
      name = 'nasab-tree-export.png';
    }
    if (!name.toLowerCase().endsWith('.png')) {
      name = '$name.png';
    }
    return name;
  }
}
