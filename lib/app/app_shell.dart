import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../application/backup/create_backup.dart';
import '../data/backup/archive_store.dart';
import '../data/backup/local_backup_temp_storage.dart';
import '../data/media/local_media_store.dart';
import '../domain/family/family_tree.dart';
import '../domain/ports/family_repository.dart';
import '../features/backup/state/backup_controller.dart';
import '../features/backup/view/backup_screen.dart';
import '../domain/family/person.dart';
import '../features/person/view/person_screen.dart';
import '../features/relationships/view/relationships_screen.dart';
import '../features/tree/state/tree_controller.dart';
import '../features/trees/state/trees_controller.dart';
import '../l10n/app_localizations.dart';
import '../shared/design/app_design.dart';
import 'app_destination.dart';
import 'app_preferences.dart';
import 'restore_flow.dart';
import 'routing/app_router.dart';

/// Application frame with the branded top bar and the four-section navigation.
///
/// The selected destination is view state owned by the shell. Feature state
/// stays in each section and is preserved by the [IndexedStack]. Each local
/// tree keeps its own [TreeController] in a map keyed by tree identity, so
/// switching between two trees that share a name never shares their center,
/// zoom, collapsed branches, explanation or scene history.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.preferences,
    required this.trees,
    this.router = const AppRouter(),
  });

  final AppPreferencesController preferences;
  final LocalTreesController trees;
  final AppRouter router;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppDestination _destination = AppDestination.tree;
  final Map<FamilyTreeId, TreeController> _treeControllers =
      <FamilyTreeId, TreeController>{};

  @override
  void initState() {
    super.initState();
    widget.trees.addListener(_handleTreesChanged);
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.trees, widget.trees)) {
      oldWidget.trees.removeListener(_handleTreesChanged);
      _disposeTreeControllers();
      widget.trees.addListener(_handleTreesChanged);
      _syncTreeControllers();
    }
  }

  @override
  void dispose() {
    widget.trees.removeListener(_handleTreesChanged);
    _disposeTreeControllers();
    super.dispose();
  }

  void _disposeTreeControllers() {
    for (final TreeController controller in _treeControllers.values) {
      controller.dispose();
    }
    _treeControllers.clear();
  }

  void _handleTreesChanged() {
    _syncTreeControllers();
    if (mounted) {
      setState(() {});
    }
  }

  /// Keeps one controller per tree identity, dropping removed trees and
  /// applying edited data to the matching controller only.
  void _syncTreeControllers() {
    final Map<FamilyTreeId, FamilyTree> current = <FamilyTreeId, FamilyTree>{
      for (final FamilyTree tree in widget.trees.trees) tree.id: tree,
    };
    final List<FamilyTreeId> stale = _treeControllers.keys
        .where((FamilyTreeId id) => !current.containsKey(id))
        .toList(growable: false);
    for (final FamilyTreeId id in stale) {
      _treeControllers.remove(id)?.dispose();
    }
    for (final FamilyTree tree in current.values) {
      final TreeController? existing = _treeControllers[tree.id];
      if (existing != null && !identical(existing.tree, tree)) {
        existing.updateTree(tree);
      }
    }
  }

  TreeController _controllerFor(FamilyTree tree) {
    return _treeControllers.putIfAbsent(
      tree.id,
      () => TreeController(tree: tree),
    );
  }

  void _openTree(FamilyTreeId id) {
    widget.trees.selectTree(id);
    if (!mounted || _destination == AppDestination.tree) {
      return;
    }
    setState(() {
      _destination = AppDestination.tree;
    });
  }

  /// Opens one exact person identity in the tree section.
  ///
  /// Selecting the center expands any collapsed branch hiding that person and
  /// records the previous scene for the tree back action, so returning from a
  /// search result restores the earlier center, zoom and collapsed branches.
  void _openPerson(TreeController controller, PersonId personId) {
    if (!controller.tree.hasPerson(personId)) {
      return;
    }
    controller.selectCenter(personId);
    if (!mounted || _destination == AppDestination.tree) {
      return;
    }
    setState(() {
      _destination = AppDestination.tree;
    });
  }

  void _selectDestination(int index) {
    final AppDestination next = widget.router.destinations[index];
    if (next == _destination) {
      return;
    }
    setState(() {
      _destination = next;
    });
  }

  Future<void> _showAddRelative(
    BuildContext context,
    TreeController controller,
    PersonId? subjectId,
  ) async {
    final FamilyTreeId treeId = controller.tree.id;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (BuildContext sheetContext) {
        return SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.92,
          child: RelationshipsScreen(
            initialTree: controller.tree,
            subjectId: subjectId,
            readLatestTree: () => widget.trees.treeById(treeId),
            onTreeChanged: (FamilyTree editedTree) {
              if (editedTree.id == treeId) {
                widget.trees.updateTree(editedTree);
              }
            },
          ),
        );
      },
    );
  }

  Future<void> _showPersonProfile(
    BuildContext context,
    TreeController controller,
    PersonId personId,
  ) async {
    final FamilyTreeId treeId = controller.tree.id;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (BuildContext sheetContext) {
        return PersonProfileScreen(
          initialTree: controller.tree,
          personId: personId,
          readLatestTree: () => widget.trees.treeById(treeId),
          onTreeChanged: (FamilyTree editedTree) {
            if (editedTree.id == treeId) {
              widget.trees.updateTree(editedTree);
            }
          },
        );
      },
    );
  }

  Future<void> _showBackup(
    BuildContext context,
    TreeController controller,
  ) async {
    try {
      await widget.trees.flush();
    } catch (_) {
      // The controller records writeError and the save error banner appears.
      return;
    }
    final FamilyRepository? repository = widget.trees.repository;
    if (repository == null) {
      return;
    }
    final docs = await getApplicationDocumentsDirectory();
    final String timestamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');
    final String fileName = 'nasab-backup-$timestamp.zip';
    final LocalBackupTempStorage tempStorage = LocalBackupTempStorage.atPath(
      p.join(docs.path, 'nasab_backup_temp'),
    );
    final LocalMediaStore mediaStore = LocalMediaStore(
      p.join(docs.path, 'nasab_media'),
    );
    final CreateBackup createBackup = CreateBackup(
      repository: repository,
      mediaStore: mediaStore,
      backupStore: LocalBackupArchiveStore(),
    );
    final BackupController backupController = BackupController(
      createBackup: createBackup,
      suggestDestinationPath: () => fileName,
      tempStorage: tempStorage,
      availableTrees: widget.trees.trees,
      initialTreeId: controller.tree.id.value,
    );
    if (!context.mounted) {
      backupController.dispose();
      return;
    }
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        builder: (BuildContext sheetContext) {
          return SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.85,
            child: BackupScreen(controller: backupController),
          );
        },
      );
    } finally {
      backupController.dispose();
    }
  }

  Future<void> _showRestore(BuildContext context, TreeController controller) {
    return showRestoreBackupFlow(context, trees: widget.trees);
  }

  Future<void> _showExport(
    BuildContext context,
    TreeController controller,
  ) async {}

  Future<void> _showDelete(
    BuildContext context,
    TreeController controller,
  ) async {
    final FamilyTree tree = controller.tree;
    final AppLocalizations localizations = AppLocalizations.of(context);
    final TextEditingController nameController = TextEditingController();
    bool confirmed = false;
    try {
      confirmed =
          await showDialog<bool>(
            context: context,
            builder: (BuildContext dialogContext) {
              return StatefulBuilder(
                builder: (BuildContext context, StateSetter setState) {
                  final bool matches =
                      nameController.text.trim() == tree.name.trim();
                  return AppDialogShell(
                    key: const ValueKey<String>('delete-tree-dialog'),
                    title: localizations.treeMenuDelete,
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(localizations.treeDeleteConfirmPrompt(tree.name)),
                        const SizedBox(height: 12),
                        TextField(
                          key: const ValueKey<String>('delete-tree-name-field'),
                          controller: nameController,
                          autofocus: true,
                          decoration: InputDecoration(
                            labelText: localizations.treeDeleteNameLabel,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                    actions: <Widget>[
                      TextButton(
                        key: const ValueKey<String>('delete-tree-cancel'),
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: Text(localizations.cancelButton),
                      ),
                      FilledButton(
                        key: const ValueKey<String>('delete-tree-confirm'),
                        onPressed: matches
                            ? () => Navigator.of(dialogContext).pop(true)
                            : null,
                        child: Text(localizations.treeMenuDelete),
                      ),
                    ],
                  );
                },
              );
            },
          ) ??
          false;
    } finally {
      nameController.dispose();
    }
    if (!confirmed || !context.mounted) {
      return;
    }

    // Collect media refs before the tree rows disappear.
    final Set<String> refs = <String>{
      for (final person in tree.people)
        if (person.photoRef != null && person.photoRef!.isNotEmpty)
          person.photoRef!,
    };

    final FamilyRepository? repository = widget.trees.repository;
    try {
      await widget.trees.deleteTree(tree.id);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(localizations.treeDeleteError)));
      }
      return;
    }

    // Release media refs after the DB rows are gone. Releasing drops the count
    // to zero (and removes the bytes) when no other tree references them.
    if (repository != null) {
      final docs = await getApplicationDocumentsDirectory();
      final LocalMediaStore mediaStore = LocalMediaStore(
        p.join(docs.path, 'nasab_media'),
      );
      for (final String ref in refs) {
        try {
          await mediaStore.release(ref);
        } catch (_) {
          // Best-effort cleanup; the DB rows are already gone.
        }
      }
    }

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(localizations.treeDeleteSuccess)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final List<AppDestination> destinations = widget.router.destinations;
    final int selectedIndex = destinations.indexOf(_destination);
    final FamilyTree? activeTree = widget.trees.activeTree;
    if (activeTree == null) {
      return const SizedBox.shrink();
    }
    final TreeController activeController = _controllerFor(activeTree);

    final AppDesignColors design = AppDesignColors.of(context);
    return AppPageShell(
      paintBackground: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: Text(
          localizations.appTitle,
          key: const ValueKey<String>('app-bar-title'),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: selectedIndex,
          children: <Widget>[
            for (final AppDestination destination in destinations)
              widget.router.buildPage(
                destination: destination,
                preferences: widget.preferences,
                trees: widget.trees,
                activeTree: activeTree,
                treeController: activeController,
                onOpenTree: _openTree,
                onOpenPerson: (PersonId personId) =>
                    _openPerson(activeController, personId),
                onAddRelative: _showAddRelative,
                onOpenPersonProfile: _showPersonProfile,
                onBackupTree: _showBackup,
                onRestoreTree: _showRestore,
                onExportTree: _showExport,
                onDeleteTree: _showDelete,
                paintBackground: false,
              ),
          ],
        ),
      ),
      bottomNavigationBar: _AppBottomNavigation(
        selectedIndex: selectedIndex,
        destinations: destinations,
        localizations: localizations,
        design: design,
        onDestinationSelected: _selectDestination,
      ),
    );
  }
}

