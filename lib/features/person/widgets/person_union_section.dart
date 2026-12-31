import 'package:material_ui/material_ui.dart';

import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../domain/family/union_period.dart';
import '../../../domain/validation/graph_validator.dart';
import '../../../domain/validation/mahram_gate.dart';
import '../../../l10n/app_localizations.dart';

/// Minimal union-consummation editor shown in the person profile.
///
/// It only toggles the consummation fact (and the contracted/current pair when
/// needed); full F11 union management and F12 date editing stay out of scope.
class PersonUnionSection extends StatefulWidget {
  const PersonUnionSection({
    super.key,
    required this.tree,
    required this.personId,
    required this.onTreeChanged,
  });

  final FamilyTree tree;
  final PersonId personId;
  final ValueChanged<FamilyTree> onTreeChanged;

  @override
  State<PersonUnionSection> createState() => _PersonUnionSectionState();
}

class _PersonUnionSectionState extends State<PersonUnionSection> {
  String? _error;

  String _stateLabel(AppLocalizations l10n, UnionState state) {
    return switch (state) {
      UnionState.current => l10n.unionStateCurrent,
      UnionState.contracted => l10n.unionStateContracted,
      UnionState.revocablyDivorced => l10n.unionStateRevocablyDivorced,
      UnionState.irrevocablyDivorced => l10n.unionStateIrrevocablyDivorced,
      UnionState.waitingPeriod => l10n.unionStateWaitingPeriod,
      UnionState.widowed => l10n.unionStateWidowed,
      UnionState.unknown => l10n.unionStateUnknown,
    };
  }

  String _reasonLabel(AppLocalizations l10n, UnionForbiddenReason? reason) {
    return switch (reason) {
      UnionForbiddenReason.consummationStateConflict =>
        l10n.addErrorForbiddenConsummationState,
      UnionForbiddenReason.lineageAscendant =>
        l10n.addErrorForbiddenNasabAncestry,
      UnionForbiddenReason.lineageSiblings =>
        l10n.addErrorForbiddenNasabSiblings,
      UnionForbiddenReason.lineageUncleAunt =>
        l10n.addErrorForbiddenNasabUnclesAunts,
      UnionForbiddenReason.lineageNephewNiece =>
        l10n.addErrorForbiddenNasabNephewsNieces,
      UnionForbiddenReason.breastfeedingKinship =>
        l10n.addErrorForbiddenBreastfeeding,
      UnionForbiddenReason.spouseAscendant =>
        l10n.addErrorForbiddenAffinitySpouseAscendant,
      UnionForbiddenReason.stepdaughter =>
        l10n.addErrorForbiddenAffinityStepdaughter,
      UnionForbiddenReason.mothersHusband =>
        l10n.addErrorForbiddenAffinityMothersHusband,
      UnionForbiddenReason.sonsWife => l10n.addErrorForbiddenAffinitySonsWife,
      UnionForbiddenReason.stepson => l10n.addErrorForbiddenAffinityStepson,
      UnionForbiddenReason.fathersWife =>
        l10n.addErrorForbiddenAffinityFathersWife,
      UnionForbiddenReason.daughtersHusband =>
        l10n.addErrorForbiddenAffinityDaughtersHusband,
      UnionForbiddenReason.twoSisters => l10n.addErrorForbiddenTwoSisters,
      UnionForbiddenReason.womanAndAunt => l10n.addErrorForbiddenAuntNiece,
      UnionForbiddenReason.fifthWife => l10n.addErrorForbiddenFifthWife,
      UnionForbiddenReason.womanSecondUnion =>
        l10n.addErrorForbiddenWomanSecondUnion,
      UnionForbiddenReason.iddah => l10n.addErrorForbiddenIddah,
      UnionForbiddenReason.unionBeforeBirth =>
        l10n.addErrorForbiddenUnionBeforeBirth,
      UnionForbiddenReason.unionAfterDeath =>
        l10n.addErrorForbiddenUnionAfterDeath,
      UnionForbiddenReason.unionEndBeforeBirth =>
        l10n.addErrorForbiddenUnionEndBeforeBirth,
      UnionForbiddenReason.unionEndAfterDeath =>
        l10n.addErrorForbiddenUnionEndAfterDeath,
      UnionForbiddenReason.temporalUnknown =>
        l10n.addErrorForbiddenUnknownTemporal,
      UnionForbiddenReason.claimContradiction || null => l10n.personUnionError,
    };
  }

  void _toggle(UnionPeriod union, bool consummated) {
    final UnionState nextState = consummated
        ? (union.state == UnionState.contracted
              ? UnionState.current
              : union.state)
        : (union.state == UnionState.current
              ? UnionState.contracted
              : union.state);
    final FamilyTreeChange change = widget.tree.tryUpdateUnion(
      union.copyWith(
        state: nextState,
        consummation: consummated
            ? ConsummationStatus.consummated
            : ConsummationStatus.notConsummated,
      ),
    );
    switch (change) {
      case FamilyTreeChanged(:final FamilyTree tree):
        setState(() {
          _error = null;
        });
        widget.onTreeChanged(tree);
      case FamilyTreeRejected(:final List<GraphIssue> issues):
        final AppLocalizations l10n = AppLocalizations.of(context);
        final GraphIssue? first = issues.isEmpty ? null : issues.first;
        setState(() {
          _error = first == null
              ? l10n.personUnionError
              : first.code == GraphIssueCode.parentSexMismatch
              ? l10n.addErrorParentSexMismatch
              : _reasonLabel(l10n, first.reason);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final List<UnionPeriod> unions = widget.tree.unionsOf(widget.personId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            l10n.personUnionsSection,
            key: const ValueKey<String>('person-profile-unions-section'),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        for (final UnionPeriod union in unions)
          Builder(
            builder: (BuildContext context) {
              final PersonId? partnerId = union.partnerOf(widget.personId);
              final String partnerName = partnerId == null
                  ? ''
                  : widget.tree.personById(partnerId)?.displayName ??
                        partnerId.value;
              return CheckboxListTile(
                key: ValueKey<String>(
                  'person-union-consummated-${union.id.value}',
                ),
                value: union.isConsummatedForMahram,
                onChanged: (bool? value) => _toggle(union, value ?? false),
                title: Text(l10n.personUnionConsummated),
                subtitle: Text(
                  '$partnerName — ${_stateLabel(l10n, union.state)}',
                ),
                controlAffinity: ListTileControlAffinity.leading,
              );
            },
          ),
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              key: const ValueKey<String>('person-union-error'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}
