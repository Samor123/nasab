import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'app_destination.dart';
import 'theme/app_colors.dart';

/// Shared placeholder page for sections whose feature work lands in later items.
///
/// The page scrolls vertically and wraps its content inside a bounded width so
/// long Arabic or English copy never overflows on narrow phones.
class SectionPlaceholder extends StatelessWidget {
  const SectionPlaceholder({super.key, required this.destination});

  final AppDestination destination;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double minimumHeight = constraints.maxHeight > 32
            ? constraints.maxHeight - 32
            : 0;

        return SingleChildScrollView(
          key: ValueKey<String>('page-${destination.name}'),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minimumHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _PlaceholderEmblem(destination: destination),
                    const SizedBox(height: 24),
                    Text(
                      localizations.appTagline,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.secondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      destination.shellTitle(localizations),
                      key: ValueKey<String>('page-title-${destination.name}'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      destination.shellBody(localizations),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PlaceholderEmblem extends StatelessWidget {
  const _PlaceholderEmblem({required this.destination});

  final AppDestination destination;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<Color> gradient = switch (destination) {
      AppDestination.tree => const <Color>[
        AppColors.deepTeal,
        AppColors.emerald,
      ],
      AppDestination.people => const <Color>[
        AppColors.tealShadow,
        AppColors.deepTeal,
      ],
      AppDestination.trees => const <Color>[
        AppColors.emerald,
        AppColors.deepTeal,
      ],
      AppDestination.settings => const <Color>[
        AppColors.deepTeal,
        AppColors.tealShadow,
      ],
    };

    return Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        border: Border.all(color: AppColors.gold, width: 2),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.deepTeal.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.35 : 0.18,
            ),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Icon(destination.icon, size: 52, color: AppColors.ivory),
    );
  }
}
