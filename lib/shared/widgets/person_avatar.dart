import 'package:material_ui/material_ui.dart';

import '../../domain/family/person.dart';

/// Circular synthetic avatar for one person.
///
/// A person without [Person.photoRef] gets a neutral outline circle. A person
/// with a photo reference gets a deterministic tinted synthetic demo circle,
/// because the demo stores only synthetic placeholders and never real family
/// photos. The widget is shared by the tree card and the person profile.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.person,
    this.size = 36,
    this.semanticLabel,
  });

  final Person person;
  final double size;
  final String? semanticLabel;

  bool get _hasPhoto => person.photoRef != null;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<(Color, Color)> palette = <(Color, Color)>[
      (colors.primaryContainer, colors.onPrimaryContainer),
      (colors.secondaryContainer, colors.onSecondaryContainer),
      (colors.tertiaryContainer, colors.onTertiaryContainer),
    ];
    final String token = person.photoRef ?? person.id.value;
    int seed = 0;
    for (final int unit in token.codeUnits) {
      seed = (seed + unit) % 9973;
    }
    final (Color background, Color foreground) = _hasPhoto
        ? palette[seed % palette.length]
        : (colors.surfaceContainerHighest, colors.onSurfaceVariant);
    final Widget circle = Container(
      key: ValueKey<String>('person-avatar-${person.id.value}'),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: Border.all(
          color: _hasPhoto ? colors.outline : colors.outlineVariant,
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        _hasPhoto
            ? Icons.photo_camera_front_rounded
            : Icons.person_outline_rounded,
        key: _hasPhoto
            ? ValueKey<String>('person-avatar-photo-${person.id.value}')
            : null,
        size: size * 0.62,
        color: foreground,
      ),
    );
    if (semanticLabel == null) {
      return circle;
    }
    return Semantics(
      image: true,
      label: semanticLabel,
      child: ExcludeSemantics(child: circle),
    );
  }
}
