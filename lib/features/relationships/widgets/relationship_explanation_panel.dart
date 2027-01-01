import 'package:material_ui/material_ui.dart';

import '../../../application/perspective/relation_explanation.dart';
import '../../../domain/family/person.dart';
import '../../../domain/kinship/relation_code.dart';
import '../../../domain/kinship/relation_meaning.dart';
import '../../../domain/kinship/resolution/relation_explainer.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../../../shared/formatters/kinship_explanation_formatter.dart';
import '../../../shared/formatters/kinship_label.dart';

/// Localized "how are we related?" panel listing every relation meaning and
/// every independent path between the current center and one target person.
///
/// The panel only formats domain explanations through the shared formatters;
/// it never derives a relation. Tapping a path selects it for highlighting,
/// while the close button dismisses the panel without changing the center.
/// A declaration-only evidence shows its explicit notice instead of an
/// invented path, and undetermined/incomplete results keep their fallback
/// wording.
class RelationshipExplanationPanel extends StatelessWidget {
  const RelationshipExplanationPanel({super.key, required this.data});

  final RelationExplanationViewData data;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final KinshipLabelFormatter labels = KinshipLabelFormatter(localizations);
    final KinshipExplanationFormatter explanations =
        KinshipExplanationFormatter(localizations);
    final Person? target = data.tree.personById(data.targetId);
    final Person? center = data.tree.personById(data.centerId);
    final String targetName = target?.displayName ?? data.targetId.value;
    final String centerName = center?.displayName ?? data.centerId.value;
    final List<Widget> relationRows = <Widget>[];
    int explanationIndex = 0;
    bool usedSiblingReasonKey = false;
    bool usedClaimNoticeKey = false;
    for (final RelationMeaning meaning in data.resolution.meanings) {
      if (!meaning.isProven) {
        final String fallback = meaning.code == RelationCode.searchIncomplete
            ? localizations.relationSearchIncomplete
            : localizations.relationUndetermined;
        relationRows.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Text(
              fallback,
              key: ValueKey<String>(
                'relation-explanation-fallback-${meaning.code.code}',
              ),
              style: theme.textTheme.bodyMedium?.copyWith(color: design.slate),
            ),
          ),
        );
        continue;
      }
      relationRows.add(
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            labels.labelForMeaning(meaning, tree: data.tree),
            key: ValueKey<String>(
              'relation-explanation-meaning-${meaning.code.code}',
            ),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: design.ink,
            ),
          ),
        ),
      );
      for (
        int evidenceIndex = 0;
        evidenceIndex < meaning.evidenceCount;
        evidenceIndex++
      ) {
        final int index = explanationIndex++;
        if (index >= data.resolution.explanations.length) {
          break;
        }
        final bool selected = index == data.selectedExplanationIndex;
        final RelationExplanation explanation =
            data.resolution.explanations[index];
        final String sentence = explanation.isClaimOnly
            ? localizations.relationDeclaredOnlyNotice
            : explanations.describe(explanation, data.tree);
        final String? siblingReason = explanation.isClaimOnly
            ? explanations.unspecifiedSiblingTypeReason(meaning)
            : null;
        final Key? siblingReasonKey = siblingReason == null
            ? null
            : usedSiblingReasonKey
            ? ValueKey<String>('relation-explanation-sibling-reason-$index')
            : const ValueKey<String>('relation-explanation-sibling-reason');
        if (siblingReason != null) {
          usedSiblingReasonKey = true;
        }
        final bool isClaimDerived = explanation.isClaimDerived;
        final Key? claimNoticeKey = !isClaimDerived
            ? null
            : usedClaimNoticeKey
            ? ValueKey<String>('relation-explanation-claim-notice-$index')
            : const ValueKey<String>('relation-explanation-claim-notice');
        if (isClaimDerived) {
          usedClaimNoticeKey = true;
        }
        relationRows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Semantics(
              button: true,
              selected: selected,
              child: Material(
                color: selected
                    ? design.semanticIndigoFill
                    : design.semanticNeutralFill,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: selected
                      ? BorderSide(
                          color: design.semanticIndigoBorder,
                          width: 1.6,
                        )
                      : BorderSide(
                          color: design.semanticNeutralBorder,
                          width: 1,
                        ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey<String>('relation-explanation-path-$index'),
                  onTap: () => data.onSelectExplanation(index),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(
                              selected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18,
                              color: selected
                                  ? design.semanticIndigoBorder
                                  : design.slate,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  sentence,
                                  key: ValueKey<String>(
                                    'relation-explanation-sentence-$index',
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: design.ink,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                                if (siblingReason != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      siblingReason,
                                      key: siblingReasonKey,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: design.slate),
                                    ),
                                  ),
                                if (claimNoticeKey != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      localizations.relationClaimDerivedNotice,
                                      key: claimNoticeKey,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: design.slate),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }
    if (!data.resolution.isComplete &&
        data.resolution.provenRelationCount > 0) {
      relationRows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            localizations.relationSearchIncomplete,
            key: const ValueKey<String>('relation-explanation-incomplete'),
            style: theme.textTheme.bodySmall?.copyWith(color: design.slate),
          ),
        ),
      );
    }
    if (relationRows.isEmpty) {
      relationRows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            localizations.relationUndetermined,
            key: const ValueKey<String>('relation-explanation-empty'),
            style: theme.textTheme.bodyMedium?.copyWith(color: design.slate),
          ),
        ),
      );
    }

    return Material(
      key: const ValueKey<String>('relation-explanation-panel'),
      color: design.semanticNeutralFill,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: design.semanticNeutralBorder, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      localizations.relationExplanationTitle,
                      key: const ValueKey<String>('relation-explanation-title'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey<String>('relation-explanation-close'),
                  tooltip: localizations.relationExplanationClose,
                  onPressed: data.onClose,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              localizations.relationExplanationSubtitle(targetName, centerName),
              key: const ValueKey<String>('relation-explanation-subtitle'),
              style: theme.textTheme.bodySmall?.copyWith(color: design.slate),
            ),
            const SizedBox(height: 4),
            ...relationRows,
          ],
        ),
      ),
    );
  }
}
