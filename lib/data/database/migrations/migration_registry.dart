import 'package:drift/drift.dart';

/// Registry of schema migrations. Each step upgrades from one version to the
/// next. Steps are applied in ascending order by [from].
class MigrationStep {
  const MigrationStep({
    required this.from,
    required this.to,
    required this.run,
  });

  final int from;
  final int to;
  final Future<void> Function(Migrator migrator) run;
}

/// Holds the ordered list of migrations. Empty for the initial schema (v1).
class MigrationRegistry {
  const MigrationRegistry();

  /// Current schema version supported by this build.
  static const int currentVersion = 1;

  List<MigrationStep> get steps => const <MigrationStep>[];

  List<MigrationStep> stepsBetween(int from, int to) {
    final List<MigrationStep> result = <MigrationStep>[];
    for (int v = from; v < to; v++) {
      final MigrationStep? step = _stepFor(v, v + 1);
      if (step == null) {
        throw StateError('No migration registered from version $v to ${v + 1}');
      }
      result.add(step);
    }
    return result;
  }

  MigrationStep? _stepFor(int from, int to) {
    for (final MigrationStep step in steps) {
      if (step.from == from && step.to == to) {
        return step;
      }
    }
    return null;
  }

  Future<void> migrate(Migrator migrator, int from, int to) async {
    if (from >= to) {
      return;
    }
    if (to > currentVersion) {
      throw StateError(
        'Cannot migrate to version $to; this build supports $currentVersion',
      );
    }
    for (final MigrationStep step in stepsBetween(from, to)) {
      await step.run(migrator);
    }
  }
}
