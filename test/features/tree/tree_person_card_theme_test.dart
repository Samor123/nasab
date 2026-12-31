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
import 'package:nasab/shared/design/app_design.dart';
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

    // Regular card: palette fill for bro, 2px decorative border, light shadow.
    final Finder broCard = _cardFinder(layout, 'bro');
    expect(tester.getSize(broCard), const Size(148, 88));
    final BoxDecoration regular = _surface(tester, broCard);
    expect(regular.color, const Color(0xFFE0E7FF));
    expect(regular.borderRadius, BorderRadius.circular(14));
    expect(
      regular.border,
      Border.all(color: const Color(0xFFFFFFFF), width: 2),
    );
    expect(regular.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x1A325E91), blurRadius: 12, offset: Offset(0, 4)),
    ]);
    final RoundedRectangleBorder regularMaterialShape =
        _material(tester, broCard).shape! as RoundedRectangleBorder;
    expect(regularMaterialShape.side, BorderSide.none);
    expect(
      _text(tester, layout, 'tree-card-name', 'bro').style?.color,
      const Color(0xFF082F49),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'bro').style?.color,
      const Color(0xFF475569),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'bro').style?.color,
      const Color(0xFF475569),
    );
    expect(_material(tester, broCard).color, Colors.transparent);

    // Center card: deep indigo fill, gold border and deeper shadow.
    final Finder meCard = _cardFinder(layout, 'me');
    final BoxDecoration center = _surface(tester, meCard);
    expect(center.color, const Color(0xFF1E3A8A));
    expect(
      center.border,
      Border.all(color: const Color(0xFFB5840A), width: 2.4),
    );
    expect(center.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x26325E91), blurRadius: 14, offset: Offset(0, 5)),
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
      _contrast(const Color(0xFFFFFFFF), const Color(0xFF1E3A8A)),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(const Color(0xFFD8ECF5), const Color(0xFF1E3A8A)),
      greaterThanOrEqualTo(4.5),
    );

    // Highlighted card: slate fill with a visible indigo border, center wins.
    expect(controller.openExplanation(PersonId('dad')), isTrue);
    await tester.pumpAndSettle();
    final Finder dadCard = _cardFinder(layout, 'dad');
    expect(tester.widget<TreePersonCard>(dadCard).isHighlighted, isTrue);
    expect(tester.widget<TreePersonCard>(dadCard).isCenter, isFalse);
    final BoxDecoration highlighted = _surface(tester, dadCard);
    expect(highlighted.color, const Color(0xFFCBD5E1));
    expect(
      highlighted.border,
      Border.all(color: const Color(0xFF4F46E5), width: 2.4),
    );
    expect(highlighted.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x1A325E91), blurRadius: 12, offset: Offset(0, 4)),
    ]);
    expect(
      _text(tester, layout, 'tree-card-name', 'dad').style?.color,
      const Color(0xFF082F49),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'dad').style?.color,
      const Color(0xFF475569),
    );
    expect(tester.widget<TreePersonCard>(meCard).isCenter, isTrue);
    expect(_surface(tester, meCard).color, const Color(0xFF1E3A8A));
    expect(
      _text(tester, layout, 'tree-card-name', 'me').style?.color,
      const Color(0xFFFFFFFF),
    );

    // Light text contrast on card surfaces and branch icon contrast.
    for (final (Color bg, Color fg) in <(Color, Color)>[
      (const Color(0xFFE0E7FF), const Color(0xFF082F49)),
      (const Color(0xFFE0E7FF), const Color(0xFF475569)),
      (const Color(0xFFCBD5E1), const Color(0xFF082F49)),
      (const Color(0xFFCBD5E1), const Color(0xFF475569)),
      (const Color(0xFF1E3A8A), const Color(0xFFFFFFFF)),
      (const Color(0xFF1E3A8A), const Color(0xFFA6E2B2)),
      (const Color(0xFF1E3A8A), const Color(0xFFFFE08A)),
      (const Color(0xFFDCFCE7), const Color(0xFF0B5E73)),
      (const Color(0xFFDCFCE7), const Color(0xFF7A5200)),
      (const Color(0xFFFFE08A), const Color(0xFF102625)),
      (const Color(0xFF7A5200), const Color(0xFFFFE08A)),
      (const Color(0xFF4F46E5), const Color(0xFFFFFFFF)),
    ]) {
      final double ratio = _contrast(bg, fg);
      expect(
        ratio,
        greaterThanOrEqualTo(bg == const Color(0xFF4F46E5) ? 4.5 : 3),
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
    expect(regular.color, const Color(0xFF1E1B4B));
    expect(regular.borderRadius, BorderRadius.circular(14));
    expect(
      regular.border,
      Border.all(color: const Color(0xFF334155), width: 2),
    );
    expect(regular.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x40000000), blurRadius: 12, offset: Offset(0, 4)),
    ]);
    expect(
      _text(tester, layout, 'tree-card-name', 'bro').style?.color,
      const Color(0xFFF1F5F9),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'bro').style?.color,
      const Color(0xFFA9B7C9),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'bro').style?.color,
      const Color(0xFFA9B7C9),
    );

    final Finder meCard = _cardFinder(layout, 'me');
    final BoxDecoration center = _surface(tester, meCard);
    expect(center.color, const Color(0xFF4F46E5));
    expect(
      center.border,
      Border.all(color: const Color(0xFFFDE68A), width: 2.4),
    );
    expect(center.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 5)),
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

    expect(controller.openExplanation(PersonId('dad')), isTrue);
    await tester.pumpAndSettle();
    final Finder dadCard = _cardFinder(layout, 'dad');
    final BoxDecoration highlighted = _surface(tester, dadCard);
    expect(highlighted.color, const Color(0xFF334155));
    expect(
      highlighted.border,
      Border.all(color: const Color(0xFFA5B4FC), width: 2.4),
    );
    expect(highlighted.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x40000000), blurRadius: 12, offset: Offset(0, 4)),
    ]);
    expect(
      _text(tester, layout, 'tree-card-name', 'dad').style?.color,
      const Color(0xFFF1F5F9),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'dad').style?.color,
      const Color(0xFFA9B7C9),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'dad').style?.color,
      const Color(0xFFA9B7C9),
    );
    expect(_surface(tester, meCard).color, const Color(0xFF4F46E5));
    expect(
      _contrast(const Color(0xFFFFFFFF), const Color(0xFF4F46E5)),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrast(const Color(0xFFD8ECF5), const Color(0xFF4F46E5)),
      greaterThanOrEqualTo(4.5),
    );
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
      expect((box.decoration as BoxDecoration).color, const Color(0xFFFFE08A));
      final Text label = tester.widget<Text>(
        find.descendant(of: find.byWidget(box), matching: find.byType(Text)),
      );
      expect(label.style?.color, const Color(0xFF102625));
    }
  });

  testWidgets(
    'chosen palette colors only regular cards and cards avoid Vocas chrome',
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
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.buildTheme(Brightness.light, CardColorPalette.cyan),
          home: Scaffold(
            body: TreeScreen(tree: tree, controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final TreeLayout layout = controller.layout;

      final Finder broCard = _cardFinder(layout, 'bro');
      final BoxDecoration regular = _surface(tester, broCard);
      expect(regular.color, const Color(0xFFCFFAFE));
      expect(regular.borderRadius, BorderRadius.circular(14));
      expect(
        regular.border,
        Border.all(color: const Color(0xFFFFFFFF), width: 2),
      );
      expect(regular.boxShadow, const <BoxShadow>[
        BoxShadow(
          color: Color(0x1A325E91),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ]);

      final Finder meCard = _cardFinder(layout, 'me');
      expect(_surface(tester, meCard).color, const Color(0xFF1E3A8A));
      expect(controller.openExplanation(PersonId('dad')), isTrue);
      await tester.pumpAndSettle();
      final Finder dadCard = _cardFinder(layout, 'dad');
      final BoxDecoration highlighted = _surface(tester, dadCard);
      expect(highlighted.color, const Color(0xFFCBD5E1));
      expect(
        highlighted.border,
        Border.all(color: const Color(0xFF4F46E5), width: 2.4),
      );

      for (final Finder card in <Finder>[broCard, dadCard, meCard]) {
        expect(
          find.descendant(of: card, matching: find.byType(AppIconChip)),
          findsNothing,
        );
        expect(
          find.descendant(of: card, matching: find.byType(AppDecoCircle)),
          findsNothing,
        );
        expect(
          find.descendant(of: card, matching: find.byType(PersonAvatar)),
          findsNothing,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );
}
