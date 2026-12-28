import 'package:material_ui/material_ui.dart';

import '../../../application/family/people_directory.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';

/// Search and list state for one active family tree's people directory.
///
/// The controller owns only the transient search query and the immutable
/// [PeopleDirectory] derived from the tree. It never edits the tree, never
/// merges people with similar names and keeps separated or isolated people in
/// the list. Changing the query or replacing the view inputs notifies
/// listeners once; identical updates are ignored.
class PeopleController extends ChangeNotifier {
  PeopleController({required FamilyTree tree, PersonId? anchorId}) {
    _tree = tree;
    _anchorId = anchorId;
    _rebuild();
  }

  late FamilyTree _tree;
  PersonId? _anchorId;
  String _query = '';
  late PeopleDirectory _directory;
  late List<PeopleEntry> _results;
  bool _disposed = false;

  FamilyTree get tree => _tree;

  PersonId? get anchorId => _anchorId;

  String get query => _query;

  /// Whether the query contains any searchable character.
  bool get hasQuery => normalizePersonSearchText(_query).isNotEmpty;

  /// Directory for every person in the tree regardless of the current query.
  PeopleDirectory get directory => _directory;

  /// Entries matching the current query in tree order.
  List<PeopleEntry> get results => _results;

  int get totalCount => _directory.totalCount;

  int get separatedCount => _directory.separatedCount;

  /// Replaces the query and recomputes the visible entries.
  void setQuery(String value) {
    if (value == _query) {
      return;
    }
    _query = value;
    _results = _directory.search(_query);
    _notify();
  }

  /// Applies a new tree snapshot and optional connectivity anchor.
  void updateView({required FamilyTree tree, PersonId? anchorId}) {
    if (identical(tree, _tree) && anchorId == _anchorId) {
      return;
    }
    _tree = tree;
    _anchorId = anchorId;
    _rebuild();
    _notify();
  }

  void _rebuild() {
    _directory = PeopleDirectory.fromTree(_tree, anchorId: _anchorId);
    _results = _directory.search(_query);
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
