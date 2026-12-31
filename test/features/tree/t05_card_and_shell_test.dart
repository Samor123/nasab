import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/settings_page.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/layout/node_position.dart';
import 'package:nasab/domain/layout/tree_layout.dart';
import 'package:nasab/features/tree/state/tree_controller.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/design/app_design.dart';

import '../../support/layout_fixtures.dart';
import '../../support/t05_layout_fixtures.dart';

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
}) => MaterialApp(
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  themeMode: themeMode,
  home: Scaffold(body: child),
);

NodePosition _primary(TreeLayout layout, String id) =>
    layout.primaryOccurrenceOf(PersonId(id))!;

Finder _card(TreeLayout layout, String id) => find.byKey(
  ValueKey<String>('tree-card-${_primary(layout, id).occurrenceId.value}'),
);

BoxDecoration _cardSurface(WidgetTester tester, Finder card) {
  final DecoratedBox box = tester.widget<DecoratedBox>(
    find.descendant(of: card, matching: find.byType(DecoratedBox)).first,
  );
  return box.decoration as BoxDecoration;
}

void main() {
  testWidgets(
    'card is 136x76 with three lines and name never shrinks below 13',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final tree = ownerCoreScenarioTree();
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

      final Finder meCard = _card(layout, 'me');
      expect(tester.getSize(meCard), const Size(136, 76));
      final NodePosition me = _primary(layout, 'me');
      final Finder name = find.byKey(
        ValueKey<String>('tree-card-name-${me.occurrenceId.value}'),
      );
      final Text nameText = tester.widget<Text>(name);
      expect(nameText.style?.fontSize, greaterThanOrEqualTo(13));
      expect(nameText.style?.fontWeight, FontWeight.w700);
      expect(nameText.maxLines, 2);
      expect(nameText.softWrap, isTrue);
      final Element nameElement = tester.element(name);
      final Key cardKey = ValueKey<String>(
        'tree-card-${me.occurrenceId.value}',
      );
      bool fittedInsideCard = false;
      nameElement.visitAncestorElements((Element ancestor) {
        if (ancestor.widget.key == cardKey) {
          return false;
        }
        if (ancestor.widget is FittedBox) {
          fittedInsideCard = true;
        }
        return true;
      });
      expect(fittedInsideCard, isFalse);

      final Finder relation = find.byKey(
        ValueKey<String>('tree-card-relation-${me.occurrenceId.value}'),
      );
      final Text relationText = tester.widget<Text>(relation);
      expect(relationText.style?.fontWeight, FontWeight.w700);
      expect(relationText.style?.color, const Color(0xFFFFFFFF));
      expect(
        find.byKey(
          ValueKey<String>('tree-card-lifespan-${me.occurrenceId.value}'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'card state priority, spouse, deceased, repeated badge and years rules',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final tree = ownerCoreScenarioTree();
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

      // Center: navy fill + gold border.
      final BoxDecoration center = _cardSurface(tester, _card(layout, 'me'));
      expect(center.color, const Color(0xFF1E3A8A));
      expect(
        center.border,
        Border.all(color: const Color(0xFFB5840A), width: 2.4),
      );

      // Spouse: light gold fill + gold border.
      final BoxDecoration spouse = _cardSurface(tester, _card(layout, 'wife'));
      expect(spouse.color, const Color(0xFFF7E7B4));
      expect(
        spouse.border,
        Border.all(color: const Color(0xFF8A6A12), width: 2.4),
      );

      // Deceased normal card: calm gray fill, years always visible.
      final BoxDecoration deceased = _cardSurface(
        tester,
        _card(layout, 'father'),
      );
      expect(deceased.color, const Color(0xFFE4E1DA));
      expect(
        deceased.border,
        Border.all(color: const Color(0xFF7C7260), width: 1.5),
      );
      final NodePosition father = _primary(layout, 'father');
      final Finder fatherYears = find.byKey(
        ValueKey<String>('tree-card-lifespan-${father.occurrenceId.value}'),
      );
      expect(fatherYears, findsOneWidget);
      // Normal living card: unified ivory, neutral border.
      final BoxDecoration normal = _cardSurface(
        tester,
        _card(layout, 'mother'),
      );
      expect(normal.color, const Color(0xFFFFFCF5));
      expect(
        normal.border,
        Border.all(color: const Color(0xFF7C7260), width: 1.5),
      );

      // Distinct fill set is at most ivory, navy, light gold plus deceased gray.
      final Set<int> fills = <int>{
        for (final NodePosition node in layout.nodes)
          (_cardSurface(
                    tester,
                    find.byKey(
                      ValueKey<String>('tree-card-${node.occurrenceId.value}'),
                    ),
                  ).color ??
                  const Color(0x00000000))
              .toARGB32(),
      };
      expect(
        fills.difference(<int>{
          const Color(0xFFFFFCF5).toARGB32(),
          const Color(0xFF1E3A8A).toARGB32(),
          const Color(0xFFF7E7B4).toARGB32(),
          const Color(0xFFE4E1DA).toARGB32(),
        }),
        isEmpty,
      );

      // Overview zoom: living years hidden alone, title opacity stays >=0.9,
      // deceased years remain visible.
      controller.setZoom(0.5);
      await tester.pumpAndSettle();
      final NodePosition mother = _primary(layout, 'mother');
      expect(
        find.byKey(
          ValueKey<String>('tree-card-lifespan-${mother.occurrenceId.value}'),
        ),
        findsNothing,
      );
      expect(
        find.byKey(
          ValueKey<String>('tree-card-lifespan-${father.occurrenceId.value}'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          ValueKey<String>('tree-card-name-${mother.occurrenceId.value}'),
        ),
        findsOneWidget,
      );
      final Opacity titleOpacity = tester.widget<Opacity>(
        find.byKey(
          ValueKey<String>('tree-card-detail-${mother.occurrenceId.value}'),
        ),
      );
      expect(titleOpacity.opacity, greaterThanOrEqualTo(0.9));
      expect(tester.takeException(), isNull);

      // Repeated person: corner link badge with +M and semantics only.
      final repeated = multiMarriageTree();
      final TreeController repeatedController = TreeController(
        tree: repeated,
        initialCenterId: PersonId('g1'),
      );
      addTearDown(repeatedController.dispose);
      await tester.pumpWidget(
        _wrap(TreeScreen(tree: repeated, controller: repeatedController)),
      );
      await tester.pumpAndSettle();
      final TreeLayout repeatedLayout = repeatedController.layout;
      expect(
        find.byKey(const ValueKey<String>('same-person-f1')),
        findsNWidgets(2),
      );
      expect(find.text('نفس الشخص'), findsNothing);
      for (final NodePosition occurrence in repeatedLayout.occurrencesOf(
        PersonId('f1'),
      )) {
        final Finder badge = find.byKey(
          ValueKey<String>('tree-card-repeat-${occurrence.occurrenceId.value}'),
        );
        expect(badge, findsOneWidget);
        expect(
          find.descendant(of: badge, matching: find.byIcon(Icons.link_rounded)),
          findsOneWidget,
        );
        final RenderParagraph label = tester.renderObject(
          find.descendant(of: badge, matching: find.byType(Text)),
        );
        expect(label.text.toPlainText(), contains('١'));
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'collapse chevron is a 48x48 overlay on the bottom edge and shows a person count',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final tree = ownerCoreScenarioTree();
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
      final NodePosition me = _primary(layout, 'me');
      final String collapseKey = 'tree-card-collapse-${me.occurrenceId.value}';
      final Finder collapse = find.byKey(ValueKey<String>(collapseKey));
      expect(collapse, findsOneWidget);
      expect(tester.getSize(collapse), const Size(48, 48));
      expect(
        find.descendant(
          of: _card(layout, 'me'),
          matching: find.byKey(ValueKey<String>(collapseKey)),
        ),
        findsNothing,
      );
      final Semantics semantics = tester.widget<Semantics>(
        find.ancestor(of: collapse, matching: find.byType(Semantics)).first,
      );
      expect(semantics.properties.button, isTrue);
      expect(semantics.properties.toggled, isFalse);
      await tester.tap(collapse);
      await tester.pumpAndSettle();
      expect(controller.centerId, PersonId('me'));
      expect(controller.collapsedPersonIds, <PersonId>{PersonId('me')});
      // Hidden distinct people are the two children; collapsed indicator shows count.
      final Finder indicator = find.byKey(
        ValueKey<String>('tree-collapsed-indicator-${me.occurrenceId.value}'),
      );
      expect(indicator, findsOneWidget);
      expect(find.textContaining('٢'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'palette setting is removed, background is plain and legacy prefs tolerated',
    (WidgetTester tester) async {
      final AppDesignColors light = AppDesignColors.light();
      final AppDesignColors dark = AppDesignColors.dark();
      expect(light.plainBackground, const Color(0xFFEFEAE0));
      expect(dark.plainBackground, const Color(0xFF0B1220));
      expect(light.cardFill(personIdValue: 'p1'), const Color(0xFFFFFCF5));
      expect(light.cardFill(personIdValue: 'p2'), const Color(0xFFFFFCF5));
      expect(dark.cardFill(personIdValue: 'p1'), const Color(0xFF1E293B));

      await tester.pumpWidget(
        _wrap(const AppBackground(), themeMode: ThemeMode.light),
      );
      final DecoratedBox background = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey<String>('app-background')),
      );
      final BoxDecoration decoration = background.decoration as BoxDecoration;
      expect(decoration.color, const Color(0xFFEFEAE0));
      expect(decoration.gradient, isNull);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('app-background-clouds')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('app-background-glow-warm')),
        findsNothing,
      );

      final AppPreferences legacy = AppPreferences.fromJson(<String, dynamic>{
        'language': 'english',
        'themeMode': 'dark',
        'cardPalette': 'teal',
      });
      expect(legacy.language, AppLanguage.english);
      expect(legacy.themeMode, ThemeMode.dark);
      expect(legacy.toJson(), <String, String>{
        'language': 'english',
        'themeMode': 'dark',
      });

      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          SettingsPage(preferences: controller, paintBackground: false),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('settingsCardPaletteSection')),
        findsNothing,
      );
      expect(find.text('ألوان البطاقات'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('page-settings')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
