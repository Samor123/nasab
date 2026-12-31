import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../domain/backup/backup_errors.dart';
import '../../domain/backup/backup_limits.dart';
import '../../domain/backup/backup_snapshot.dart';
import '../../domain/backup/forbidden_union_gate.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/ports/backup_reader.dart';
import 'backup_checksum.dart';
import 'backup_manifest.dart';
import 'backup_serializer.dart';
import 'zip_directory_inspector.dart';

/// Local implementation of [BackupReader] that reads passwordless v2 archives
/// and legacy v1 archives (including password-protected ones on demand).
class LocalBackupArchiveReader implements BackupReader {
  LocalBackupArchiveReader({
    this._serializer = const BackupSerializer(),
    this.limits = BackupLimits.defaults,
    this.gate = const ForbiddenUnionGate(),
    this._inspector = const ZipDirectoryInspector(),
  });

  final BackupSerializer _serializer;
  final BackupLimits limits;
  final ForbiddenUnionGate gate;
  final ZipDirectoryInspector _inspector;

  static final RegExp _safeMediaRef = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$');
  static final RegExp _checksumPattern = RegExp(r'^[0-9a-f]{64}$');

  @override
  Future<BackupSnapshot> readBackup({
    required String sourcePath,
    String? password,
  }) async {
    if (sourcePath.isEmpty) {
      throw ArgumentError('sourcePath must not be empty');
    }
    final File file = File(sourcePath);
    if (!await file.exists()) {
      throw BackupFileNotFoundException(sourcePath);
    }
    final int length = await file.length();
    if (length > limits.maxFileBytes) {
      throw const BackupLimitExceededException('fileSize');
    }
    final Uint8List bytes = await file.readAsBytes();
    if (bytes.length > limits.maxFileBytes) {
      throw const BackupLimitExceededException('fileSize');
    }

    final ZipDirectoryInspection inspection;
    try {
      inspection = _inspector.inspect(bytes, limits);
    } on BackupException {
      rethrow;
    } catch (error) {
      throw BackupCorruptException(error.toString());
    }

    final bool encrypted = inspection.anyEncrypted;
    if (encrypted && (password == null || password.isEmpty)) {
      throw const BackupPasswordRequiredException();
    }

    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(
        bytes,
        verify: true,
        throwOnError: true,
        password: encrypted ? password : null,
      );
    } on ArchivePasswordException {
      throw encrypted
          ? const BackupWrongPasswordException()
          : const BackupCorruptException('unexpected encrypted entry');
    } on ArchiveMacException {
      throw encrypted
          ? const BackupWrongPasswordException()
          : const BackupCorruptException('mac failure');
    } on ArchiveChecksumException catch (error) {
      throw BackupCorruptException(error.toString());
    } on ArchiveLimitException catch (error) {
      throw BackupLimitExceededException(error.toString());
    } catch (error) {
      throw BackupCorruptException(error.toString());
    }

    final List<String> rawNames = inspection.entries
        .map((ZipRawEntry e) => e.name)
        .toList();
    if (archive.files.length != rawNames.length) {
      throw const BackupCorruptException('entry count changed after decode');
    }

    final Map<String, Uint8List> contents = <String, Uint8List>{};
    int totalBytes = 0;
    for (final ArchiveFile entry in archive.files) {
      if (!rawNames.contains(entry.name) || contents.containsKey(entry.name)) {
        throw const BackupCorruptException('unexpected decoded entry');
      }
      Uint8List data;
      try {
        final dynamic content = entry.content;
        if (content is! List<int>) {
          throw const BackupCorruptException('unsupported entry content');
        }
        data = content is Uint8List ? content : Uint8List.fromList(content);
      } on ArchivePasswordException {
        throw encrypted
            ? const BackupWrongPasswordException()
            : const BackupCorruptException('unexpected encrypted entry');
      } on ArchiveMacException {
        throw encrypted
            ? const BackupWrongPasswordException()
            : const BackupCorruptException('mac failure');
      } on BackupException {
        rethrow;
      } catch (error) {
        throw BackupCorruptException(error.toString());
      }
      if (data.length > limits.maxEntryBytes) {
        throw const BackupLimitExceededException('entrySize');
      }
      totalBytes += data.length;
      if (totalBytes > limits.maxTotalUncompressedBytes) {
        throw const BackupLimitExceededException('totalUncompressed');
      }
      contents[entry.name] = data;
    }

