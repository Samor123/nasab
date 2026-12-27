import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'app_preferences.dart';

/// Language and appearance choices for the shell.
///
/// Every change is written to [AppPreferencesController] and applied by the
/// root `MaterialApp` immediately, including text direction and theme.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.preferences});

  final AppPreferencesController preferences;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return ListView(
      key: const ValueKey<String>('page-settings'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: <Widget>[
        _SettingsSection(
          icon: Icons.palette_outlined,
          title: localizations.settingsAppearanceSection,
          child: RadioGroup<ThemeMode>(
            groupValue: preferences.themeMode,
            onChanged: (ThemeMode? mode) {
              if (mode != null) {
                preferences.setThemeMode(mode);
              }
            },
            child: Column(
              children: <Widget>[
                _SettingsChoice<ThemeMode>(
                  key: const ValueKey<String>('theme-system'),
                  value: ThemeMode.system,
                  label: localizations.settingsThemeSystem,
                ),
                _SettingsChoice<ThemeMode>(
                  key: const ValueKey<String>('theme-light'),
                  value: ThemeMode.light,
                  label: localizations.settingsThemeLight,
                ),
                _SettingsChoice<ThemeMode>(
                  key: const ValueKey<String>('theme-dark'),
                  value: ThemeMode.dark,
                  label: localizations.settingsThemeDark,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _SettingsSection(
          icon: Icons.translate_rounded,
          title: localizations.settingsLanguageSection,
          child: RadioGroup<AppLanguage>(
            groupValue: preferences.language,
            onChanged: (AppLanguage? language) {
              if (language != null) {
                preferences.setLanguage(language);
              }
            },
            child: Column(
              children: <Widget>[
                _SettingsChoice<AppLanguage>(
                  key: const ValueKey<String>('language-system'),
                  value: AppLanguage.system,
                  label: localizations.settingsLanguageSystem,
                ),
                _SettingsChoice<AppLanguage>(
                  key: const ValueKey<String>('language-arabic'),
                  value: AppLanguage.arabic,
                  label: localizations.settingsLanguageArabic,
                ),
                _SettingsChoice<AppLanguage>(
                  key: const ValueKey<String>('language-english'),
                  value: AppLanguage.english,
                  label: localizations.settingsLanguageEnglish,
                ),
              ],
            ),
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
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: colors.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _SettingsChoice<T> extends StatelessWidget {
  const _SettingsChoice({super.key, required this.value, required this.label});

  final T value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return RadioListTile<T>(
      value: value,
      title: Text(label, style: theme.textTheme.bodyLarge),
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.standard,
    );
  }
}
