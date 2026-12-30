import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_colors.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/features/relationships/widgets/relationship_explanation_panel.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/layout_fixtures.dart';

double _contrast(Color first, Color second) {
  final double a = first.computeLuminance();
  final double b = second.computeLuminance();
  final double lighter = a > b ? a : b;
  final double darker = a > b ? b : a;
  return (lighter + 0.05) / (darker + 0.05);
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
  test('light theme uses the luxury sky palette and clean card theme', () {
    final ThemeData theme = AppTheme.light;
    final ColorScheme scheme = theme.colorScheme;

    expect(AppColors.daySky, const Color(0xFFA6D2EE));
    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(scheme.surface, const Color(0xFFA6D2EE));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFA6D2EE));
    expect(theme.appBarTheme.backgroundColor, const Color(0xFFA6D2EE));
    expect(scheme.onSurface, const Color(0xFF102625));
    expect(scheme.onSurfaceVariant, const Color(0xFF3A4F4B));
    expect(scheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
    expect(scheme.surfaceContainerLow, const Color(0xFFE8F4FB));
    expect(scheme.surfaceContainer, const Color(0xFFDDF0FA));
    expect(scheme.surfaceContainerHigh, const Color(0xFFD2EAF6));
    expect(scheme.surfaceContainerHighest, const Color(0xFFC7E4F2));
    expect(scheme.primary, const Color(0xFF014242));
    expect(scheme.onPrimary, const Color(0xFFFFFFFF));
    expect(scheme.primaryContainer, const Color(0xFFCDEAF3));
    expect(scheme.onPrimaryContainer, const Color(0xFF073C4A));
    expect(scheme.secondary, const Color(0xFF7A5A00));
    expect(scheme.onSecondary, const Color(0xFFFFFFFF));
    expect(scheme.secondaryContainer, const Color(0xFFFFE08A));
    expect(scheme.onSecondaryContainer, const Color(0xFF102625));
    expect(scheme.tertiary, const Color(0xFF0B5E73));
    expect(scheme.onTertiary, const Color(0xFFFFFFFF));
    expect(scheme.tertiaryContainer, const Color(0xFFD5EEF2));
    expect(scheme.onTertiaryContainer, const Color(0xFF0B4C5C));
    expect(scheme.outline, const Color(0xFF456B7E));
    expect(scheme.outlineVariant, const Color(0xFF5E8AA3));
    expect(scheme.error, const Color(0xFFB3261E));
    expect(scheme.onError, const Color(0xFFFFFFFF));
    expect(scheme.errorContainer, const Color(0xFFF9DEDC));
    expect(scheme.onErrorContainer, const Color(0xFF410E0B));
    expect(scheme.inverseSurface, const Color(0xFF0B4C5C));
    expect(scheme.onInverseSurface, const Color(0xFFF4FBFF));
    expect(scheme.inversePrimary, const Color(0xFFFFE08A));

    expect(AppColors.dayCard, const Color(0xFFF7F8FA));
    expect(AppColors.dayCardShadow, const Color(0x140B2A3A));
    final CardThemeData card = theme.cardTheme;
    expect(card.color, const Color(0xFFF7F8FA));
    expect(card.elevation, 1);
    expect(card.shadowColor, const Color(0x140B2A3A));
    expect(card.surfaceTintColor, Colors.transparent);
    expect(card.margin, EdgeInsets.zero);
    expect(theme.dialogTheme.backgroundColor, const Color(0xFFA6D2EE));
    expect(theme.bottomSheetTheme.backgroundColor, const Color(0xFFA6D2EE));
    final RoundedRectangleBorder cardShape =
        card.shape! as RoundedRectangleBorder;
    expect(cardShape.borderRadius, BorderRadius.circular(20));
    expect(cardShape.side, BorderSide.none);

    final NavigationBarThemeData nav = theme.navigationBarTheme;
    expect(nav.backgroundColor, const Color(0xFFEAF5FC));
    expect(nav.indicatorColor, const Color(0xFF014242));
    expect(nav.indicatorShape, const StadiumBorder());
    expect(nav.surfaceTintColor, Colors.transparent);
    expect(nav.elevation, 3);
    expect(nav.shadowColor, const Color(0x140B2A3A));
    final TextStyle selectedLabel = nav.labelTextStyle!.resolve(<WidgetState>{
      WidgetState.selected,
    })!;
    final TextStyle unselectedLabel = nav.labelTextStyle!.resolve(
      <WidgetState>{},
    )!;
    expect(selectedLabel.color, const Color(0xFF0B4C5C));
    expect(selectedLabel.fontWeight, FontWeight.w700);
    expect(unselectedLabel.color, const Color(0xFF3A4F4B));
    expect(unselectedLabel.fontWeight, FontWeight.w500);
    expect(
      nav.iconTheme!.resolve(<WidgetState>{WidgetState.selected})!.color,
      const Color(0xFFFFE08A),
    );
    expect(
      nav.iconTheme!.resolve(<WidgetState>{})!.color,
      const Color(0xFF3A4F4B),
    );
  });

  test('dark theme keeps every literal value unchanged', () {
    final ThemeData theme = AppTheme.dark;
    final ColorScheme s = theme.colorScheme;

    expect(theme.brightness, Brightness.dark);
    expect(s.primary, const Color(0xFFA6E2B2));
    expect(s.onPrimary, const Color(0xFF102625));
    expect(s.primaryContainer, const Color(0xFF014242));
    expect(s.onPrimaryContainer, const Color(0xFFD8F1DE));
    expect(s.secondary, const Color(0xFFF2C230));
    expect(s.onSecondary, const Color(0xFF102625));
    expect(s.secondaryContainer, const Color(0xFF7A5A00));
    expect(s.onSecondaryContainer, const Color(0xFFFFE08A));
    expect(s.tertiary, const Color(0xFFA6E2B2));
    expect(s.onTertiary, const Color(0xFF102625));
    expect(s.tertiaryContainer, const Color(0xFF334863));
    expect(s.onTertiaryContainer, const Color(0xFFD3E4FF));
    expect(s.error, const Color(0xFFFFB4AB));
    expect(s.onError, const Color(0xFF690005));
    expect(s.errorContainer, const Color(0xFF93000A));
    expect(s.onErrorContainer, const Color(0xFFFFDAD6));
    expect(s.surface, const Color(0xFF071A1A));
    expect(s.onSurface, const Color(0xFFEAF4EF));
    expect(s.onSurfaceVariant, const Color(0xFFA9C3BC));
    expect(s.surfaceDim, const Color(0xFF0E1514));
    expect(s.surfaceBright, const Color(0xFF343A3A));
    expect(s.surfaceContainerLowest, const Color(0xFF041111));
    expect(s.surfaceContainerLow, const Color(0xFF0B2221));
    expect(s.surfaceContainer, const Color(0xFF102A29));
    expect(s.surfaceContainerHigh, const Color(0xFF153331));
    expect(s.surfaceContainerHighest, const Color(0xFF1B3D3A));
    expect(s.outline, const Color(0xFF8CA7A1));
    expect(s.outlineVariant, const Color(0xFF365350));
    expect(s.shadow, const Color(0xFF000000));
    expect(s.scrim, const Color(0xFF000000));
    expect(s.inverseSurface, const Color(0xFFDDE4E3));
    expect(s.onInverseSurface, const Color(0xFF2B3231));
    expect(s.inversePrimary, const Color(0xFF006A6A));
    expect(s.surfaceTint, const Color(0xFF80D5D4));

    expect(theme.scaffoldBackgroundColor, const Color(0xFF071A1A));
    expect(theme.canvasColor, const Color(0xFF071A1A));
    expect(theme.appBarTheme.backgroundColor, const Color(0xFF071A1A));
    expect(theme.appBarTheme.foregroundColor, const Color(0xFFEAF4EF));
    expect(theme.appBarTheme.titleTextStyle?.color, const Color(0xFFEAF4EF));
    expect(theme.appBarTheme.elevation, 0);
    expect(theme.appBarTheme.scrolledUnderElevation, 0);
    expect(theme.appBarTheme.centerTitle, isTrue);
    expect(theme.appBarTheme.surfaceTintColor, const Color(0x00000000));

    final NavigationBarThemeData nav = theme.navigationBarTheme;
    expect(nav.backgroundColor, const Color(0xFF0B2221));
    expect(nav.indicatorColor, const Color(0xFF7A5A00));
    expect(nav.indicatorShape, isNull);
    expect(nav.elevation, 0);
    expect(nav.shadowColor, isNull);
    expect(nav.surfaceTintColor, const Color(0x00000000));
    final TextStyle selected = nav.labelTextStyle!.resolve(<WidgetState>{
      WidgetState.selected,
    })!;
    final TextStyle unselected = nav.labelTextStyle!.resolve(<WidgetState>{})!;
    expect(selected.color, const Color(0xFFEAF4EF));
    expect(selected.fontWeight, FontWeight.w700);
    expect(selected.fontSize, 12);
    expect(selected.height, 1.2);
    expect(unselected.color, const Color(0xFFA9C3BC));
    expect(unselected.fontWeight, FontWeight.w500);
    expect(
      nav.iconTheme!.resolve(<WidgetState>{WidgetState.selected})!.color,
      const Color(0xFFFFE08A),
    );
    expect(
      nav.iconTheme!.resolve(<WidgetState>{})!.color,
      const Color(0xFFA9C3BC),
    );

    final CardThemeData card = theme.cardTheme;
    expect(card.color, const Color(0xFF0B2221));
    expect(card.surfaceTintColor, const Color(0x00000000));
    expect(card.elevation, 0);
    expect(card.shadowColor, isNull);
    expect(card.margin, EdgeInsets.zero);
    expect(theme.dialogTheme.backgroundColor, isNull);
    expect(theme.bottomSheetTheme.backgroundColor, isNull);
    final RoundedRectangleBorder cardShape =
        card.shape! as RoundedRectangleBorder;
    expect(cardShape.borderRadius, BorderRadius.circular(20));
    expect(cardShape.side, const BorderSide(color: Color(0xFF365350)));

    expect(theme.dividerTheme.color, const Color(0xFF365350));
    expect(theme.dividerTheme.thickness, 1);
    expect(theme.dividerTheme.space, 1);
    expect(
      theme.radioTheme.fillColor!.resolve(<WidgetState>{WidgetState.selected}),
      const Color(0xFFA6E2B2),
    );
    expect(
      theme.radioTheme.fillColor!.resolve(<WidgetState>{}),
      const Color(0xFFA9C3BC),
    );
  });

  test('light key text pairs pass WCAG AA and edges contrast the sky', () {
    final ColorScheme s = AppTheme.light.colorScheme;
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
      ('errorContainer', s.errorContainer, s.onErrorContainer),
      ('inverse', s.inverseSurface, s.onInverseSurface),
    ];
    for (final (String role, Color background, Color foreground) in pairs) {
      expect(
        _contrast(background, foreground),
        greaterThanOrEqualTo(4.5),
        reason: role,
      );
    }
    for (final (String role, Color edge) in <(String, Color)>[
      ('primary edge', const Color(0xFF014242)),
      ('secondary edge', const Color(0xFF7A5A00)),
      ('non-lineage edge', const Color(0xFF456B7E)),
    ]) {
      expect(
        _contrast(edge, const Color(0xFFA6D2EE)),
        greaterThanOrEqualTo(3),
        reason: role,
      );
    }
    expect(
      _contrast(const Color(0xFFF7F8FA), const Color(0xFFA6D2EE)),
      greaterThanOrEqualTo(1.5),
    );
  });

  testWidgets('tree toolbar uses the day gradient and keeps the dark bar', (
    WidgetTester tester,
  ) async {
    final FamilyTree tree = multiMarriageTree();

    await tester.pumpWidget(_wrap(_explainable(tree, center: PersonId('g1'))));
    await tester.pumpAndSettle();

    final Finder toolbar = find.byKey(const ValueKey<String>('tree-toolbar'));
    expect(toolbar, findsOneWidget);
    final DecoratedBox decorated = tester.widget<DecoratedBox>(toolbar);
    final ShapeDecoration shape = decorated.decoration as ShapeDecoration;
    expect(shape.shape, const StadiumBorder());
    final LinearGradient gradient = shape.gradient! as LinearGradient;
    expect(gradient.colors, const <Color>[
      Color(0xFFF7FCFF),
      Color(0xFFDDEFFA),
    ]);
    expect(shape.shadows, const <BoxShadow>[
      BoxShadow(color: Color(0x1F0B2A3A), blurRadius: 16, offset: Offset(0, 6)),
    ]);
    final Material material = tester.widget<Material>(
      find.descendant(of: toolbar, matching: find.byType(Material)).first,
    );
    expect(material.shape, const StadiumBorder(side: BorderSide.none));

    final IconButton back = tester.widget<IconButton>(
      find.byKey(const ValueKey<String>('tree-back')),
    );
    expect(back.onPressed, isNull);
    expect(back.disabledColor, const Color(0xFF58717F));
    final IconButton zoomIn = tester.widget<IconButton>(
      find.byKey(const ValueKey<String>('tree-zoom-in')),
    );
    expect(zoomIn.color, const Color(0xFF014242));
    final Text zoomText = tester.widget<Text>(
      find.byKey(const ValueKey<String>('tree-zoom-level')),
    );
    expect(zoomText.style?.color, const Color(0xFF014242));

    await tester.pumpWidget(
      _wrap(
        _explainable(tree, center: PersonId('g1')),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    final Material darkBar = tester.widget<Material>(toolbar);
    expect(darkBar.color, const Color(0xFF071A1A).withValues(alpha: 0.94));
    expect(darkBar.elevation, 0);
    final RoundedRectangleBorder darkShape =
        darkBar.shape! as RoundedRectangleBorder;
    expect(darkShape.borderRadius, BorderRadius.circular(22));
    expect(darkShape.side, const BorderSide(color: Color(0xFF365350)));
    expect(
      find.descendant(
        of: toolbar,
        matching: find.byWidgetPredicate(
          (Widget w) =>
              w is DecoratedBox &&
              w.decoration is ShapeDecoration &&
              (w.decoration as ShapeDecoration).gradient != null,
        ),
      ),
      findsNothing,
    );
  });
}
