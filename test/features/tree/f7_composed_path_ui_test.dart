import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/edge_route.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/people/view/people_screen.dart';
import 'package:nasab/features/relationships/widgets/relationship_explanation_panel.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/f7_reference_family.dart';
import '../../support/kinship_builders.dart';

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
    home: Scaffold(body: child),
  );
}

TreeScreen _explainableTree(
  FamilyTree tree, {
  PersonId? centerId,
  TreeController? controller,
}) {
  return TreeScreen(
    tree: tree,
    initialCenterId: centerId ?? PersonId('salem'),
    controller: controller,
    explanationPanelBuilder: (
      BuildContext context,
      RelationExplanationViewData data,
    ) => RelationshipExplanationPanel(data: data),
  );
}

Finder _cardFinder(TreeLayout layout, String personId) {
  final NodePosition node = layout.registry.primaryOccurrenceOf(
    PersonId(personId),
  )!;
  return find.byKey(ValueKey<String>('tree-card-${node.occurrenceId.value}'));
}

Finder _relationFinder(TreeLayout layout, String personId) {
  final NodePosition node = layout.registry.primaryOccurrenceOf(
    PersonId(personId),
  )!;
  return find.byKey(
    ValueKey<String>('tree-card-relation-${node.occurrenceId.value}'),
  );
}

