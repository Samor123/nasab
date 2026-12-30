import 'package:material_ui/material_ui.dart';

import '../../../application/family/add_relative.dart';
import '../../../domain/family/person.dart';
import '../../../l10n/app_localizations.dart';

/// Child shortcuts shown in the success banner after saving a spouse.
class SpouseShortcutButtons extends StatelessWidget {
  const SpouseShortcutButtons({
    super.key,
    required this.spouseId,
    required this.spouseName,
    required this.onAddChild,
    this.sonFocusNode,
  });

  final PersonId spouseId;
  final String spouseName;
  final ValueChanged<AddRelativeKind> onAddChild;
  final FocusNode? sonFocusNode;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          FilledButton.tonal(
            key: ValueKey<String>('add-spouse-shortcut-son-${spouseId.value}'),
            focusNode: sonFocusNode,
            onPressed: () => onAddChild(AddRelativeKind.son),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(l10n.addSpouseShortcutSon(spouseName)),
          ),
          FilledButton.tonal(
            key: ValueKey<String>(
              'add-spouse-shortcut-daughter-${spouseId.value}',
            ),
            onPressed: () => onAddChild(AddRelativeKind.daughter),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(l10n.addSpouseShortcutDaughter(spouseName)),
          ),
        ],
      ),
    );
  }
}
