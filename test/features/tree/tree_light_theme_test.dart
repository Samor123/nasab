import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/relationships/widgets/relationship_explanation_panel.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/design/app_design.dart';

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

TreeScreen _explainable(FamilyTree tree, {PersonId? center}) => TreeScreen(
  tree: tree,
  initialCenterId: center,
  explanationPanelBuilder: (
    BuildContext context,
    RelationExplanationViewData data,
  ) => RelationshipExplanationPanel(data: data),
);

void main() {
  test('light theme uses the Vocas palette and card theme', () {
    final ThemeData theme = AppTheme.light;
    final ColorScheme scheme = theme.colorScheme;

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(scheme.surface, const Color(0xFFFFFFFF));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFEEFAFF));
    expect(theme.scaffoldBackgroundColor, isNot(const Color(0xFFA6D2EE)));
    expect(scheme.onSurface, const Color(0xFF082F49));
    expect(scheme.onSurfaceVariant, const Color(0xFF475569));
    expect(scheme.primary, const Color(0xFF4F46E5));
    expect(scheme.secondary, const Color(0xFF06B6D4));
    expect(scheme.tertiary, const Color(0xFF0E7490));
    expect(scheme.outline, const Color(0xFF64748B));
    expect(scheme.outlineVariant, const Color(0xFFCBD5E1));

    final CardThemeData card = theme.cardTheme;
    expect(card.color, const Color(0xFFDCFCE7));
    expect(card.elevation, 0);
    expect(card.shadowColor, Colors.transparent);
    expect(card.surfaceTintColor, Colors.transparent);
    expect(card.margin, EdgeInsets.zero);
    expect(theme.dialogTheme.backgroundColor, Colors.transparent);
    expect(theme.bottomSheetTheme.backgroundColor, const Color(0xFFFFFFFF));
    final RoundedRectangleBorder cardShape =
        card.shape! as RoundedRectangleBorder;
    expect(cardShape.borderRadius, BorderRadius.circular(26));
    expect(
      cardShape.side,
      const BorderSide(color: Color(0xFFFFFFFF), width: 2),
    );

    final NavigationBarThemeData nav = theme.navigationBarTheme;
    expect(nav.backgroundColor, Colors.transparent);
    expect(nav.indicatorColor, Colors.transparent);
    expect(nav.surfaceTintColor, Colors.transparent);
    expect(nav.elevation, 0);
    final TextStyle selectedLabel = nav.labelTextStyle!.resolve(<WidgetState>{
      WidgetState.selected,
    })!;
    final TextStyle unselectedLabel = nav.labelTextStyle!.resolve(
      <WidgetState>{},
    )!;
    expect(selectedLabel.color, const Color(0xFF3730A3));
    expect(selectedLabel.fontWeight, FontWeight.w800);
    expect(unselectedLabel.color, const Color(0xFF475569));
    expect(unselectedLabel.fontWeight, FontWeight.w600);
  });

  test(
    'dark theme uses the Vocas dark palette and rejects the legacy night',
    () {
      final ThemeData theme = AppTheme.dark;
      final ColorScheme s = theme.colorScheme;

      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF0B1220));
      expect(theme.scaffoldBackgroundColor, isNot(const Color(0xFF071A1A)));
      expect(s.surface, const Color(0xFF111827));
      expect(s.onSurface, const Color(0xFFF1F5F9));
      expect(s.onSurfaceVariant, const Color(0xFFA9B7C9));
      expect(s.surfaceContainerHighest, const Color(0xFF1E293B));
      expect(s.outline, const Color(0xFF94A3B8));
      expect(s.outlineVariant, const Color(0xFF475569));
      expect(s.primary, const Color(0xFFA5B4FC));
      expect(s.onPrimary, const Color(0xFF0B1220));
      expect(s.secondary, const Color(0xFF67E8F9));
      expect(s.onSecondary, const Color(0xFF0B1220));
      expect(s.tertiary, const Color(0xFF2DD4BF));
      expect(s.onTertiary, const Color(0xFF0B1220));

      expect(theme.appBarTheme.backgroundColor, const Color(0xFF111827));
      expect(theme.appBarTheme.foregroundColor, const Color(0xFFF1F5F9));
      expect(theme.appBarTheme.elevation, 0);
      expect(theme.appBarTheme.scrolledUnderElevation, 0);
      expect(theme.appBarTheme.centerTitle, isTrue);

      final CardThemeData card = theme.cardTheme;
      expect(card.color, const Color(0xFF0F2E22));
      expect(card.elevation, 0);
      expect(card.shadowColor, Colors.transparent);
      expect(card.margin, EdgeInsets.zero);
      expect(theme.dialogTheme.backgroundColor, Colors.transparent);
      expect(theme.bottomSheetTheme.backgroundColor, const Color(0xFF111827));
      final RoundedRectangleBorder cardShape =
          card.shape! as RoundedRectangleBorder;
      expect(cardShape.borderRadius, BorderRadius.circular(26));
      expect(
        cardShape.side,
        const BorderSide(color: Color(0xFF334155), width: 2),
      );

      expect(theme.dividerTheme.color, const Color(0xFF475569));
      expect(
        theme.radioTheme.fillColor!.resolve(<WidgetState>{
          WidgetState.selected,
        }),
        const Color(0xFFA5B4FC),
      );
      expect(
        theme.radioTheme.fillColor!.resolve(<WidgetState>{}),
        const Color(0xFFA9B7C9),
      );
      expect(
        theme.navigationBarTheme.labelTextStyle!.resolve(<WidgetState>{
          WidgetState.selected,
        })!.color,
        const Color(0xFFA5B4FC),
      );
    },
  );

  test('light key text pairs pass WCAG AA and edges contrast the new page', () {
    final ThemeData theme = AppTheme.light;
    final ColorScheme s = theme.colorScheme;
    final List<(String, Color, Color)> pairs = <(String, Color, Color)>[
      ('primary', s.primary, s.onPrimary),
      ('secondary', s.secondary, s.onSecondary),
      ('secondaryContainer', s.secondaryContainer, s.onSecondaryContainer),
      ('primaryContainer', s.primaryContainer, s.onPrimaryContainer),
      ('tertiary', s.tertiary, s.onTertiary),
      ('tertiaryContainer', s.tertiaryContainer, s.onTertiaryContainer),
      ('surface', s.surface, s.onSurface),
      ('surfaceVariant', s.surface, s.onSurfaceVariant),
      ('surfaceContainerLow', s.surfaceContainerLow, s.onSurface),
      ('surfaceContainerLowest', s.surfaceContainerLowest, s.onSurface),
      ('error', s.error, s.onError),
    ];
    for (final (String role, Color background, Color foreground) in pairs) {
      expect(
        _contrast(background, foreground),
        greaterThanOrEqualTo(4.5),
        reason: role,
      );
    }
    final AppDesignColors design = AppDesignColors.light(CardColorPalette.auto);
    for (final Color background in <Color>[
      ...design.pageGradient,
      ...List<Color>.generate(10, design.paletteFill),
    ]) {
      for (final (String role, Color edge, double alpha)
          in <(String, Color, double)>[
            ('parent edge', design.parentEdge, 1),
            ('union edge', design.unionEdge, 1),
            ('ended union edge', design.unionEdge, 0.6),
            ('non-lineage edge', design.nonLineageEdge, 1),
            ('highlight edge', design.highlightEdge, 1),
          ]) {
        final Color effective = alpha == 1
            ? edge
            : Color.alphaBlend(edge.withValues(alpha: alpha), background);
        expect(
          _contrast(effective, background),
          greaterThanOrEqualTo(3),
          reason: '$role on $background',
        );
      }
    }
  });

  testWidgets('tree toolbar uses the Vocas gradient in both themes', (
    WidgetTester tester,
  ) async {
    final FamilyTree tree = multiMarriageTree();

    await tester.pumpWidget(_wrap(_explainable(tree, center: PersonId('g1'))));
    await tester.pumpAndSettle();

    final Finder toolbar = find.byKey(const ValueKey<String>('tree-toolbar'));
    expect(toolbar, findsOneWidget);
    final DecoratedBox decorated = tester.widget<DecoratedBox>(toolbar);
    final ShapeDecoration shape = decorated.decoration as ShapeDecoration;
    expect(
      shape.shape,
      const StadiumBorder(side: BorderSide(color: Color(0xFFFFFFFF), width: 2)),
    );
    final LinearGradient gradient = shape.gradient! as LinearGradient;
    expect(gradient.colors, const <Color>[
      Color(0xFFFFFFFF),
      Color(0xFFF1F5F9),
    ]);
    expect(shape.shadows, const <BoxShadow>[
      BoxShadow(color: Color(0x1722577C), blurRadius: 16, offset: Offset(0, 6)),
    ]);
    final Material material = tester.widget<Material>(
      find.descendant(of: toolbar, matching: find.byType(Material)).first,
    );
    expect(material.shape, const StadiumBorder(side: BorderSide.none));

    final IconButton back = tester.widget<IconButton>(
      find.byKey(const ValueKey<String>('tree-back')),
    );
    expect(back.onPressed, isNull);
    expect(back.disabledColor, const Color(0xFF475569));
    final IconButton zoomIn = tester.widget<IconButton>(
      find.byKey(const ValueKey<String>('tree-zoom-in')),
    );
    expect(zoomIn.color, const Color(0xFF082F49));
    final Text zoomText = tester.widget<Text>(
      find.byKey(const ValueKey<String>('tree-zoom-level')),
    );
    expect(zoomText.style?.color, const Color(0xFF082F49));

    await tester.pumpWidget(
      _wrap(
        _explainable(tree, center: PersonId('g1')),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    final DecoratedBox darkDecorated = tester.widget<DecoratedBox>(toolbar);
    final ShapeDecoration darkShape =
        darkDecorated.decoration as ShapeDecoration;
    expect(
      darkShape.shape,
      const StadiumBorder(side: BorderSide(color: Color(0xFF334155), width: 2)),
    );
    expect((darkShape.gradient! as LinearGradient).colors, const <Color>[
      Color(0xFF111827),
      Color(0xFF1E293B),
    ]);
    expect(darkShape.shadows, const <BoxShadow>[
      BoxShadow(color: Color(0x40000000), blurRadius: 16, offset: Offset(0, 6)),
    ]);
    final Material darkMaterial = tester.widget<Material>(
      find.descendant(of: toolbar, matching: find.byType(Material)).first,
    );
    expect(darkMaterial.color, Colors.transparent);
    expect(darkMaterial.elevation, 0);
    final IconButton darkBack = tester.widget<IconButton>(
      find.byKey(const ValueKey<String>('tree-back')),
    );
    expect(darkBack.disabledColor, const Color(0xFFA9B7C9));
    final IconButton darkZoomIn = tester.widget<IconButton>(
      find.byKey(const ValueKey<String>('tree-zoom-in')),
    );
    expect(darkZoomIn.color, const Color(0xFFF1F5F9));
  });
}
