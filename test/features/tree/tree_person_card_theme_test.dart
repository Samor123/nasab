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

FamilyTree _cardTree({bool spouseDeceased = false}) => testTree(
  id: spouseDeceased ? 'card-theme-deceased-spouse' : 'card-theme',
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
      lifeStatus: PersonLifeStatus.deceased,
      deathDate: PartialDate.year(2020),
    ),
    Person(
      id: PersonId('mom'),
      displayName: 'الأم',
      sex: PersonSex.female,
      birthDate: PartialDate.year(1955),
    ),
    Person(
      id: PersonId('bro'),
      displayName: 'الأخ',
      sex: PersonSex.male,
      birthDate: PartialDate.year(1985),
      photoRef: 'synthetic-photo',
    ),
    Person(
      id: PersonId('wife'),
      displayName: 'الزوجة',
      sex: PersonSex.female,
      birthDate: PartialDate.year(1982),
      lifeStatus: spouseDeceased
          ? PersonLifeStatus.deceased
          : PersonLifeStatus.alive,
      deathDate: spouseDeceased ? PartialDate.year(2021) : null,
    ),
    Person(
      id: PersonId('kid'),
      displayName: 'الابن',
      sex: PersonSex.male,
      birthDate: PartialDate.year(2010),
    ),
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

BoxDecoration _ringDecoration(
  WidgetTester tester,
  TreeLayout layout,
  String id,
) {
  final String occurrence = _occurrence(layout, id).occurrenceId.value;
  final DecoratedBox box = tester.widget<DecoratedBox>(
    find.byKey(ValueKey<String>('tree-card-ring-$occurrence')),
  );
  return box.decoration as BoxDecoration;
}

