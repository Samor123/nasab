import '../../domain/family/claim.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';

/// Normalizes a display name for tolerant people search without changing it.
///
/// The display name itself is always kept exactly as entered. Only the search
/// key is normalized: Arabic diacritics, Quranic marks, tatweel and zero-width
/// joiners are dropped, whitespace is collapsed, common Arabic/Persian letter
/// variants are unified (alef forms, yeh forms, kaf, ta marbuta, hamza carriers)
/// and Latin letters are lower-cased.
String normalizePersonSearchText(String input) {
  final StringBuffer out = StringBuffer();
  bool pendingSpace = false;
  for (final int rune in input.runes) {
    if (_isDroppedMark(rune)) {
      continue;
    }
    final String char = String.fromCharCode(rune);
    if (char.trim().isEmpty) {
      if (out.isNotEmpty) {
        pendingSpace = true;
      }
      continue;
    }
    if (pendingSpace) {
      out.write(' ');
      pendingSpace = false;
    }
    out.writeCharCode(_unifyRune(rune));
  }
  final String normalized = out.toString().toLowerCase();
  if (normalized.isEmpty) {
    return input.trim().toLowerCase();
  }
  return normalized;
}

bool _isDroppedMark(int rune) {
  if (rune == 0x0640 || rune == 0x200C || rune == 0x200D) {
    return true;
  }
  // Harakat, superscript alef and Quranic annotation marks.
  return (rune >= 0x064B && rune <= 0x065F) ||
      rune == 0x0670 ||
      (rune >= 0x06D6 && rune <= 0x06DC) ||
      (rune >= 0x06DF && rune <= 0x06E4) ||
      (rune >= 0x06E7 && rune <= 0x06E8) ||
      (rune >= 0x06EA && rune <= 0x06ED);
}

int _unifyRune(int rune) {
  switch (rune) {
    case 0x0622: // آ
    case 0x0623: // أ
    case 0x0625: // إ
    case 0x0671: // ٱ
      return 0x0627; // ا
    case 0x0649: // ى
    case 0x06CC: // ی
    case 0x0626: // ئ
      return 0x064A; // ي
    case 0x0624: // ؤ
      return 0x0648; // و
    case 0x0629: // ة
      return 0x0647; // ه
    case 0x06A9: // ک
      return 0x0643; // ك
    case 0x06BE: // ھ
      return 0x0647; // ه
    default:
      return rune;
  }
}

/// One person row of the people directory with disambiguation evidence.
///
/// Every field is derived from explicit tree data only: parent names come from
/// confirmed parent links, duplicate warnings come from recorded duplicate
/// suspicions, and separation comes from explicit parent links and unions.
/// Nothing is inferred from a name and no records are merged.
class PeopleEntry {
  PeopleEntry({
    required this.person,
    required this.normalizedName,
    required this.isSeparated,
    required Iterable<PersonId> similarNamePeerIds,
    required Iterable<PersonId> suspectedDuplicateIds,
    required Iterable<PersonId> conflictingClaimPeerIds,
    required Iterable<String> fatherNames,
    required Iterable<String> motherNames,
  }) : similarNamePeerIds = List<PersonId>.unmodifiable(similarNamePeerIds),
       suspectedDuplicateIds = List<PersonId>.unmodifiable(
         suspectedDuplicateIds,
       ),
       conflictingClaimPeerIds = List<PersonId>.unmodifiable(
         conflictingClaimPeerIds,
       ),
       fatherNames = List<String>.unmodifiable(fatherNames),
       motherNames = List<String>.unmodifiable(motherNames);

  final Person person;
  final String normalizedName;

  /// Whether the person is outside the component of the tree anchor.
  final bool isSeparated;

  /// Other distinct people whose normalized display name equals this one.
  final List<PersonId> similarNamePeerIds;

  /// Other people connected by a recorded duplicate suspicion (never merged).
  final List<PersonId> suspectedDuplicateIds;

