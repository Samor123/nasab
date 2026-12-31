import 'package:material_ui/material_ui.dart';

import '../../../application/family/people_directory.dart';
import '../../../application/perspective/perspective_snapshot.dart';
import '../../../domain/family/family_tree.dart';
import '../../../domain/family/person.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/design/app_design.dart';
import '../../../shared/formatters/kinship_label.dart';
import '../state/people_controller.dart';
import '../widgets/people_panel.dart';

/// People section for the active local tree with tolerant name search.
///
/// The screen shows every person of the active tree by identity, including
/// isolated people and people separated from the tree anchor or hidden in a
/// collapsed branch. It owns only the search text field and its
/// [PeopleController]; kinship labels are read from the app-supplied
/// perspective snapshot and opening a row delegates to the app layer so the
/// exact [PersonId] is selected as the tree center (expanding any collapsed
/// branch that hides it) without resolving the person by name.
class PeopleScreen extends StatefulWidget {
  const PeopleScreen({
    super.key,
    required this.tree,
    this.anchorId,
    this.snapshot,
    this.centerId,
    this.hiddenPersonIds = const <PersonId>{},
    this.onOpenPerson,
    this.paintBackground = true,
  });

  final FamilyTree tree;

  /// Connectivity anchor; falls back to [centerId], then tree owner.
  final PersonId? anchorId;

  /// Perspective snapshot used only to show the current relation per person.
  final PerspectiveSnapshot? snapshot;
  final PersonId? centerId;

  /// People hidden inside collapsed branches in the tree view.
  final Set<PersonId> hiddenPersonIds;

  /// Called with the tapped person identity to open it in the tree section.
  final ValueChanged<PersonId>? onOpenPerson;
  final bool paintBackground;

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  late final PeopleController _controller;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _controller = PeopleController(
      tree: widget.tree,
      anchorId: widget.anchorId ?? widget.centerId,
    );
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant PeopleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.tree, widget.tree) ||
        oldWidget.anchorId != widget.anchorId ||
        oldWidget.centerId != widget.centerId) {
      _controller.updateView(
        tree: widget.tree,
        anchorId: widget.anchorId ?? widget.centerId,
      );
    }
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _clearQuery() {
    _searchController.clear();
    _controller.setQuery('');
  }

  Map<PersonId, String> _relationLabels(AppLocalizations localizations) {
    final PerspectiveSnapshot? snapshot = widget.snapshot;
    if (snapshot == null) {
      return const <PersonId, String>{};
    }
    final KinshipLabelFormatter formatter = KinshipLabelFormatter(
      localizations,
    );
    final Map<PersonId, String> labels = <PersonId, String>{};
    for (final Person person in _controller.tree.people) {
      if (person.id == widget.centerId) {
        continue;
      }
      final resolution = snapshot.resolutionFor(person.id);
      if (resolution != null && resolution.provenRelationCount > 0) {
        final label = formatter.formatResolution(
          resolution,
          tree: _controller.tree,
        );
        final String? badge = label.additionalBadge;
        labels[person.id] = badge == null
            ? label.primary
            : '${label.primary} $badge';
      }
    }
    return labels;
  }

  Map<PersonId, List<String>> _duplicateNames() {
    final FamilyTree tree = _controller.tree;
    final Map<PersonId, List<String>> namesByPerson =
        <PersonId, List<String>>{};
    for (final PeopleEntry entry in _controller.results) {
      if (!entry.hasSuspectedDuplicate) {
        continue;
      }
      final List<String> names = <String>[];
      for (final PersonId otherId in entry.suspectedDuplicateIds) {
        final Person? other = tree.personById(otherId);
        if (other != null) {
          names.add(other.displayName);
        }
      }
      if (names.isNotEmpty) {
        namesByPerson[entry.person.id] = names;
      }
    }
    return namesByPerson;
  }

  Map<PersonId, List<String>> _claimConflictNames() {
    final FamilyTree tree = _controller.tree;
    final Map<PersonId, List<String>> namesByPerson =
        <PersonId, List<String>>{};
    for (final PeopleEntry entry in _controller.results) {
      if (!entry.hasClaimConflict) {
        continue;
      }
      final List<String> names = <String>[];
      for (final PersonId otherId in entry.conflictingClaimPeerIds) {
        final Person? other = tree.personById(otherId);
        if (other != null) {
          names.add(other.displayName);
        }
      }
      if (names.isNotEmpty) {
        namesByPerson[entry.person.id] = names;
      }
    }
    return namesByPerson;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    return AppPageShell(
      paintBackground: widget.paintBackground,
      body: PeoplePanel(
        entries: _controller.results,
        totalCount: _controller.totalCount,
        separatedCount: _controller.separatedCount,
        hasQuery: _controller.hasQuery,
        isTreeEmpty: _controller.totalCount == 0,
        searchController: _searchController,
        onQueryChanged: _controller.setQuery,
        onClearQuery: _clearQuery,
        relationLabels: _relationLabels(localizations),
        duplicateNames: _duplicateNames(),
        claimConflictNames: _claimConflictNames(),
        hiddenPersonIds: widget.hiddenPersonIds,
        centerId: widget.centerId,
        onOpenPerson: widget.onOpenPerson,
      ),
    );
  }
}
