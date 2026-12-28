import 'package:flutter/foundation.dart';

import '../../../application/export/export_snapshot.dart';
import '../../../application/export/redact_tree.dart';
import '../../../domain/family/family_tree.dart';

/// Coordinates the preparation and preview of a privacy-safe tree image.
class ExportController extends ChangeNotifier {
  ExportController({
    required this._tree,
    this._policy = ExportRedactionPolicy.standard,
    this._title,
    this._fileName,
  }) {
    _prepare();
  }

  FamilyTree _tree;
  ExportRedactionPolicy _policy;
  final String? _title;
  final String? _fileName;
  ExportSnapshot? _snapshot;
  bool _isPreparing = false;

  FamilyTree get tree => _tree;
  ExportRedactionPolicy get policy => _policy;
  ExportSnapshot? get snapshot => _snapshot;
  bool get isPreparing => _isPreparing;
  bool get hasPreview => _snapshot?.previewBytes != null;

  void updateTree(FamilyTree tree) {
    _tree = tree;
    _prepare();
  }

  void setPolicy(ExportRedactionPolicy policy) {
    _policy = policy;
    _prepare();
  }

  void setPreviewBytes(List<int> bytes) {
    final ExportSnapshot? current = _snapshot;
    if (current == null) return;
    _snapshot = current.withPreview(Uint8List.fromList(bytes));
    notifyListeners();
  }

  void _prepare() {
    _isPreparing = true;
    notifyListeners();
    _snapshot = ExportSnapshot.create(
      tree: _tree,
      policy: _policy,
      title: _title,
      fileName: _fileName,
    );
    _isPreparing = false;
    notifyListeners();
  }
}
