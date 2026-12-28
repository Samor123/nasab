import 'dart:typed_data';

import '../../domain/family/family_tree.dart';
import '../../domain/family/person.dart';
import 'redact_tree.dart';

/// Metadata that is safe to store alongside or inside an exported image.
///
/// It deliberately contains no tree name, person name, place, note or photo
/// reference.
class ExportMetadata {
  const ExportMetadata({
    required this.title,
    required this.fileName,
    required this.mimeType,
    required this.privacyMode,
    required this.redactedPersonCount,
    required this.personCount,
    this.generatedAt,
  });

  final String title;
  final String fileName;
  final String mimeType;
  final ExportPrivacyMode privacyMode;
  final int redactedPersonCount;
  final int personCount;
  final DateTime? generatedAt;

  Map<String, String> toMap() => <String, String>{
        'title': title,
        'fileName': fileName,
        'mimeType': mimeType,
        'privacyMode': privacyMode.name,
        'redactedPersonCount': '$redactedPersonCount',
        'personCount': '$personCount',
        if (generatedAt != null) 'generatedAt': generatedAt!.toUtc().toIso8601String(),
      };
}

/// A frozen, privacy-safe description of one exported tree image.
///
/// The [redactedTree] is the tree that must be rendered; the original
/// [sourceTree] is retained only so callers can compare counts and identities
/// without re-running redaction.
class ExportSnapshot {
  ExportSnapshot({
    required this.sourceTree,
    required this.redactedTree,
    required this.title,
    required this.fileName,
    required this.policy,
    this.centerId,
    DateTime? generatedAt,
    this.previewBytes,
    ExportMetadata? metadata,
  })  : generatedAt = generatedAt ?? DateTime.now().toUtc(),
        metadata = metadata ??
            ExportMetadata(
              title: title,
              fileName: fileName,
              mimeType: 'image/png',
              privacyMode: policy.mode,
              redactedPersonCount: _countRedacted(sourceTree, redactedTree),
              personCount: sourceTree.people.length,
              generatedAt: generatedAt ?? DateTime.now().toUtc(),
            );

  final FamilyTree sourceTree;
  final FamilyTree redactedTree;
  final String title;
  final String fileName;
  final ExportRedactionPolicy policy;
  final PersonId? centerId;
  final DateTime generatedAt;

  /// Optional rendered preview bytes. These are kept separate from the tree so
  /// the snapshot can be prepared before rendering.
  final Uint8List? previewBytes;

  final ExportMetadata metadata;

  /// Returns a copy with rendered preview bytes attached.
  ExportSnapshot withPreview(Uint8List bytes) => ExportSnapshot(
        sourceTree: sourceTree,
        redactedTree: redactedTree,
        title: title,
        fileName: fileName,
        policy: policy,
        centerId: centerId,
        generatedAt: generatedAt,
        previewBytes: bytes,
        metadata: metadata,
      );

  /// Builds a privacy-safe snapshot from [tree].
  ///
  /// The title and file name are generic by default and never contain the tree
  /// name or any person name. Callers may supply an already-safe [title].
  static ExportSnapshot create({
    required FamilyTree tree,
    ExportRedactionPolicy policy = ExportRedactionPolicy.standard,
    String? title,
    String? fileName,
    PersonId? centerId,
    DateTime? generatedAt,
  }) {
    final String safeTitle = _safeTitle(title);
    final String safeFileName = _safeFileName(fileName, generatedAt);
    final FamilyTree redacted = redactTree(tree, policy: policy);
    return ExportSnapshot(
      sourceTree: tree,
      redactedTree: redacted,
      title: safeTitle,
      fileName: safeFileName,
      policy: policy,
      centerId: centerId,
      generatedAt: generatedAt,
    );
  }

  static String _safeTitle(String? title) {
    final String candidate = (title ?? 'Family tree').trim();
    if (candidate.isEmpty) {
      return 'Family tree';
    }
    return candidate;
  }

  static String _safeFileName(String? fileName, DateTime? generatedAt) {
    final String base = (fileName ?? 'nasab-tree-export').trim();
    final StringBuffer buffer = StringBuffer();
    for (final int codeUnit in base.codeUnits) {
      final String char = String.fromCharCode(codeUnit);
      if (RegExp(r'[A-Za-z0-9._-]').hasMatch(char)) {
        buffer.write(char);
      }
    }
    String name = buffer.toString();
    if (name.isEmpty) {
      name = 'nasab-tree-export';
    }
    if (!name.toLowerCase().endsWith('.png')) {
      name = '$name.png';
    }
    return name;
  }

  static int _countRedacted(FamilyTree source, FamilyTree redacted) {
    int count = 0;
    for (int i = 0; i < source.people.length; i++) {
      if (source.people[i].displayName != redacted.people[i].displayName ||
          source.people[i].photoRef != redacted.people[i].photoRef) {
        count++;
      }
    }
    return count;
  }
}