import 'package:material_ui/material_ui.dart';

import 'nasab_app.dart';

/// Starts the Nasab application.
///
/// `main.dart` only calls this function; wiring the root widget, localization
/// and theme stays inside the app layer.
void bootstrap() {
  runApp(const NasabApp());
}
