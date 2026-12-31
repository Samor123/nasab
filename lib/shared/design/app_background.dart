import 'package:material_ui/material_ui.dart';

import 'app_design_colors.dart';

/// Plain solid page background (0042).
///
/// No gradient, glow, cloud or blur; the single solid color comes from
/// [AppDesignColors.plainBackground].
class AppBackground extends StatelessWidget {
  const AppBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final AppDesignColors colors = AppDesignColors.of(context);
    return DecoratedBox(
      key: const ValueKey<String>('app-background'),
      decoration: BoxDecoration(color: colors.plainBackground),
    );
  }
}
