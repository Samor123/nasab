import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../shared/design/app_design.dart';
import 'app_preferences.dart';

/// Language, appearance and card palette choices for the shell.
///
/// Every change is written to [AppPreferencesController] and applied by the
/// root `MaterialApp` immediately, including text direction and theme.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.preferences,
    this.paintBackground = true,
  });

  final AppPreferencesController preferences;
  final bool paintBackground;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AppDesignColors design = AppDesignColors.of(context);

    return AppPageShell(
      paintBackground: paintBackground,
      body: SingleChildScrollView(
        key: const ValueKey<String>('page-settings'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (preferences.hasPersistenceError) ...<Widget>[
              Semantics(
                key: const ValueKey<String>('settings-save-error'),
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.error, width: 1.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.error_outline_rounded,
                        color: colors.onErrorContainer,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          localizations.settingsSaveError,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            _SettingsSection(
              index: 0,
              icon: Icons.brightness_6_rounded,
              title: localizations.settingsAppearanceSection,
              child: Column(
                children: <Widget>[
                  _SettingsChoice(
                    key: const ValueKey<String>('theme-system'),
                    selected: preferences.themeMode == ThemeMode.system,
                    label: localizations.settingsThemeSystem,
                    onTap: () => preferences.setThemeMode(ThemeMode.system),
                  ),
                  _SettingsChoice(
                    key: const ValueKey<String>('theme-light'),
                    selected: preferences.themeMode == ThemeMode.light,
                    label: localizations.settingsThemeLight,
                    onTap: () => preferences.setThemeMode(ThemeMode.light),
                  ),
                  _SettingsChoice(
                    key: const ValueKey<String>('theme-dark'),
                    selected: preferences.themeMode == ThemeMode.dark,
                    label: localizations.settingsThemeDark,
                    onTap: () => preferences.setThemeMode(ThemeMode.dark),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              index: 1,
              icon: Icons.palette_rounded,
              title: localizations.settingsCardPaletteSection,
              cardKey: const ValueKey<String>('settingsCardPaletteSection'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    localizations.settingsCardPaletteDescription,
                    key: const ValueKey<String>(
                      'settings-card-palette-description',
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: design.slate,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    key: const ValueKey<String>('card-palette-options'),
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _PaletteOption(
                        optionKey: const ValueKey<String>('card-palette-auto'),
                        palette: CardColorPalette.auto,
                        label: localizations.settingsCardPaletteAuto,
                        selected:
                            preferences.cardPalette == CardColorPalette.auto,
                        onTap: () =>
                            preferences.setCardPalette(CardColorPalette.auto),
                      ),
                      for (int index = 0; index < 10; index++)
                        _PaletteOption(
                          optionKey: ValueKey<String>('card-palette-$index'),
                          palette: CardColorPalette.values[index + 1],
                          label: _paletteLabel(
                            localizations,
                            CardColorPalette.values[index + 1],
                          ),
                          selected:
                              preferences.cardPalette ==
                              CardColorPalette.values[index + 1],
                          onTap: () => preferences.setCardPalette(
                            CardColorPalette.values[index + 1],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              index: 2,
              icon: Icons.translate_rounded,
              title: localizations.settingsLanguageSection,
              child: Column(
                children: <Widget>[
                  _SettingsChoice(
                    key: const ValueKey<String>('language-system'),
                    selected: preferences.language == AppLanguage.system,
                    label: localizations.settingsLanguageSystem,
                    onTap: () => preferences.setLanguage(AppLanguage.system),
                  ),
                  _SettingsChoice(
                    key: const ValueKey<String>('language-arabic'),
                    selected: preferences.language == AppLanguage.arabic,
                    label: localizations.settingsLanguageArabic,
                    onTap: () => preferences.setLanguage(AppLanguage.arabic),
                  ),
                  _SettingsChoice(
                    key: const ValueKey<String>('language-english'),
                    selected: preferences.language == AppLanguage.english,
                    label: localizations.settingsLanguageEnglish,
                    onTap: () => preferences.setLanguage(AppLanguage.english),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      localizations.settingsAppearanceNote,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: design.slate,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _paletteLabel(AppLocalizations l10n, CardColorPalette palette) {
    return switch (palette) {
      CardColorPalette.auto => l10n.settingsCardPaletteAuto,
      CardColorPalette.green => l10n.settingsCardPaletteGreen,
      CardColorPalette.purple => l10n.settingsCardPalettePurple,
      CardColorPalette.orange => l10n.settingsCardPaletteOrange,
      CardColorPalette.pink => l10n.settingsCardPalettePink,
      CardColorPalette.cyan => l10n.settingsCardPaletteCyan,
      CardColorPalette.blue => l10n.settingsCardPaletteBlue,
      CardColorPalette.indigo => l10n.settingsCardPaletteIndigo,
      CardColorPalette.amber => l10n.settingsCardPaletteAmber,
      CardColorPalette.teal => l10n.settingsCardPaletteTeal,
      CardColorPalette.lime => l10n.settingsCardPaletteLime,
    };
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.index,
    required this.icon,
    required this.title,
    required this.child,
    this.cardKey,
  });

  final int index;
  final IconData icon;
  final String title;
  final Widget child;
  final Key? cardKey;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppDesignColors colors = AppDesignColors.of(context);

    return AppCard(
      key: cardKey,
      index: index,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              AppIconChip(
                icon: icon,
                color: colors.cardContent(index: index),
                size: 40,
                iconSize: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _SettingsChoice extends StatelessWidget {
  const _SettingsChoice({
    super.key,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppDesignColors colors = AppDesignColors.of(context);
    final Color primary = theme.colorScheme.primary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              constraints: const BoxConstraints(minHeight: 60),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: selected ? colors.selectedTint : colors.fieldFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? primary : colors.border,
                  width: selected
                      ? AppDesignTokens.choiceSelectedBorderWidth
                      : AppDesignTokens.choiceUnselectedBorderWidth,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: selected ? primary : colors.slate,
                    size: 21,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteOption extends StatelessWidget {
  const _PaletteOption({
    required this.optionKey,
    required this.palette,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key optionKey;
  final CardColorPalette palette;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppDesignColors colors = AppDesignColors.of(context);
    final Color primary = theme.colorScheme.primary;
    final Color borderColor = selected
        ? primary
        : (colors.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B));
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: optionKey,
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 76, minHeight: 72),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: selected ? colors.selectedTint : colors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: selected ? 2 : 1),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _PalettePreview(palette: palette),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        maxLines: 2,
                        softWrap: true,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.ink,
                        ),
                      ),
                    ],
                  ),
                  if (selected)
                    PositionedDirectional(
                      top: -4,
                      end: -4,
                      child: Icon(
                        Icons.check_rounded,
                        key: ValueKey<String>(
                          'card-palette-check-${palette.name}',
                        ),
                        size: 16,
                        color: primary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PalettePreview extends StatelessWidget {
  const _PalettePreview({required this.palette});

  final CardColorPalette palette;

  @override
  Widget build(BuildContext context) {
    final AppDesignColors colors = AppDesignColors.of(context);
    if (palette == CardColorPalette.auto) {
      final Color first = colors.paletteFill(0);
      final Color second = colors.paletteFill(1);
      final Color third = colors.paletteFill(7);
      return SizedBox(
        width: 40,
        height: 28,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: <Widget>[
              Column(
                children: <Widget>[
                  Expanded(child: ColoredBox(color: first)),
                  Expanded(child: ColoredBox(color: second)),
                  Expanded(child: ColoredBox(color: third)),
                ],
              ),
              Center(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: colors.paletteContent(0),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final int index = palette.index - 1;
    return Container(
      width: 40,
      height: 28,
      decoration: BoxDecoration(
        color: colors.paletteFill(index),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.cardBorder, width: 2),
      ),
      child: Center(
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: colors.paletteContent(index),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