  /// Other people connected to this person by a claim currently under review
  /// (a conflict). No relation is derived from such a claim and nothing is
  /// merged.
  final List<PersonId> conflictingClaimPeerIds;

  /// Distinct names of confirmed fathers, in recorded link order.
  final List<String> fatherNames;

  /// Distinct names of confirmed mothers, in recorded link order.
  final List<String> motherNames;

  bool get hasSimilarName => similarNamePeerIds.isNotEmpty;

  bool get hasSuspectedDuplicate => suspectedDuplicateIds.isNotEmpty;

  bool get hasClaimConflict => conflictingClaimPeerIds.isNotEmpty;

  bool matchesNormalizedQuery(String normalizedQuery) {
    if (normalizedQuery.isEmpty) {
      return true;
    }
    for (final String token in normalizedQuery.split(' ')) {
      if (token.isNotEmpty && !normalizedName.contains(token)) {
        return false;
      }
    }
    return true;
  }
}

/// Immutable directory of all people in one family tree for listing and search.
///
/// The directory counts people by identity, not by drawn card occurrences, and
/// keeps people searchable even when they are isolated, separated from the main
/// component or hidden inside a collapsed branch. Separation is computed over
/// explicit parent links (all statuses) and union records; a claim alone does
/// not join two records into one connected component. The anchor is the
/// requested [anchorId] when present, otherwise the tree owner, otherwise the
/// largest component with ties resolved by the earliest person in tree order.
class PeopleDirectory {
  PeopleDirectory._(this.entries, this.anchorPersonId, this._byId);

  factory PeopleDirectory.fromTree(FamilyTree tree, {PersonId? anchorId}) {
    final Map<PersonId, List<PersonId>> adjacency = <PersonId, List<PersonId>>{
      for (final Person person in tree.people) person.id: <PersonId>[],
    };
    void connect(PersonId first, PersonId second) {
      if (first == second) {
        return;
      }
      final List<PersonId>? firstNeighbours = adjacency[first];
      final List<PersonId>? secondNeighbours = adjacency[second];
      if (firstNeighbours == null || secondNeighbours == null) {
        return;
      }
      firstNeighbours.add(second);
      secondNeighbours.add(first);
    }

    for (final ParentLink link in tree.parentLinks) {
      connect(link.parentId, link.childId);
    }
    for (final union in tree.unions) {
      connect(union.personAId, union.personBId);
    }

    PersonId? anchor;
    if (anchorId != null && tree.hasPerson(anchorId)) {
      anchor = anchorId;
    } else if (tree.ownerId != null && tree.hasPerson(tree.ownerId!)) {
      anchor = tree.ownerId;
    } else if (tree.people.isNotEmpty) {
      int bestSize = -1;
      for (final Person person in tree.people) {
        final Set<PersonId> component = _componentOf(adjacency, person.id);
        if (component.length > bestSize) {
          bestSize = component.length;
          anchor = person.id;
        }
      }
    }

    final Set<PersonId> connected = anchor == null
        ? const <PersonId>{}
        : _componentOf(adjacency, anchor);

    final Map<String, List<PersonId>> namesByNormalized =
        <String, List<PersonId>>{};
    final Map<PersonId, String> normalizedNames = <PersonId, String>{};
    for (final Person person in tree.people) {
      final String normalized = normalizePersonSearchText(person.displayName);
      normalizedNames[person.id] = normalized;
      namesByNormalized
          .putIfAbsent(normalized, () => <PersonId>[])
          .add(person.id);
    }

    final Map<PersonId, List<String>> fatherNames = <PersonId, List<String>>{};
    final Map<PersonId, List<String>> motherNames = <PersonId, List<String>>{};
    for (final ParentLink link in tree.parentLinks) {
      if (link.status != ParentLinkStatus.confirmed) {
        continue;
      }
      final Person? parent = tree.personById(link.parentId);
      if (parent == null) {
        continue;
      }
      final Map<PersonId, List<String>> target = link.role == ParentRole.father
          ? fatherNames
          : motherNames;
      final List<String> names = target.putIfAbsent(
        link.childId,
        () => <String>[],
      );
      if (!names.contains(parent.displayName)) {
        names.add(parent.displayName);
      }
    }

    final List<PeopleEntry> built = <PeopleEntry>[];
    final Map<PersonId, PeopleEntry> byId = <PersonId, PeopleEntry>{};
    for (final Person person in tree.people) {
      final String normalized = normalizedNames[person.id]!;
      final List<PersonId> similarPeers = <PersonId>[
        for (final PersonId peerId
            in namesByNormalized[normalized] ?? const <PersonId>[])
          if (peerId != person.id) peerId,
      ];
      final List<PersonId> duplicatePeers = <PersonId>[];
      for (final suspicion in tree.duplicateSuspicions) {
        if (!suspicion.involves(person.id)) {
          continue;
        }
        final PersonId? other = suspicion.otherPersonOf(person.id);
        if (other != null &&
            other != person.id &&
            tree.hasPerson(other) &&
            !duplicatePeers.contains(other)) {
          duplicatePeers.add(other);
        }
      }
      final List<PersonId> claimConflictPeers = <PersonId>[];
      for (final claim in tree.claims) {
        if (claim.status != ClaimStatus.underReview) {
          continue;
        }
        PersonId? other;
        if (claim.subjectId == person.id) {
          other = claim.relativeId;
        } else if (claim.relativeId == person.id) {
          other = claim.subjectId;
        }
        if (other != null &&
            other != person.id &&
            tree.hasPerson(other) &&
            !claimConflictPeers.contains(other)) {
          claimConflictPeers.add(other);
        }
      }
      final PeopleEntry entry = PeopleEntry(
        person: person,
        normalizedName: normalized,
        isSeparated: anchor != null && !connected.contains(person.id),
        similarNamePeerIds: similarPeers,
        suspectedDuplicateIds: duplicatePeers,
        conflictingClaimPeerIds: claimConflictPeers,
        fatherNames: fatherNames[person.id] ?? const <String>[],
        motherNames: motherNames[person.id] ?? const <String>[],
      );
      built.add(entry);
      byId[person.id] = entry;
    }
    return PeopleDirectory._(
      List<PeopleEntry>.unmodifiable(built),
      anchor,
      Map<PersonId, PeopleEntry>.unmodifiable(byId),
    );
  }