    final Uint8List? manifestBytes = contents['manifest.json'];
    if (manifestBytes == null) {
      throw const BackupValidationException(
        BackupValidationKind.manifest,
        treeId: 'manifest.json',
      );
    }
    if (manifestBytes.length > limits.maxManifestBytes) {
      throw const BackupLimitExceededException('manifestSize');
    }
    Map<String, dynamic> manifestJson;
    try {
      final dynamic decoded = jsonDecode(utf8.decode(manifestBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('manifest root is not an object');
      }
      manifestJson = decoded;
    } catch (error) {
      throw BackupCorruptException('invalid manifest JSON: $error');
    }

    final dynamic rawVersion = manifestJson['formatVersion'];
    if (rawVersion is! int) {
      throw const BackupValidationException(
        BackupValidationKind.manifest,
        treeId: 'formatVersion',
      );
    }
    if (rawVersion > BackupManifest.currentFormatVersion) {
      throw BackupUnsupportedVersionException(rawVersion);
    }
    if (rawVersion < 1) {
      throw const BackupCorruptException('invalid format version');
    }
    final BackupManifest manifest;
    try {
      manifest = BackupManifest.fromJson(manifestJson);
    } catch (error) {
      throw BackupValidationException(
        BackupValidationKind.manifest,
        treeId: error.toString(),
      );
    }

    // 1. Manifest field structure and whitelist of archive entries.
    _validateManifestFields(manifest);
    final Set<String> expectedNames = <String>{
      'manifest.json',
      for (final String id in manifest.treeIds) 'trees/$id.json',
      for (final String ref in manifest.mediaRefs) 'media/$ref.bin',
    };
    if (expectedNames.length != contents.length ||
        !contents.keys.toSet().containsAll(expectedNames) ||
        !expectedNames.containsAll(contents.keys)) {
      throw const BackupValidationException(
        BackupValidationKind.manifest,
        treeId: 'entryWhitelist',
      );
    }

    // 2. Checksum for format v2 and newer.
    if (manifest.formatVersion >= 2) {
      final String? checksum = manifest.checksum;
      if (checksum == null || !_checksumPattern.hasMatch(checksum)) {
        throw const BackupValidationException(
          BackupValidationKind.manifest,
          treeId: 'checksum',
        );
      }
      final Map<String, List<int>> payload = <String, List<int>>{};
      for (final MapEntry<String, Uint8List> entry in contents.entries) {
        if (entry.key != 'manifest.json') {
          payload[entry.key] = entry.value;
        }
      }
      final String expected = computeBackupChecksum(
        manifestWithoutChecksum: manifestJson,
        entries: payload,
      );
      if (expected != checksum) {
        throw const BackupChecksumMismatchException();
      }
    }

    // 3. Trees and aggregate counts.
    final List<FamilyTree> trees = <FamilyTree>[];
    int personCount = 0;
    int linkCount = 0;
    int unionCount = 0;
    int claimCount = 0;
    int breastfeedingLinkCount = 0;
    int totalPeople = 0;
    final JsonDepthChecker depthChecker = JsonDepthChecker(limits.maxJsonDepth);
    for (final String treeId in manifest.treeIds) {
      final Uint8List treeBytes = contents['trees/$treeId.json']!;
      if (treeBytes.length > limits.maxTreeJsonBytes) {
        throw const BackupLimitExceededException('treeJsonSize');
      }
      Map<String, dynamic> treeJson;
      try {
        final dynamic decoded = jsonDecode(utf8.decode(treeBytes));
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('tree root is not an object');
        }
        depthChecker.check(decoded);
        treeJson = decoded;
      } on BackupException {
        rethrow;
      } catch (error) {
        throw BackupValidationException(
          BackupValidationKind.structural,
          treeId: treeId,
        );
      }
      FamilyTree tree;
      try {
        tree = _serializer.deserializeTree(treeJson);
      } catch (error) {
        throw BackupValidationException(
          BackupValidationKind.structural,
          treeId: treeId,
        );
      }
      if (tree.id.value != treeId || manifest.treeNames[treeId] != tree.name) {
        throw BackupValidationException(
          BackupValidationKind.manifest,
          treeId: treeId,
        );
      }
      if (tree.people.length > limits.maxPeoplePerTree) {
        throw const BackupLimitExceededException('peoplePerTree');
      }
      totalPeople += tree.people.length;
      if (totalPeople > limits.maxTotalPeople) {
        throw const BackupLimitExceededException('totalPeople');
      }
      personCount += tree.people.length;
      linkCount += tree.parentLinks.length;
      unionCount += tree.unions.length;
      claimCount += tree.claims.length;
      breastfeedingLinkCount += tree.breastfeedingLinks.length;
      trees.add(tree);
    }
    if (personCount != manifest.personCount ||
        linkCount != manifest.linkCount ||
        unionCount != manifest.unionCount ||
        claimCount != manifest.claimCount ||
        (manifest.formatVersion >= 3 &&
            breastfeedingLinkCount != manifest.breastfeedingLinkCount)) {
      throw const BackupValidationException(
        BackupValidationKind.manifest,
        treeId: 'counts',
      );
    }