void main() {
  testWidgets('light tree card states use the 0042 literal table and shadows', (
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

    // Unified normal card: ivory fill, neutral border, light shadow.
    final Finder broCard = _cardFinder(layout, 'bro');
    expect(tester.getSize(broCard), const Size(136, 76));
    final BoxDecoration regular = _surface(tester, broCard);
    expect(regular.color, const Color(0xFFFFFCF5));
    expect(regular.borderRadius, BorderRadius.circular(14));
    expect(
      regular.border,
      Border.all(color: const Color(0xFF7C7260), width: 1.5),
    );
    expect(regular.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x140B2A3A), blurRadius: 12, offset: Offset(0, 4)),
    ]);
    final RoundedRectangleBorder regularMaterialShape =
        _material(tester, broCard).shape! as RoundedRectangleBorder;
    expect(regularMaterialShape.side, BorderSide.none);
    expect(_material(tester, broCard).color, Colors.transparent);
    expect(
      _text(tester, layout, 'tree-card-name', 'bro').style?.color,
      const Color(0xFF082F49),
    );
    expect(
      _text(tester, layout, 'tree-card-name', 'bro').style?.fontWeight,
      FontWeight.w700,
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'bro').style?.color,
      const Color(0xFF082F49),
    );
    expect(
      _text(tester, layout, 'tree-card-relation', 'bro').style?.fontWeight,
      FontWeight.w700,
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'bro').style?.color,
      const Color(0xFF5B6472),
    );

    // Center card: navy fill, gold border and deeper shadow.
    final Finder meCard = _cardFinder(layout, 'me');
    final BoxDecoration center = _surface(tester, meCard);
    expect(center.color, const Color(0xFF1E3A8A));
    expect(
      center.border,
      Border.all(color: const Color(0xFFB5840A), width: 2.4),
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

    // Spouse of the center: light gold fill + gold border.
    final BoxDecoration spouse = _surface(tester, _cardFinder(layout, 'wife'));
    expect(spouse.color, const Color(0xFFF7E7B4));
    expect(
      spouse.border,
      Border.all(color: const Color(0xFF8A6A12), width: 2.4),
    );
    expect(
      _text(tester, layout, 'tree-card-name', 'wife').style?.color,
      const Color(0xFF082F49),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'wife').style?.color,
      const Color(0xFF5B6472),
    );

    // Deceased non-spouse: gray fill + neutral border, years always visible.
    final BoxDecoration deceased = _surface(tester, _cardFinder(layout, 'dad'));
    expect(deceased.color, const Color(0xFFE4E1DA));
    expect(
      deceased.border,
      Border.all(color: const Color(0xFF7C7260), width: 1.5),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'dad').style?.color,
      const Color(0xFF4B5563),
    );
    expect(
      find.byKey(
        ValueKey<String>(
          'tree-card-lifespan-${_occurrence(layout, 'dad').occurrenceId.value}',
        ),
      ),
      findsOneWidget,
    );

    // Highlight is a ring over the unchanged fill, not a new fill color.
    expect(controller.openExplanation(PersonId('dad')), isTrue);
    await tester.pumpAndSettle();
    final Finder dadCard = _cardFinder(layout, 'dad');
    expect(tester.widget<TreePersonCard>(dadCard).isHighlighted, isTrue);
    expect(tester.widget<TreePersonCard>(dadCard).isCenter, isFalse);
    final BoxDecoration highlighted = _surface(tester, dadCard);
    expect(highlighted.color, const Color(0xFFE4E1DA));
    expect(
      _ringDecoration(tester, layout, 'dad').border,
      Border.all(color: const Color(0xFF3730A3), width: 2.5),
    );
    expect(
      _ringDecoration(tester, layout, 'dad').borderRadius,
      BorderRadius.circular(16),
    );
    expect(_ringDecoration(tester, layout, 'dad').color, isNull);
    expect(tester.widget<TreePersonCard>(meCard).isCenter, isTrue);
    expect(_surface(tester, meCard).color, const Color(0xFF1E3A8A));

    // Contrast table on actual fills: text >= 4.5, borders/icons/rings >= 3.
    for (final (String role, Color background, Color foreground, double min)
        in <(String, Color, Color, double)>[
          (
            'regular name',
            const Color(0xFFFFFCF5),
            const Color(0xFF082F49),
            4.5,
          ),
          (
            'regular years',
            const Color(0xFFFFFCF5),
            const Color(0xFF5B6472),
            4.5,
          ),
          (
            'center white',
            const Color(0xFF1E3A8A),
            const Color(0xFFFFFFFF),
            4.5,
          ),
          (
            'center years',
            const Color(0xFF1E3A8A),
            const Color(0xFFD8ECF5),
            4.5,
          ),
          (
            'spouse name',
            const Color(0xFFF7E7B4),
            const Color(0xFF082F49),
            4.5,
          ),
          (
            'spouse years',
            const Color(0xFFF7E7B4),
            const Color(0xFF5B6472),
            4.5,
          ),
          (
            'deceased name',
            const Color(0xFFE4E1DA),
            const Color(0xFF082F49),
            4.5,
          ),
          (
            'deceased years',
            const Color(0xFFE4E1DA),
            const Color(0xFF4B5563),
            4.5,
          ),
          (
            'regular border',
            const Color(0xFFFFFCF5),
            const Color(0xFF7C7260),
            3,
          ),
          (
            'center border',
            const Color(0xFF1E3A8A),
            const Color(0xFFB5840A),
            3,
          ),
          (
            'spouse border',
            const Color(0xFFF7E7B4),
            const Color(0xFF8A6A12),
            3,
          ),
          (
            'highlight ring',
            const Color(0xFFFFFCF5),
            const Color(0xFF3730A3),
            3,
          ),
          ('search ring', const Color(0xFFFFFCF5), const Color(0xFF0F766E), 3),
        ]) {
      expect(
        _contrast(background, foreground),
        greaterThanOrEqualTo(min),
        reason: role,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark tree card states use the 0042 literal table', (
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

    final BoxDecoration regular = _surface(tester, _cardFinder(layout, 'bro'));
    expect(regular.color, const Color(0xFF1E293B));
    expect(regular.borderRadius, BorderRadius.circular(14));
    expect(
      regular.border,
      Border.all(color: const Color(0xFF64748B), width: 1.5),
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
      const Color(0xFFF1F5F9),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'bro').style?.color,
      const Color(0xFF94A3B8),
    );

    final BoxDecoration center = _surface(tester, _cardFinder(layout, 'me'));
    expect(center.color, const Color(0xFF1E3A8A));
    expect(
      center.border,
      Border.all(color: const Color(0xFFF2C230), width: 2.4),
    );
    expect(center.boxShadow, const <BoxShadow>[
      BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 5)),
    ]);
    expect(
      _text(tester, layout, 'tree-card-name', 'me').style?.color,
      const Color(0xFFFFFFFF),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'me').style?.color,
      const Color(0xFFD8ECF5),
    );

    final BoxDecoration spouse = _surface(tester, _cardFinder(layout, 'wife'));
    expect(spouse.color, const Color(0xFF3B3118));
    expect(
      spouse.border,
      Border.all(color: const Color(0xFFF2C230), width: 2.4),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'wife').style?.color,
      const Color(0xFFE7D9A8),
    );

    final BoxDecoration deceased = _surface(tester, _cardFinder(layout, 'dad'));
    expect(deceased.color, const Color(0xFF2A2F36));
    expect(
      deceased.border,
      Border.all(color: const Color(0xFF94A3B8), width: 1.5),
    );
    expect(
      _text(tester, layout, 'tree-card-lifespan', 'dad').style?.color,
      const Color(0xFFCBD5E1),
    );

    expect(controller.openExplanation(PersonId('dad')), isTrue);
    await tester.pumpAndSettle();
    expect(
      _surface(tester, _cardFinder(layout, 'dad')).color,
      const Color(0xFF2A2F36),
    );
    expect(
      _ringDecoration(tester, layout, 'dad').border,
      Border.all(color: const Color(0xFFFDE68A), width: 2.5),
    );

    for (final (String role, Color background, Color foreground, double min)
        in <(String, Color, Color, double)>[
          (
            'regular name',
            const Color(0xFF1E293B),
            const Color(0xFFF1F5F9),
            4.5,
          ),
          (
            'regular years',
            const Color(0xFF1E293B),
            const Color(0xFF94A3B8),
            4.5,
          ),
          (
            'center white',
            const Color(0xFF1E3A8A),
            const Color(0xFFFFFFFF),
            4.5,
          ),
          (
            'center years',
            const Color(0xFF1E3A8A),
            const Color(0xFFD8ECF5),
            4.5,
          ),
          (
            'spouse name',
            const Color(0xFF3B3118),
            const Color(0xFFF1F5F9),
            4.5,
          ),
          (
            'spouse years',
            const Color(0xFF3B3118),
            const Color(0xFFE7D9A8),
            4.5,
          ),
          (
            'deceased name',
            const Color(0xFF2A2F36),
            const Color(0xFFF1F5F9),
            4.5,
          ),
          (
            'deceased years',
            const Color(0xFF2A2F36),
            const Color(0xFFCBD5E1),
            4.5,
          ),
          (
            'regular border',
            const Color(0xFF1E293B),
            const Color(0xFF64748B),
            3,
          ),
          (
            'center border',
            const Color(0xFF1E3A8A),
            const Color(0xFFF2C230),
            3,
          ),
          (
            'spouse border',
            const Color(0xFF3B3118),
            const Color(0xFFF2C230),
            3,
          ),
          (
            'deceased border',
            const Color(0xFF2A2F36),
            const Color(0xFF94A3B8),
            3,
          ),
          (
            'highlight ring',
            const Color(0xFF1E293B),
            const Color(0xFFFDE68A),
            3,
          ),
          ('search ring', const Color(0xFF1E293B), const Color(0xFF5EEAD4), 3),
        ]) {
      expect(
        _contrast(background, foreground),
        greaterThanOrEqualTo(min),
        reason: role,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'deceased spouse takes gray fill and keeps the gold spouse border',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final ThemeMode mode in <ThemeMode>[
        ThemeMode.light,
        ThemeMode.dark,
      ]) {
        final bool isDark = mode == ThemeMode.dark;
        final FamilyTree tree = _cardTree(spouseDeceased: true);
        final TreeController controller = TreeController(
          tree: tree,
          initialCenterId: PersonId('me'),
        );
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _wrap(
            TreeScreen(tree: tree, controller: controller),
            themeMode: mode,
          ),
        );
        await tester.pumpAndSettle();
        final TreeLayout layout = controller.layout;
        final BoxDecoration surface = _surface(
          tester,
          _cardFinder(layout, 'wife'),
        );
        expect(
          surface.color,
          isDark ? const Color(0xFF2A2F36) : const Color(0xFFE4E1DA),
        );
        expect(
          surface.border,
          Border.all(
            color: isDark ? const Color(0xFFF2C230) : const Color(0xFF8A6A12),
            width: 2.4,
          ),
        );
        expect(
          _text(tester, layout, 'tree-card-lifespan', 'wife').style?.color,
          isDark ? const Color(0xFFCBD5E1) : const Color(0xFF4B5563),
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'branch collapse controls and indicators use the mandated light and dark colors',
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
      TreeLayout layout = controller.layout;

      final String meCollapse = _collapseKey(layout, 'me');
      expect(
        tester.getSize(find.byKey(ValueKey<String>(meCollapse))),
        const Size(48, 48),
      );
      // Collapse overlays are siblings of the card, never inside the card.
      expect(
        find.descendant(
          of: _cardFinder(layout, 'me'),
          matching: find.byKey(ValueKey<String>(meCollapse)),
        ),
        findsNothing,
      );
      Icon icon = tester.widget<Icon>(_iconIn(meCollapse));
      expect(icon.icon, Icons.keyboard_arrow_up_rounded);
      expect(icon.size, 14);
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
      expect(collapseSemantics.properties.label, 'طيّ فرع أنا');

      // Non-center branch (wife) collapse color in light.
      final String wifeCollapse = _collapseKey(layout, 'wife');
      icon = tester.widget<Icon>(_iconIn(wifeCollapse));
      expect(icon.color, const Color(0xFF0B5E73));

      await tester.tap(find.byKey(ValueKey<String>(wifeCollapse)));
      await tester.pumpAndSettle();
      layout = controller.layout;
      expect(controller.centerId, PersonId('me'));
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('wife')});
      final String wifeIndicator = _indicatorKey(layout, 'wife');
      expect(find.byKey(ValueKey<String>(wifeIndicator)), findsOneWidget);
      final Semantics expandSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(ValueKey<String>(wifeCollapse)),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(expandSemantics.properties.toggled, isTrue);
      expect(expandSemantics.properties.label, 'فتح فرع الزوجة');
      final Semantics indicatorSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(ValueKey<String>(wifeIndicator)),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(indicatorSemantics.properties.label, 'فرع مطوي — ١');
      final DecoratedBox indicatorBox = tester.widget<DecoratedBox>(
        find.byKey(ValueKey<String>(wifeIndicator)),
      );
      expect(
        (indicatorBox.decoration as BoxDecoration).color,
        const Color(0xFF7A5200),
      );
      icon = tester.widget<Icon>(_iconIn(wifeIndicator));
      expect(icon.icon, Icons.account_tree_rounded);
      expect(icon.color, const Color(0xFFFFE08A));
      icon = tester.widget<Icon>(_iconIn(_collapseKey(layout, 'wife')));
      expect(icon.icon, Icons.keyboard_arrow_down_rounded);
      expect(icon.color, const Color(0xFF7A5200));

      await tester.tap(
        find.byKey(ValueKey<String>(_collapseKey(layout, 'wife'))),
      );
      await tester.pumpAndSettle();
      layout = controller.layout;

      await tester.tap(find.byKey(ValueKey<String>(meCollapse)));
      await tester.pumpAndSettle();
      layout = controller.layout;
      final String meIndicator = _indicatorKey(layout, 'me');
      expect(find.byKey(ValueKey<String>(meIndicator)), findsOneWidget);
      final DecoratedBox meIndicatorBox = tester.widget<DecoratedBox>(
        find.byKey(ValueKey<String>(meIndicator)),
      );
      expect(
        (meIndicatorBox.decoration as BoxDecoration).color,
        const Color(0xFFFFE08A),
      );
      icon = tester.widget<Icon>(_iconIn(meIndicator));
      expect(icon.color, const Color(0xFF102625));
      icon = tester.widget<Icon>(_iconIn(meCollapse));
      expect(icon.icon, Icons.keyboard_arrow_down_rounded);
      expect(icon.color, const Color(0xFFFFE08A));

      // Dark mode colors on fresh trees.
      for (final String personId in <String>['me', 'wife']) {
        final TreeController darkController = TreeController(
          tree: tree,
          initialCenterId: PersonId('me'),
        );
        addTearDown(darkController.dispose);
        await tester.pumpWidget(
          _wrap(
            TreeScreen(tree: tree, controller: darkController),
            themeMode: ThemeMode.dark,
          ),
        );
        await tester.pumpAndSettle();
        final TreeLayout darkLayout = darkController.layout;
        final String collapseKey = _collapseKey(darkLayout, personId);
        icon = tester.widget<Icon>(_iconIn(collapseKey));
        expect(
          icon.color,
          personId == 'me' ? const Color(0xFFA6E2B2) : const Color(0xFFF2C230),
        );
        await tester.tap(find.byKey(ValueKey<String>(collapseKey)));
        await tester.pumpAndSettle();
        final TreeLayout collapsedLayout = darkController.layout;
        final String collapsedKey = _collapseKey(collapsedLayout, personId);
        icon = tester.widget<Icon>(_iconIn(collapsedKey));
        expect(
          icon.color,
          personId == 'me' ? const Color(0xFFFFFFFF) : const Color(0xFFFFE08A),
        );
        final DecoratedBox indicator = tester.widget<DecoratedBox>(
          find.byKey(
            ValueKey<String>(_indicatorKey(collapsedLayout, personId)),
          ),
        );
        expect(
          (indicator.decoration as BoxDecoration).color,
          const Color(0xFFF2C230),
        );
        expect(
          tester
              .widget<Icon>(_iconIn(_indicatorKey(collapsedLayout, personId)))
              .color,
          const Color(0xFF102625),
        );
      }
    },
  );

  testWidgets(
    'repeat badge uses the 0042 colors and cards avoid chrome icons',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FamilyTree tree = multiMarriageTree();
      for (final ThemeMode mode in <ThemeMode>[
        ThemeMode.light,
        ThemeMode.dark,
      ]) {
        final bool isDark = mode == ThemeMode.dark;
        final TreeController controller = TreeController(
          tree: tree,
          initialCenterId: PersonId('g1'),
        );
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _wrap(
            TreeScreen(tree: tree, controller: controller),
            themeMode: mode,
          ),
        );
        await tester.pumpAndSettle();
        final TreeLayout layout = controller.layout;
        expect(
          find.byKey(const ValueKey<String>('same-person-f1')),
          findsNWidgets(2),
        );
        expect(find.byType(PersonAvatar), findsNothing);
        expect(find.byType(AppIconChip), findsNothing);
        for (final NodePosition occurrence in layout.occurrencesOf(
          PersonId('f1'),
        )) {
          final Finder badge = find.byKey(
            ValueKey<String>(
              'tree-card-repeat-${occurrence.occurrenceId.value}',
            ),
          );
          expect(badge, findsOneWidget);
          final DecoratedBox box = tester.widget<DecoratedBox>(badge);
          final BoxDecoration decoration = box.decoration as BoxDecoration;
          expect(
            decoration.color,
            isDark ? const Color(0xFFF1F5F9) : const Color(0xFF082F49),
          );
          expect(
            decoration.border,
            Border.all(
              color: isDark ? const Color(0xFF0B1220) : const Color(0xFFFFFCF5),
              width: 1,
            ),
          );
          final Icon link = tester.widget<Icon>(
            find.descendant(
              of: badge,
              matching: find.byIcon(Icons.link_rounded),
            ),
          );
          expect(link.size, 10);
          expect(
            link.color,
            isDark ? const Color(0xFF0B1220) : const Color(0xFFFFFFFF),
          );
          final Text count = tester.widget<Text>(
            find.descendant(of: badge, matching: find.byType(Text)),
          );
          expect(
            count.style?.color,
            isDark ? const Color(0xFF0B1220) : const Color(0xFFFFFFFF),
          );
          final Finder cardFinder = find.byKey(
            ValueKey<String>('tree-card-${occurrence.occurrenceId.value}'),
          );
          expect(find.text('نفس الشخص'), findsNothing);
          final List<Semantics> cardSemantics = tester
              .widgetList<Semantics>(
                find.descendant(
                  of: cardFinder,
                  matching: find.byType(Semantics),
                ),
              )
              .toList();
          expect(
            cardSemantics.any(
              (Semantics semantics) =>
                  (semantics.properties.label?.contains('نفس الشخص') ??
                      false) &&
                  (semantics.properties.label?.contains(
                        'يظهر في ١ مواضع أخرى',
                      ) ??
                      false),
            ),
            isTrue,
            reason: 'repeat badge semantics keeps the label and count phrase',
          );
          for (final Icon icon in tester.widgetList<Icon>(
            find.descendant(
              of: find.byKey(
                ValueKey<String>('tree-card-${occurrence.occurrenceId.value}'),
              ),
              matching: find.byType(Icon),
            ),
          )) {
            expect(icon.icon, Icons.link_rounded);
          }
        }
        expect(tester.takeException(), isNull);
      }
    },
  );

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
      expect(find.byType(AppIconChip), findsNothing);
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
      final List<IconData> allowedIcons = <IconData>[
        Icons.keyboard_arrow_up_rounded,
        Icons.keyboard_arrow_down_rounded,
        Icons.account_tree_rounded,
        Icons.link_rounded,
      ];
      for (final NodePosition node in layout.nodes) {
        final Finder card = find.byKey(
          ValueKey<String>('tree-card-${node.occurrenceId.value}'),
        );
        expect(
          find.descendant(of: card, matching: find.byType(PersonAvatar)),
          findsNothing,
        );
        expect(
          find.descendant(of: card, matching: find.byType(AppIconChip)),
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
          expect(allowedIcons.contains(icon.icon), isTrue);
        }
      }
      expect(
        find.byKey(ValueKey<String>('person-avatar-photo-bro')),
        findsNothing,
      );

      // Open explanation: icon set in the canvas stays restricted to the
      // permitted branch/link icons and never adds explanation or avatar art.
      expect(controller.openExplanation(PersonId('dad')), isTrue);
      await tester.pumpAndSettle();
      for (final Icon icon in tester.widgetList<Icon>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('tree-panel')),
          matching: find.byType(Icon),
        ),
      )) {
        expect(allowedIcons.contains(icon.icon), isTrue);
      }
      expect(tester.takeException(), isNull);
    },
  );
}