  /// All entries in tree person order.
  final List<PeopleEntry> entries;

  /// Person used as the connectivity anchor, or `null` for an empty tree.
  final PersonId? anchorPersonId;

  final Map<PersonId, PeopleEntry> _byId;

  int get totalCount => entries.length;

  int get separatedCount {
    int count = 0;
    for (final PeopleEntry entry in entries) {
      if (entry.isSeparated) {
        count++;
      }
    }
    return count;
  }

  PeopleEntry? entryById(PersonId personId) => _byId[personId];

  /// Entries whose display name contains every token of [query].
  ///
  /// A blank or mark-only query returns every entry in tree order. Matching is
  /// tolerant through [normalizePersonSearchText] and never mutates the tree.
  List<PeopleEntry> search(String query) {
    final String normalizedQuery = normalizePersonSearchText(query);
    if (normalizedQuery.isEmpty) {
      return entries;
    }
    return List<PeopleEntry>.unmodifiable(
      entries.where(
        (PeopleEntry entry) => entry.matchesNormalizedQuery(normalizedQuery),
      ),
    );
  }

  static Set<PersonId> _componentOf(
    Map<PersonId, List<PersonId>> adjacency,
    PersonId start,
  ) {
    final Set<PersonId> visited = <PersonId>{start};
    final List<PersonId> queue = <PersonId>[start];
    while (queue.isNotEmpty) {
      final PersonId current = queue.removeLast();
      for (final PersonId next in adjacency[current] ?? const <PersonId>[]) {
        if (visited.add(next)) {
          queue.add(next);
        }
      }
    }
    return visited;
  }
}
