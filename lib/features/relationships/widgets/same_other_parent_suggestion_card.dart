import 'package:material_ui/material_ui.dart';

import '../../../application/family/add_person.dart';
import '../../../domain/family/parent_link.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';

/// Independent "same other parent" suggestion shown after a saved child.
///
/// The card itself is not a live region; the success banner announces the
/// combined saved/suggestion message once so screen readers do not hear two
/// announcements.
class SameOtherParentSuggestionCard extends StatelessWidget {
  const SameOtherParentSuggestionCard({
    super.key,
    required this.suggestion,
    required this.otherParentName,
    required this.onUse,
    required this.onDismiss,
    this.useFocusNode,
  });

  final AddSameOtherParentSuggestion suggestion;
  final String otherParentName;
  final VoidCallback onUse;
  final VoidCallback onDismiss;
  final FocusNode? useFocusNode;

  static String titleFor(
    AppLocalizations l10n,
    AddSameOtherParentSuggestion suggestion,
    String otherParentName,
  ) {
    final String role = suggestion.role == ParentRole.mother
        ? l10n.addSameOtherParentRoleMother
        : l10n.addSameOtherParentRoleFather;
    return l10n.addSameOtherParentTitle(role, otherParentName);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final bool isMother = suggestion.role == ParentRole.mother;
    final String title = titleFor(l10n, suggestion, otherParentName);
    return AppCard(
      key: const ValueKey<String>('add-same-other-parent-suggestion'),
      index: 2,
      margin: const EdgeInsets.only(bottom: 12),
      radius: 20,
      showDeco: false,
      padding: const EdgeInsets.all(12),
      child: Semantics(
        container: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              title,
              key: const ValueKey<String>('add-same-other-parent-title'),
              style: theme.textTheme.titleSmall?.copyWith(
                color: design.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.addSameOtherParentHint,
              style: theme.textTheme.bodySmall?.copyWith(color: design.slate),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                FilledButton.tonal(
                  key: ValueKey<String>(
                    'add-same-other-parent-use-'
                    '${suggestion.otherParentId.value}',
                  ),
                  focusNode: useFocusNode,
                  onPressed: onUse,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  child: Text(
                    isMother
                        ? l10n.addSameOtherParentUseMother
                        : l10n.addSameOtherParentUseFather,
                  ),
                ),
                OutlinedButton(
                  key: const ValueKey<String>('add-same-other-parent-dismiss'),
                  onPressed: onDismiss,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  child: Text(
                    isMother
                        ? l10n.addSameOtherParentDismissMother
                        : l10n.addSameOtherParentDismissFather,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
