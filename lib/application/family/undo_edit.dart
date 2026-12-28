/// Generic undo/redo history for immutable edits.
///
/// The history stores snapshots of an immutable value (typically a
/// [FamilyTree]) and never mutates them. [push] records the state that should
/// be restored by the next [undo]; [undo] returns that state and moves it to
/// the redo stack; [redo] moves it back. Clearing happens automatically when a
/// new edit is pushed after an undo, matching the usual linear history model.
class UndoEdit<T> {
  UndoEdit({this.limit = 100});

  final int limit;

  final List<T> _undo = <T>[];
  final List<T> _redo = <T>[];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  int get undoCount => _undo.length;
  int get redoCount => _redo.length;

  /// Records [value] as the state to restore on the next [undo].
  ///
  /// Any pending redo entries are discarded because a new edit breaks the
  /// linear chain. The oldest entries are dropped when [limit] is exceeded.
  void push(T value) {
    _redo.clear();
    _undo.add(value);
    if (_undo.length > limit) {
      _undo.removeAt(0);
    }
  }

  /// Returns the previous state, or `null` when nothing can be undone.
  T? undo() {
    if (_undo.isEmpty) {
      return null;
    }
    final T value = _undo.removeLast();
    _redo.add(value);
    return value;
  }

  /// Returns the state that was undone, or `null` when nothing can be redone.
  T? redo() {
    if (_redo.isEmpty) {
      return null;
    }
    final T value = _redo.removeLast();
    _undo.add(value);
    return value;
  }

  /// Discards all recorded history.
  void clear() {
    _undo.clear();
    _redo.clear();
  }
}

/// Backwards-friendly aliases for the same history type.
typedef UndoHistory<T> = UndoEdit<T>;
typedef UndoStack<T> = UndoEdit<T>;
