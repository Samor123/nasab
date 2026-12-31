import 'package:material_ui/material_ui.dart';

import '../../../application/perspective/perspective_snapshot.dart';
import '../../../domain/family/person.dart';
import '../../../domain/kinship/kinship_engine.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../../../shared/formatters/kinship_label.dart';
import '../state/tree_controller.dart';

/// Modal picker that chooses which non-center person to explain (U05, F14).
///
/// It shows every non-center person available in the snapshot once, ordered
/// deterministically by normalized display name then person id. Selecting a
/// row opens the explanation against the exact snapshot the picker was opened
/// with, without changing the center or layout, then closes the picker. When
/// the center or tree changes while the picker is open, or the snapshot goes
/// stale/pending, the picker closes itself and never opens an old explanation.
class ExplainTargetPicker extends StatefulWidget {
  const ExplainTargetPicker({
    super.key,
    required this.controller,
    required this.snapshot,
  });

  final TreeController controller;
  final PerspectiveSnapshot snapshot;

  @override
  State<ExplainTargetPicker> createState() => _ExplainTargetPickerState();
}

class _ExplainTargetPickerState extends State<ExplainTargetPicker> {
  bool _closeScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant ExplainTargetPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      widget.controller.addListener(_handleControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    super.dispose();
  }

  bool get _isStale {
    final TreeController controller = widget.controller;
    return controller.isPending ||
        !identical(controller.snapshot, widget.snapshot) ||
        controller.centerId != widget.snapshot.centerId;
  }

  void _handleControllerChanged() {
    if (!mounted) {
      return;
    }
    if (_isStale) {
      _schedulePop();
    } else {
      setState(() {});
    }
  }

  void _schedulePop() {
    if (_closeScheduled) {
      return;
    }
    _closeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final ModalRoute<dynamic>? route = ModalRoute.of(context);
      if (route != null && route.isActive && route.isCurrent) {
        Navigator.of(context).pop();
      }
    });
  }

  void _select(PersonId personId) {
    if (_isStale) {
      _schedulePop();
      return;
    }
    widget.controller.openExplanation(personId);
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route != null && route.isActive && route.isCurrent) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isStale) {
      _schedulePop();
      return const SizedBox.shrink();
    }
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppDesignColors design = AppDesignColors.of(context);
    final TreeController controller = widget.controller;
    final PerspectiveSnapshot snapshot = widget.snapshot;
    final List<Person> people = <Person>[];
    for (final PersonId personId in snapshot.targetIds) {
      if (personId == snapshot.centerId) {
        continue;
      }
      final Person? person = controller.tree.personById(personId);
      if (person != null) {
        people.add(person);
      }
    }
    people.sort(_compareTargets);
    final KinshipLabelFormatter formatter = KinshipLabelFormatter(
      localizations,
    );

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: AppSheetSurface(
          key: const ValueKey<String>('tree-explain-targets'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 12, 10),
                child: Text(
                  localizations.treeExplainTargetsTitle,
                  key: const ValueKey<String>('tree-explain-targets-title'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: design.ink,
                  ),
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.builder(
                  key: const ValueKey<String>('tree-explain-target-list'),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  itemCount: people.length,
                  itemBuilder: (BuildContext context, int index) {
                    final Person person = people[index];
                    final PersonId personId = person.id;
                    String? relation;
                    final KinshipResolution? resolution = snapshot
                        .resolutionFor(personId);
                    if (resolution != null) {
                      final KinshipDisplayLabel label = formatter
                          .formatResolution(resolution, tree: controller.tree);
                      final String? badge = label.additionalBadge;
                      relation = badge == null || badge.isEmpty
                          ? label.primary
                          : '${label.primary} $badge';
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Semantics(
                        key: ValueKey<String>(
                          'tree-explain-target-${personId.value}',
                        ),
                        button: true,
                        label:
                            '${person.displayName} — '
                            '${localizations.relationExplanationButtonFor(person.displayName)}',
                        onTap: () => _select(personId),
                        child: ExcludeSemantics(
                          child: AppCard(
                            index: index,
                            personIdValue: personId.value,
                            radius: 18,
                            showDeco: false,
                            padding: EdgeInsets.zero,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: ListTile(
                                title: Text(
                                  person.displayName,
                                  style: TextStyle(
                                    color: design.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: relation == null || relation.isEmpty
                                    ? null
                                    : Text(
                                        relation,
                                        style: TextStyle(color: design.slate),
                                      ),
                                onTap: () => _select(personId),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _normalizeName(String name) => name.trim().toLowerCase();

int _compareTargets(Person first, Person second) {
  final int byName = _normalizeName(first.displayName)
      .compareTo(_normalizeName(second.displayName));
  if (byName != 0) {
    return byName;
  }
  return first.id.value.compareTo(second.id.value);
}