Future<void> _openExplainPicker(WidgetTester tester) async {
  final Finder button = find.byKey(const ValueKey<String>('tree-explain'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _explainFor(WidgetTester tester, String personId) async {
  await _openExplainPicker(tester);
  final Finder row = find.byKey(
    ValueKey<String>('tree-explain-target-$personId'),
  );
  await tester.scrollUntilVisible(
    row,
    120,
    scrollable: find.descendant(
      of: find.byKey(const ValueKey<String>('tree-explain-targets')),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

FamilyTree _mixedNameTree() {
  FamilyTree tree = f7ReferenceFamily();
  const Map<String, String> names = <String, String>{
    'salem': 'Salem سالم',
    'hind': 'Hind هند',
    'maryam': 'Maryam مریم',
    'ahmad': 'Ahmad أحمد',
    'mohamed': 'Mohamed محمد',
    'fatima': 'Fatima فاطمة',
  };
  for (final MapEntry<String, String> entry in names.entries) {
    final Person? existing = tree.personById(PersonId(entry.key));
    if (existing != null) {
      tree = acceptedTree(
        tree.tryUpdatePerson(
          Person(
            id: existing.id,
            displayName: entry.value,
            sex: existing.sex,
            lifeStatus: existing.lifeStatus,
            photoRef: existing.photoRef,
          ),
        ),
      );
    }
  }
  tree = acceptedTree(
    tree.tryAddPerson(
      testPerson('great1', sex: PersonSex.male, name: 'Great1'),
    ),
  );
  tree = acceptedTree(
    tree.tryAddPerson(
      testPerson('great2', sex: PersonSex.male, name: 'Great2'),
    ),
  );
  tree = acceptedTree(
    tree.tryAddParentLink(fatherLink('great1', 'grandfather')),
  );
  tree = acceptedTree(tree.tryAddParentLink(fatherLink('great2', 'great1')));
  return tree;
}

class _LocaleHost extends StatefulWidget {
  const _LocaleHost({
    super.key,
    required this.tree,
    required this.initialCenterId,
  });

  final FamilyTree tree;
  final PersonId initialCenterId;

  @override
  State<_LocaleHost> createState() => _LocaleHostState();
}

class _LocaleHostState extends State<_LocaleHost> {
  Locale _locale = const Locale('ar');

  void setLocale(Locale locale) {
    setState(() => _locale = locale);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: _locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light,
      home: Scaffold(
        body: _explainableTree(widget.tree, centerId: widget.initialCenterId),
      ),
    );
  }
}

void main() {
  testWidgets(
    'tree card shows composed label with tooltip, semantics and explanation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final SemanticsHandle semantics = tester.ensureSemantics();
      final FamilyTree tree = f7ReferenceFamily();
      final TreeLayout layout = TreeLayout.compute(tree);
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('salem'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(_explainableTree(tree, controller: controller)),
      );
      await tester.pumpAndSettle();

      final Finder card = _cardFinder(layout, 'mohamed');
      final Text relation = tester.widget<Text>(
        _relationFinder(layout, 'mohamed'),
      );
      expect(relation.data, 'والد زوج أخت زوجتي');
      expect(relation.maxLines, 2);
      expect(relation.overflow, TextOverflow.ellipsis);
      expect(find.byTooltip('والد زوج أخت زوجتي'), findsOneWidget);

      final Finder cardSemanticsFinder = find.descendant(
        of: card,
        matching: find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics &&
              widget.properties.button == true &&
              (widget.properties.label?.contains('والد زوج أخت زوجتي') ??
                  false),
        ),
      );
      expect(cardSemanticsFinder, findsOneWidget);
      final SemanticsNode cardSemantics = tester.getSemantics(
        cardSemanticsFinder,
      );
      expect(cardSemantics.label, contains('والد زوج أخت زوجتي'));
      expect(
        cardSemantics.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );

      expect(
        find.descendant(
          of: card,
          matching: find.byWidgetPredicate(
            (Widget widget) =>
                widget is Semantics &&
                (widget.properties.label?.contains('محمد') ?? false) &&
                (widget.properties.label?.contains('كيف نرتبط') ?? false),
          ),
        ),
        findsNothing,
      );
      expect(
        find.byKey(
          ValueKey<String>(
            'tree-card-explain-${layout.registry.primaryOccurrenceOf(PersonId('mohamed'))!.occurrenceId.value}',
          ),
        ),
        findsNothing,
      );

      await _openExplainPicker(tester);
      final Finder targetRow = find.byKey(
        const ValueKey<String>('tree-explain-target-mohamed'),
      );
      expect(targetRow, findsOneWidget);
      final Semantics rowSemantics = tester.widget<Semantics>(targetRow);
      expect(rowSemantics.properties.label, contains('محمد'));
      expect(rowSemantics.properties.label, contains('كيف نرتبط'));
      await tester.ensureVisible(targetRow);
      await tester.pumpAndSettle();
      await tester.tap(targetRow);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('salem'));
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>(
                  'relation-explanation-meaning-composed_path',
                ),
              ),
            )
            .data,
        'والد زوج أخت زوجتي',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-0'),
              ),
            )
            .data,
        'زوجتي هند، أختها الشقيقة مريم، زوجها أحمد، أبوه محمد. '
        'إذن محمد والد زوج أخت زوجتي.',
      );
      final TreeLayout explanationLayout = controller.layout;
      final String unionSalemHind = explanationLayout.unionEdges
          .singleWhere((route) => route.union.id.value == 'u_salem_hind')
          .id
          .value;
      final String unionAhmadMaryam = explanationLayout.unionEdges
          .singleWhere((route) => route.union.id.value == 'u_ahmad_maryam')
          .id
          .value;
      final Set<String> highlighted = controller.pathHighlight.edgeIds
          .map((LayoutEdgeId id) => id.value)
          .toSet();
      expect(highlighted, contains(unionSalemHind));
      expect(highlighted, contains(unionAhmadMaryam));
      expect(highlighted, hasLength(5));

      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-close')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsNothing,
      );

      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('mohamed'));
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('tree-perspective-title')),
            )
            .data,
        'القرابة من منظور محمد',
      );
      final Finder centerRelation = _relationFinder(layout, 'mohamed');
      expect(tester.widget<Text>(centerRelation).data, 'المركز الحالي');
      expect(
        find.byKey(
          ValueKey<String>(
            'tree-card-relation-${layout.registry.primaryOccurrenceOf(PersonId('mohamed'))!.occurrenceId.value}',
          ),
        ),
        findsOneWidget,
      );
      for (final Text text in tester.widgetList<Text>(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is Text && widget.data == 'والد زوج أخت زوجتي',
        ),
      )) {
        expect(text.data, isNot('والد زوج أخت زوجتي'));
      }
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );

  testWidgets(
    'composed path card fits 320dp at 200 percent in RTL and LTR with mixed names',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final FamilyTree tree = _mixedNameTree();
      final TreeLayout layout = TreeLayout.compute(tree);
      for (final Locale locale in <Locale>[
        const Locale('ar'),
        const Locale('en'),
      ]) {
        for (final ThemeMode mode in <ThemeMode>[
          ThemeMode.light,
          ThemeMode.dark,
        ]) {
          await tester.pumpWidget(
            _wrap(_explainableTree(tree), locale: locale, themeMode: mode),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final Text relation = tester.widget<Text>(
            _relationFinder(layout, 'mohamed'),
          );
          expect(relation.maxLines, 2);
          expect(relation.overflow, TextOverflow.ellipsis);
          expect(relation.data, isNotEmpty);
          final RenderParagraph paragraph = tester
              .renderObject<RenderParagraph>(
                _relationFinder(layout, 'mohamed'),
              );
          expect(paragraph.text.toPlainText(), relation.data);
          expect(paragraph.size.height, lessThanOrEqualTo(32.01));
          final List<TextBox> relationBoxes = paragraph.getBoxesForSelection(
            TextSelection(
              baseOffset: 0,
              extentOffset: paragraph.text.toPlainText().length,
            ),
          );
          expect(relationBoxes, isNotEmpty);
          for (final TextBox box in relationBoxes) {
            expect(box.top, greaterThanOrEqualTo(-0.01));
            expect(box.bottom, lessThanOrEqualTo(paragraph.size.height + 0.01));
          }
          final Finder semanticsFinder = find.descendant(
            of: _cardFinder(layout, 'mohamed'),
            matching: find.byType(Semantics),
          );
          final SemanticsNode node = tester.getSemantics(semanticsFinder.first);
          expect(node.label, contains(relation.data!));

          final Text longRelation = tester.widget<Text>(
            _relationFinder(layout, 'great2'),
          );
          final RenderParagraph longParagraph = tester
              .renderObject<RenderParagraph>(_relationFinder(layout, 'great2'));
          expect(longRelation.maxLines, 2);
          expect(longRelation.overflow, TextOverflow.ellipsis);
          expect(longParagraph.didExceedMaxLines, isTrue);
          expect(longParagraph.size.height, lessThanOrEqualTo(32.01));
          final List<TextBox> longBoxes = longParagraph.getBoxesForSelection(
            TextSelection(
              baseOffset: 0,
              extentOffset: longParagraph.text.toPlainText().length,
            ),
          );
          expect(longBoxes, isNotEmpty);
          for (final TextBox box in longBoxes) {
            expect(
              box.bottom,
              lessThanOrEqualTo(longParagraph.size.height + 0.01),
            );
          }
          final SemanticsNode longNode = tester.getSemantics(
            find
                .descendant(
                  of: _cardFinder(layout, 'great2'),
                  matching: find.byType(Semantics),
                )
                .first,
          );
          expect(longNode.label, contains(longRelation.data!));
        }
      }
    },
  );

  testWidgets('people list shows the same composed label as the tree card', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FamilyTree tree = f7ReferenceFamily();
    final PerspectiveSnapshot snapshot = const PerspectiveComputer().compute(
      tree,
      PerspectiveRequest(
        treeId: tree.id,
        restoreGeneration: 0,
        dataRevision: 0,
        centerId: PersonId('salem'),
        requestSequence: 1,
      ),
    );
    await tester.pumpWidget(
      _wrap(
        PeopleScreen(
          tree: tree,
          centerId: PersonId('salem'),
          snapshot: snapshot,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final Text relationText = tester.widget<Text>(
      find.byKey(const ValueKey<String>('person-row-relation-mohamed')),
    );
    expect(relationText.data, 'القرابة من المركز: والد زوج أخت زوجتي');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'switching language keeps the open composed explanation and its label',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final GlobalKey<_LocaleHostState> hostKey = GlobalKey<_LocaleHostState>();
      final FamilyTree tree = f7ReferenceFamily();
      await tester.pumpWidget(
        _LocaleHost(
          key: hostKey,
          tree: tree,
          initialCenterId: PersonId('salem'),
        ),
      );
      await tester.pumpAndSettle();
      await _explainFor(tester, 'mohamed');
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      hostKey.currentState!.setLocale(const Locale('en'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>(
                  'relation-explanation-meaning-composed_path',
                ),
              ),
            )
            .data,
        'father of husband of sister of my wife',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-0'),
              ),
            )
            .data,
        'My wife هند, her sister (full) مريم, her husband أحمد, '
        'his father محمد. So محمد is father of husband of sister of my wife.',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
