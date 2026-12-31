import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../state/trees_controller.dart';
import 'tree_name_form.dart';

/// Dialog that creates a local tree from a single name field.
class NewTreeDialog extends StatelessWidget {
  const NewTreeDialog({super.key, required this.controller});

  final LocalTreesController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);

    return AppDialogShell(
      key: const ValueKey<String>('new-tree-dialog'),
      title: localizations.treesNewDialogTitle,
      scrollable: true,
      content: TreeNameForm(
        fieldKey: const ValueKey<String>('new-tree-name-field'),
        submitKey: const ValueKey<String>('new-tree-confirm'),
        submitLabel: localizations.treesDialogCreate,
        onSubmit: (String name) {
          controller.createTree(name);
          Navigator.of(context).pop();
        },
      ),
      actions: <Widget>[
        TextButton(
          key: const ValueKey<String>('new-tree-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(localizations.treesDialogCancel),
        ),
      ],
    );
  }
}
