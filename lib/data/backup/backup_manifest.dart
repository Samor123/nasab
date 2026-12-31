import 'dart:convert';

/// Describes the contents of a portable backup archive.
class BackupManifest {
  const BackupManifest({
    required this.formatVersion,
    required this.createdAtIso,
    required this.appVersion,
    required this.treeIds,
    required this.treeNames,
    required this.mediaRefs,
    required this.mediaSizes,
    required this.personCount,
    required this.linkCount,
    required this.unionCount,
    required this.claimCount,
    this.breastfeedingLinkCount = 0,
    this.checksum,
  });

  /// Bump whenever the archive layout or serialization changes.
  static const int currentFormatVersion = 3;

  final int formatVersion;
  final String createdAtIso;
  final String appVersion;
  final List<String> treeIds;
  final Map<String, String> treeNames;
  final List<String> mediaRefs;
  final Map<String, int> mediaSizes;
  final int personCount;
  final int linkCount;
  final int unionCount;
  final int claimCount;
  final int breastfeedingLinkCount;
  final String? checksum;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'formatVersion': formatVersion,
    'createdAt': createdAtIso,
    'appVersion': appVersion,
    'treeIds': treeIds,
    'treeNames': treeNames,
    'mediaRefs': mediaRefs,
    'mediaSizes': mediaSizes,
    'personCount': personCount,
    'linkCount': linkCount,
    'unionCount': unionCount,
    'claimCount': claimCount,
    'breastfeedingLinkCount': breastfeedingLinkCount,
    if (checksum != null) 'checksum': checksum,
  };

  factory BackupManifest.fromJson(Map<String, dynamic> json) => BackupManifest(
    formatVersion: json['formatVersion'] as int,
    createdAtIso: json['createdAt'] as String,
    appVersion: json['appVersion'] as String,
    treeIds: (json['treeIds'] as List<dynamic>).cast<String>(),
    treeNames: (json['treeNames'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, v as String),
    ),
    mediaRefs: (json['mediaRefs'] as List<dynamic>).cast<String>(),
    mediaSizes: (json['mediaSizes'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, v as int),
    ),
    personCount: json['personCount'] as int,
    linkCount: json['linkCount'] as int,
    unionCount: json['unionCount'] as int,
    claimCount: json['claimCount'] as int,
    breastfeedingLinkCount: json['breastfeedingLinkCount'] as int? ?? 0,
    checksum: json['checksum'] as String?,
  );

  String encode() => jsonEncode(toJson());

  static BackupManifest decode(String source) =>
      BackupManifest.fromJson(jsonDecode(source) as Map<String, dynamic>);
}
