import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../shared/design/app_design.dart';
import 'app_preferences.dart';

/// Language and appearance choices for the shell.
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
            const SizedBox(height: 16),
            _SettingsSection(
              index: 1,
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
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.index,
    required this.icon,
    required this.title,
    required this.child,
  });

  final int index;
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppDesignColors colors = AppDesignColors.of(context);

    return AppCard(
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