class _AppBottomNavigation extends StatelessWidget {
  const _AppBottomNavigation({
    required this.selectedIndex,
    required this.destinations,
    required this.localizations,
    required this.design,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final List<AppDestination> destinations;
  final AppLocalizations localizations;
  final AppDesignColors design;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      key: const ValueKey<String>('app-navigation-shell'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[design.surface, design.slateTint],
        ),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusSheet),
        ),
        border: Border(top: BorderSide(color: design.cardBorder, width: 2)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: design.cardShadowStrong,
            offset: const Offset(0, -8),
            blurRadius: 24,
          ),
          BoxShadow(
            color: design.cardShadowSoft,
            offset: const Offset(0, -1),
            blurRadius: 4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusSheet),
        ),
        child: NavigationBar(
          key: const ValueKey<String>('app-navigation'),
          backgroundColor: Colors.transparent,
          indicatorColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          selectedIndex: selectedIndex,
          onDestinationSelected: onDestinationSelected,
          destinations: <NavigationDestination>[
            for (final AppDestination destination in destinations)
              NavigationDestination(
                key: ValueKey<String>('nav-${destination.name}'),
                icon: Icon(
                  destination.icon,
                  size: 22,
                  color: design.navUnselected,
                ),
                selectedIcon: _NavPill(
                  pillKey: ValueKey<String>('nav-pill-${destination.name}'),
                  icon: destination.selectedIcon,
                  design: design,
                ),
                label: destination.navigationLabel(localizations),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({
    required this.pillKey,
    required this.icon,
    required this.design,
  });

  final Key pillKey;
  final IconData icon;
  final AppDesignColors design;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: pillKey,
      width: 52,
      height: 32,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[design.navPillStart, design.navPillEnd],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: design.navPillBorder, width: 1.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: design.navPillShadow,
            offset: const Offset(0, 6),
            blurRadius: 14,
          ),
          BoxShadow(
            color: design.cardShadowSoft,
            offset: const Offset(0, 2),
            blurRadius: 5,
          ),
        ],
      ),
      child: Icon(icon, size: 24, color: Colors.white),
    );
  }
}
