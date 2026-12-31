import 'dart:async';

import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/ports/family_repository.dart';

/// In-memory repository with optional gates and failure injection.
class FakeFamilyRepository implements FamilyRepository {
  FakeFamilyRepository({
    List<FamilyTree> initialTrees = const <FamilyTree>[],
  }) : _stored = <FamilyTreeId, FamilyTree>{
         for (final FamilyTree tree in initialTrees) tree.id: tree,
       };

  final Map<FamilyTreeId, FamilyTree> _stored;
  final List<String> events = <String>[];
  final List<FamilyTree> savedSnapshots = <FamilyTree>[];
  int activeSaves = 0;
  int maxConcurrentSaves = 0;

  bool failSaves = false;
  bool failDeletes = false;
  bool failList = false;
  Object? loadNullIdFor; // when set to a FamilyTreeId string, returns null
  Future<void> Function(FamilyTree tree)? onSave;
  Future<void> Function(FamilyTreeId id)? onDelete;
  Future<List<FamilyTreeId>> Function()? onList;

  int get saveCount => savedSnapshots.length;

  @override
  Future<List<FamilyTreeId>> listTreeIds() async {
    events.add('list');
    if (failList) {
      throw StateError('list failed');
    }
    final Future<List<FamilyTreeId>> Function()? hook = onList;
    if (hook != null) {
      return hook();
    }
    return _stored.keys.toList();
  }

  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async {
    events.add('load:${id.value}');
    if (loadNullIdFor == id.value) {
      return null;
    }
    return _stored[id];
  }

  @override
  Future<void> saveTree(FamilyTree tree) async {
    events.add('save:${tree.id.value}:${tree.name}');
    activeSaves += 1;
    if (activeSaves > maxConcurrentSaves) {
      maxConcurrentSaves = activeSaves;
    }
    try {
      final Future<void> Function(FamilyTree)? hook = onSave;
      if (hook != null) {
        await hook(tree);
      }
      if (failSaves) {
        throw StateError('save failed');
      }
      _stored[tree.id] = tree;
      savedSnapshots.add(tree);
    } finally {
      activeSaves -= 1;
    }
  }

  @override
  Future<void> deleteTree(FamilyTreeId id) async {
    events.add('delete:${id.value}');
    final Future<void> Function(FamilyTreeId)? hook = onDelete;
    if (hook != null) {
      await hook(id);
    }
    if (failDeletes) {
      throw StateError('delete failed');
    }
    _stored.remove(id);
  }
}
