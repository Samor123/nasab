import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'app_preferences.dart';
import 'app_shell.dart';
import 'theme/app_theme.dart';

/// Root widget wiring localization, light/dark themes and the app shell.
///
/// When [preferences] is omitted the widget owns its controller and disposes
/// it. Tests may inject a controller and dispose it themselves.
class NasabApp extends StatefulWidget {
  const NasabApp({super.key, this.preferences});

  final AppPreferencesController? preferences;

  @override
  State<NasabApp> createState() => _NasabAppState();
}

class _NasabAppState extends State<NasabApp> {
  late final AppPreferencesController _preferences;
  late final bool _ownsPreferences;

  @override
  void initState() {
    super.initState();
    _ownsPreferences = widget.preferences == null;
    _preferences = widget.preferences ?? AppPreferencesController();
  }

  @override
  void dispose() {
    if (_ownsPreferences) {
      _preferences.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _preferences,
      builder: (BuildContext context, Widget? child) {
        return MaterialApp(
          onGenerateTitle: (BuildContext context) =>
              AppLocalizations.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _preferences.themeMode,
          locale: _preferences.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: AppShell(preferences: _preferences),
        );
      },
    );
  }
}
