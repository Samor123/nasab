import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/partial_date.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/features/tree/widgets/tree_panel.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/widgets/person_avatar.dart';

import '../../support/kinship_builders.dart';
import '../../support/layout_fixtures.dart';

double _contrast(Color first, Color second) {
  final double a = first.computeLuminance();
  final double b = second.computeLuminance();
  final double hi = a > b ? a : b;
  final double lo = a > b ? b : a;
  return (hi + 0.05) / (lo + 0.05);
}

Widget _wrap(
  Widget child, {
  ThemeMode themeMode = ThemeMode.light,
  Locale locale = const Locale('ar'),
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

FamilyTree _cardTree() => testTree(
  id: 'card-theme',
  people: <Person>[
    Person(
      id: PersonId('me'),
      displayName: 'أنا',
      sex: PersonSex.male,
      birthDate: PartialDate.year(1980),
    ),
    Person(
      id: PersonId('dad'),
      displayName: 'الأب',
      sex: PersonSex.male,
      birthDate: PartialDate.year(1950),
    ),
    Person(id: PersonId('mom'), displayName: 'الأم', sex: PersonSex.female),
    Person(
      id: PersonId('bro'),
      displayName: 'الأخ',
      sex: PersonSex.male,
      birthDate: PartialDate.year(1985),
      photoRef: 'synthetic-photo',
    ),
    Person(id: PersonId('wife'), displayName: 'الزوجة', sex: PersonSex.female),
    Person(id: PersonId('kid'), displayName: 'الابن', sex: PersonSex.male),
  ],
  parentLinks: <ParentLink>[
    fatherLink('dad', 'me'),
    motherLink('mom', 'me'),
    fatherLink('dad', 'bro'),
    motherLink('mom', 'bro'),
    fatherLink('me', 'kid'),
    motherLink('wife', 'kid'),
  ],
  unions: <UnionPeriod>[testUnion('u-me-wife', 'me', 'wife')],
);

NodePosition _occurrence(TreeLayout layout, String personId) =>
    layout.registry.primaryOccurrenceOf(PersonId(personId))!;

Finder _cardFinder(TreeLayout layout, String personId) => find.byKey(
  ValueKey<String>(
    'tree-card-${_occurrence(layout, personId).occurrenceId.value}',
  ),
);

BoxDecoration _surface(WidgetTester tester, Finder card) {
  final DecoratedBox box = tester.widget<DecoratedBox>(
    find.descendant(of: card, matching: find.byType(DecoratedBox)).first,
  );
  return box.decoration as BoxDecoration;
}

Material _material(WidgetTester tester, Finder card) => tester.widget<Material>(
  find.descendant(of: card, matching: find.byType(Material)).first,
);

Text _text(
  WidgetTester tester,
  TreeLayout layout,
  String prefix,
  String personId,
) {
  final String occurrence = _occurrence(layout, personId).occurrenceId.value;
  return tester.widget<Text>(
    find.byKey(ValueKey<String>('$prefix-$occurrence')),
  );
}

String _collapseKey(TreeLayout layout, String personId) =>
    'tree-card-collapse-${_occurrence(layout, personId).occurrenceId.value}';

String _indicatorKey(TreeLayout layout, String personId) =>
    'tree-collapsed-indicator-${_occurrence(layout, personId).occurrenceId.value}';

Finder _iconIn(String key) => find.descendant(
  of: find.byKey(ValueKey<String>(key)),
  matching: find.byType(Icon),
);

void main() {
  testWidgets('light tree card states use the clean day palette and shadows', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final FamilyTree tree = _cardTree();
    final TreeController controller = TreeController(
      tree: tree,
      initialCenterId: PersonId('me'),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _wrap(TreeScreen(tree: tree, controller: controller)),
    );
    await tester.pumpAndSettle();
    final TreeLayout layout = controller.layout;

    // Regular card: very light grey, no border, light shadow.
    final Finder broCard = _cardFinder(layout, 'bro');
    expect(tester.getSize(broCard), const Size(148, 88));
    final BoxDecoration regular = _surface(tester, broCard);
    expect(regular.color, const Color(0xFFF7F8FA));
    expect(regular.border, isNull);
    expect(regular.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x140B2A3A), blurRadius: 12, offset: Offset(0, 4)),
    ]);
    final RoundedRectangleBorder regularMaterialShape =
        _material(tester, broCard).shape! as RoundedRectangleBorder;
    expect(regularMaterialShape.side, BorderSide.none);
    expect(
      _text(tester, layout, 'tree-card-name', 'bro').style?.color,
      const Color(0xFF102625),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'bro').style?.color,
      const Color(0xFF3A4F4B),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'bro').style?.color,
      const Color(0xFF3A4F4B),
    );
    expect(_material(tester, broCard).color, Colors.transparent);

    // Center card: deep luxurious teal with a gold border and deeper shadow.
    final Finder meCard = _cardFinder(layout, 'me');
    final BoxDecoration center = _surface(tester, meCard);
    expect(center.color, const Color(0xFF0B4C5C));
    expect(
      center.border,
      Border.all(color: const Color(0xFFD4A83C), width: 2.4),
    );
    expect(center.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x260B2A3A), blurRadius: 14, offset: Offset(0, 5)),
    ]);
    expect(
      _text(tester, layout, 'tree-card-name', 'me').style?.color,
      const Color(0xFFFFFFFF),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'me').style?.color,
      const Color(0xFFFFFFFF),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'me').style?.color,
      const Color(0xFFD8ECF5),
    );
    expect(
      _contrast(const Color(0xFFFFFFFF), const Color(0xFF0B4C5C)),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(const Color(0xFFD8ECF5), const Color(0xFF0B4C5C)),
      greaterThanOrEqualTo(4.5),
    );

    // Highlighted card: soft sky teal with a visible teal border, center wins.
    expect(controller.openExplanation(PersonId('dad')), isTrue);
    await tester.pumpAndSettle();
    final Finder dadCard = _cardFinder(layout, 'dad');
    expect(tester.widget<TreePersonCard>(dadCard).isHighlighted, isTrue);
    expect(tester.widget<TreePersonCard>(dadCard).isCenter, isFalse);
    final BoxDecoration highlighted = _surface(tester, dadCard);
    expect(highlighted.color, const Color(0xFFD5EEF2));
    expect(
      highlighted.border,
      Border.all(color: const Color(0xFF0B5E73), width: 2.4),
    );
    expect(highlighted.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x140B2A3A), blurRadius: 12, offset: Offset(0, 4)),
    ]);
    expect(
      _text(tester, layout, 'tree-card-name', 'dad').style?.color,
      const Color(0xFF102625),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'dad').style?.color,
      const Color(0xFF3A4F4B),
    );
    expect(tester.widget<TreePersonCard>(meCard).isCenter, isTrue);
    expect(_surface(tester, meCard).color, const Color(0xFF0B4C5C));
    expect(
      _text(tester, layout, 'tree-card-name', 'me').style?.color,
      const Color(0xFFFFFFFF),
    );

    // Light text contrast on card surfaces and branch icon contrast.
    for (final (Color bg, Color fg) in <(Color, Color)>[
      (const Color(0xFFF7F8FA), const Color(0xFF102625)),
      (const Color(0xFFF7F8FA), const Color(0xFF3A4F4B)),
      (const Color(0xFFD5EEF2), const Color(0xFF102625)),
      (const Color(0xFFD5EEF2), const Color(0xFF3A4F4B)),
      (const Color(0xFF0B4C5C), const Color(0xFFA6E2B2)),
      (const Color(0xFF0B4C5C), const Color(0xFFFFE08A)),
      (const Color(0xFFF7F8FA), const Color(0xFF0B5E73)),
      (const Color(0xFFF7F8FA), const Color(0xFF7A5200)),
      (const Color(0xFFFFE08A), const Color(0xFF102625)),
      (const Color(0xFF7A5200), const Color(0xFFFFE08A)),
      (const Color(0xFFEAF5FC), const Color(0xFF0B4C5C)),
      (const Color(0xFFEAF5FC), const Color(0xFF3A4F4B)),
      (const Color(0xFF014242), const Color(0xFFFFE08A)),
    ]) {
      final double ratio = _contrast(bg, fg);
      expect(
        ratio,
        greaterThanOrEqualTo(bg == const Color(0xFFEAF5FC) ? 4.5 : 3),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark tree card states keep their literal night values', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FamilyTree tree = _cardTree();
    final TreeController controller = TreeController(
      tree: tree,
      initialCenterId: PersonId('me'),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _wrap(
        TreeScreen(tree: tree, controller: controller),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    final TreeLayout layout = controller.layout;

    final Finder broCard = _cardFinder(layout, 'bro');
    final BoxDecoration regular = _surface(tester, broCard);
    expect(regular.color, const Color(0xFF1B3D3A));
    expect(
      regular.border,
      Border.all(color: const Color(0xFF365350), width: 1.2),
    );
    expect(regular.boxShadow, anyOf(isNull, isEmpty));
    expect(
      _text(tester, layout, 'tree-card-name', 'bro').style?.color,
      const Color(0xFFEAF4EF),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'bro').style?.color,
      const Color(0xFFA9C3BC),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'bro').style?.color,
      const Color(0xFFA9C3BC),
    );

    final Finder meCard = _cardFinder(layout, 'me');
    final BoxDecoration center = _surface(tester, meCard);
    expect(center.color, const Color(0xFF7A5A00));
    expect(
      center.border,
      Border.all(color: const Color(0xFFF2C230), width: 2.4),
    );
    expect(center.boxShadow, anyOf(isNull, isEmpty));
    expect(
      _text(tester, layout, 'tree-card-name', 'me').style?.color,
      const Color(0xFFEAF4EF),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'me').style?.color,
      const Color(0xFFFFE08A),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'me').style?.color,
      const Color(0xFFFFE08A),
    );

    expect(controller.openExplanation(PersonId('dad')), isTrue);
    await tester.pumpAndSettle();
    final Finder dadCard = _cardFinder(layout, 'dad');
    final BoxDecoration highlighted = _surface(tester, dadCard);
    expect(highlighted.color, const Color(0xFF014242));
    expect(
      highlighted.border,
      Border.all(color: const Color(0xFFA6E2B2), width: 2.4),
    );
    expect(highlighted.boxShadow, anyOf(isNull, isEmpty));
    expect(
      _text(tester, layout, 'tree-card-name', 'dad').style?.color,
      const Color(0xFFEAF4EF),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'dad').style?.color,
      const Color(0xFFD8F1DE),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'dad').style?.color,
      const Color(0xFFD8F1DE),
    );
    expect(_surface(tester, meCard).color, const Color(0xFF7A5A00));
  });

  testWidgets(
    'cards remove avatar and explanation icons and keep only branch icons',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = _cardTree();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(TreeScreen(tree: tree, controller: controller)),
      );
      await tester.pumpAndSettle();
      final TreeLayout layout = controller.layout;

      expect(find.byType(PersonAvatar), findsNothing);
      expect(find.byIcon(Icons.help_outline_rounded), findsNothing);
      expect(find.byIcon(Icons.photo_camera_front_rounded), findsNothing);
      expect(find.byType(ImageIcon), findsNothing);
      expect(find.text('?'), findsNothing);
      expect(find.text('؟'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith(
                'tree-card-explain-',
              ),
        ),
        findsNothing,
      );
      for (final NodePosition node in layout.nodes) {
        final Finder card = find.byKey(
          ValueKey<String>('tree-card-${node.occurrenceId.value}'),
        );
        expect(
          find.descendant(of: card, matching: find.byType(PersonAvatar)),
          findsNothing,
        );
        expect(
          find.descendant(of: card, matching: find.byType(IconButton)),
          findsNothing,
        );
        expect(
          find.descendant(of: card, matching: find.byType(InkWell)),
          findsOneWidget,
        );
        for (final Icon icon in tester.widgetList<Icon>(
          find.descendant(of: card, matching: find.byType(Icon)),
        )) {
          expect(
            icon.icon,
            anyOf(
              Icons.unfold_less_rounded,
              Icons.unfold_more_rounded,
              Icons.account_tree_rounded,
            ),
          );
        }
      }
      expect(
        find.byKey(ValueKey<String>('person-avatar-photo-bro')),
        findsNothing,
      );

      // Open explanation: icon set stays restricted to the same branch icons.
      expect(controller.openExplanation(PersonId('dad')), isTrue);
      await tester.pumpAndSettle();
      for (final Icon icon in tester.widgetList<Icon>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('tree-panel')),
          matching: find.byType(Icon),
        ),
      )) {
        expect(
          icon.icon,
          anyOf(
            Icons.unfold_less_rounded,
            Icons.unfold_more_rounded,
            Icons.account_tree_rounded,
          ),
        );
      }
    },
  );

  testWidgets(
    'branch collapse and indicator icons use the mandated light colors',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = _cardTree();
      final TreeController controller = TreeController(
        tree: tree,
        initialCenterId: PersonId('me'),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(TreeScreen(tree: tree, controller: controller)),
      );
      await tester.pumpAndSettle();
      final TreeLayout layout = controller.layout;

      // Center card with children: collapse icon uses the center collapse color.
      final String meCollapse = _collapseKey(layout, 'me');
      expect(
        tester.getSize(find.byKey(ValueKey<String>(meCollapse))),
        const Size(48, 48),
      );
      Icon icon = tester.widget<Icon>(_iconIn(meCollapse));
      expect(icon.icon, Icons.unfold_less_rounded);
      expect(icon.size, 20);
      expect(icon.color, const Color(0xFFA6E2B2));
      final Semantics collapseSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(ValueKey<String>(meCollapse)),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(collapseSemantics.properties.button, isTrue);
      expect(collapseSemantics.properties.toggled, isFalse);
      expect(collapseSemantics.properties.label, 'طي الفرع');

      // Regular non-center card with children: collapse color #0B5E73.
      final String wifeCollapse = _collapseKey(layout, 'wife');
      icon = tester.widget<Icon>(_iconIn(wifeCollapse));
      expect(icon.icon, Icons.unfold_less_rounded);
      expect(icon.color, const Color(0xFF0B5E73));

      await tester.tap(find.byKey(ValueKey<String>(wifeCollapse)));
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('me'));
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('wife')});
      final String wifeIndicator = _indicatorKey(layout, 'wife');
      expect(find.byKey(ValueKey<String>(wifeIndicator)), findsOneWidget);
      expect(
        tester.getSize(find.byKey(ValueKey<String>(wifeIndicator))),
        const Size(15, 15),
      );
      final DecoratedBox indicatorBox = tester.widget<DecoratedBox>(
        find.byKey(ValueKey<String>(wifeIndicator)),
      );
      expect(
        (indicatorBox.decoration as BoxDecoration).color,
        const Color(0xFF7A5200),
      );
      icon = tester.widget<Icon>(_iconIn(wifeIndicator));
      expect(icon.icon, Icons.account_tree_rounded);
      expect(icon.size, 11);
      expect(icon.color, const Color(0xFFFFE08A));

      icon = tester.widget<Icon>(_iconIn(wifeCollapse));
      expect(icon.icon, Icons.unfold_more_rounded);
      expect(icon.size, 20);
      expect(icon.color, const Color(0xFF7A5200));
      final Semantics expandSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(ValueKey<String>(wifeCollapse)),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(expandSemantics.properties.toggled, isTrue);
      expect(expandSemantics.properties.label, 'فتح الفرع');
      final Semantics indicatorSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(ValueKey<String>(wifeIndicator)),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(indicatorSemantics.properties.label, 'فرع مطوي');

      // Center branch collapse keeps center style colors for icon and indicator.
      await tester.tap(find.byKey(ValueKey<String>(meCollapse)));
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('me'));
      icon = tester.widget<Icon>(_iconIn(meCollapse));
      expect(icon.icon, Icons.unfold_more_rounded);
      expect(icon.color, const Color(0xFFFFE08A));
      final String meIndicator = _indicatorKey(layout, 'me');
      final DecoratedBox meIndicatorBox = tester.widget<DecoratedBox>(
        find.byKey(ValueKey<String>(meIndicator)),
      );
      expect(
        (meIndicatorBox.decoration as BoxDecoration).color,
        const Color(0xFFFFE08A),
      );
      icon = tester.widget<Icon>(_iconIn(meIndicator));
      expect(icon.color, const Color(0xFF102625));
    },
  );

  testWidgets('branch icons use the mandated dark colors', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FamilyTree tree = _cardTree();
    final TreeController controller = TreeController(
      tree: tree,
      initialCenterId: PersonId('me'),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _wrap(
        TreeScreen(tree: tree, controller: controller),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    final TreeLayout layout = controller.layout;

    final String meCollapse = _collapseKey(layout, 'me');
    final String wifeCollapse = _collapseKey(layout, 'wife');
    Icon icon = tester.widget<Icon>(_iconIn(meCollapse));
    expect(icon.color, const Color(0xFFA6E2B2));
    icon = tester.widget<Icon>(_iconIn(wifeCollapse));
    expect(icon.color, const Color(0xFFF2C230));

    await tester.tap(find.byKey(ValueKey<String>(wifeCollapse)));
    await tester.pumpAndSettle();
    icon = tester.widget<Icon>(_iconIn(wifeCollapse));
    expect(icon.icon, Icons.unfold_more_rounded);
    expect(icon.color, const Color(0xFFFFE08A));
    final DecoratedBox wifeIndicator = tester.widget<DecoratedBox>(
      find.byKey(ValueKey<String>(_indicatorKey(layout, 'wife'))),
    );
    expect(
      (wifeIndicator.decoration as BoxDecoration).color,
      const Color(0xFFF2C230),
    );
    icon = tester.widget<Icon>(_iconIn(_indicatorKey(layout, 'wife')));
    expect(icon.color, const Color(0xFF102625));

    await tester.tap(find.byKey(ValueKey<String>(meCollapse)));
    await tester.pumpAndSettle();
    icon = tester.widget<Icon>(_iconIn(meCollapse));
    expect(icon.icon, Icons.unfold_more_rounded);
    expect(icon.color, const Color(0xFFFFFFFF));
    final DecoratedBox meIndicator = tester.widget<DecoratedBox>(
      find.byKey(ValueKey<String>(_indicatorKey(layout, 'me'))),
    );
    expect(
      (meIndicator.decoration as BoxDecoration).color,
      const Color(0xFFF2C230),
    );
    icon = tester.widget<Icon>(_iconIn(_indicatorKey(layout, 'me')));
    expect(icon.color, const Color(0xFF102625));
  });

  testWidgets('same-person badge keeps light and dark colors', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FamilyTree tree = multiMarriageTree();

    await tester.pumpWidget(
      _wrap(TreeScreen(tree: tree, initialCenterId: PersonId('g1'))),
    );
    await tester.pumpAndSettle();
    for (final Element element
        in find.byKey(const ValueKey<String>('same-person-f1')).evaluate()) {
      final DecoratedBox box = element.widget as DecoratedBox;
      expect((box.decoration as BoxDecoration).color, const Color(0xFFFFE08A));
      final Text label = tester.widget<Text>(
        find.descendant(of: find.byWidget(box), matching: find.byType(Text)),
      );
      expect(label.style?.color, const Color(0xFF102625));
    }

    await tester.pumpWidget(
      _wrap(
        TreeScreen(tree: tree, initialCenterId: PersonId('g1')),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    for (final Element element
        in find.byKey(const ValueKey<String>('same-person-f1')).evaluate()) {
      final DecoratedBox box = element.widget as DecoratedBox;
      expect((box.decoration as BoxDecoration).color, const Color(0xFF7A5A00));
      final Text label = tester.widget<Text>(
        find.descendant(of: find.byWidget(box), matching: find.byType(Text)),
      );
      expect(label.style?.color, const Color(0xFFFFE08A));
    }
  });
}