    // 4. Media sizes.
    final Map<String, Uint8List> media = <String, Uint8List>{};
    for (final String ref in manifest.mediaRefs) {
      final Uint8List mediaBytes = contents['media/$ref.bin']!;
      final int expectedSize = manifest.mediaSizes[ref]!;
      if (mediaBytes.length != expectedSize) {
        throw BackupValidationException(
          BackupValidationKind.manifest,
          treeId: ref,
        );
      }
      media[ref] = mediaBytes;
    }

    // 5. Forbidden-union gate without small-tree/deceased bypass.
    gate.validateTrees(trees);

    return BackupSnapshot(
      formatVersion: manifest.formatVersion,
      treeIds: List<String>.from(manifest.treeIds),
      treeNames: Map<String, String>.from(manifest.treeNames),
      trees: List<FamilyTree>.unmodifiable(trees),
      media: media,
      mediaSizes: Map<String, int>.from(manifest.mediaSizes),
      checksum: manifest.formatVersion >= 2 ? manifest.checksum : null,
    );
  }

  void _validateManifestFields(BackupManifest manifest) {
    BackupValidationException invalid(String field) =>
        BackupValidationException(BackupValidationKind.manifest, treeId: field);

    if (manifest.treeIds.length > limits.maxTrees) {
      throw const BackupLimitExceededException('trees');
    }
    if (manifest.mediaRefs.length > limits.maxMedia) {
      throw const BackupLimitExceededException('media');
    }
    final Set<String> treeIds = <String>{};
    for (final String id in manifest.treeIds) {
      if (!_isSafeSegment(id) || !treeIds.add(id)) {
        throw invalid('treeIds');
      }
    }
    if (manifest.treeNames.keys.length != treeIds.length ||
        !manifest.treeNames.keys.toSet().containsAll(treeIds) ||
        manifest.treeNames.values.any((String name) => name.trim().isEmpty)) {
      throw invalid('treeNames');
    }
    final Set<String> mediaRefs = <String>{};
    for (final String ref in manifest.mediaRefs) {
      if (!_safeMediaRef.hasMatch(ref) ||
          ref.contains('..') ||
          !mediaRefs.add(ref)) {
        throw invalid('mediaRefs');
      }
    }
    if (manifest.mediaSizes.keys.length != mediaRefs.length ||
        !manifest.mediaSizes.keys.toSet().containsAll(mediaRefs)) {
      throw invalid('mediaSizes');
    }
    for (final int size in manifest.mediaSizes.values) {
      if (size < 0 || size > limits.maxEntryBytes) {
        throw invalid('mediaSizes');
      }
    }
    if (manifest.personCount < 0 ||
        manifest.linkCount < 0 ||
        manifest.unionCount < 0 ||
        manifest.claimCount < 0 ||
        manifest.breastfeedingLinkCount < 0) {
      throw invalid('counts');
    }
  }

  static bool _isSafeSegment(String value) =>
      value.isNotEmpty &&
      value.length <= 200 &&
      !value.contains('..') &&
      !value.contains('/') &&
      !value.contains('\\') &&
      !value.codeUnits.any((int c) => c < 0x20 || c == 0x7f);
}

/// Iteratively checks JSON container nesting depth without recursion overflow.
class JsonDepthChecker {
  JsonDepthChecker(this.maxDepth);

  final int maxDepth;

  void check(Object? root) {
    final List<(Object?, int)> stack = <(Object?, int)>[(root, 1)];
    while (stack.isNotEmpty) {
      final (Object? value, int depth) = stack.removeLast();
      if (depth > maxDepth) {
        throw const BackupLimitExceededException('jsonDepth');
      }
      if (value is Map) {
        for (final Object? child in value.values) {
          stack.add((child, depth + 1));
        }
      } else if (value is List) {
        for (final Object? child in value) {
          stack.add((child, depth + 1));
        }
      }
    }
  }
}
