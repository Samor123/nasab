// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:nasab/application/perspective/perspective_snapshot.dart';
import 'package:nasab/data/backup/backup_serializer.dart';
import 'package:nasab/domain/layout/tree_layout.dart';

import 'perf_tree_generator.dart';

void main() {
  final Stopwatch total = Stopwatch()..start();
  final PerfTreeFixture fixture = PerfTreeFixture.generate();
  print(
    'generated persons=${fixture.personCount} '
    'links=${fixture.tree.parentLinks.length} unions=${fixture.unionCount} '
    'cousinUnions=${fixture.cousinUnionCount} photos=${fixture.photoCount} '
    'in ${total.elapsedMilliseconds}ms',
  );

  const BackupSerializer serializer = BackupSerializer();
  final Stopwatch serializeWatch = Stopwatch()..start();
  final String encoded = jsonEncode(serializer.serializeTree(fixture.tree));
  serializeWatch.stop();
  print(
    'serialized bytes=${encoded.length} in '
    '${serializeWatch.elapsedMilliseconds}ms',
  );
  final Stopwatch deserializeWatch = Stopwatch()..start();
  final tree = serializer.deserializeTree(
    jsonDecode(encoded) as Map<String, dynamic>,
  );
  deserializeWatch.stop();
  print('deserialize+validate in ${deserializeWatch.elapsedMilliseconds}ms');

  final Stopwatch layoutWatch = Stopwatch()..start();
  final TreeLayout layout = TreeLayout.compute(tree);
  layoutWatch.stop();
  print(
    'layout nodes=${layout.nodes.length} edges=${layout.edges.length} '
    'generations=${layout.generationCount} '
    'canvas=${layout.canvasWidth.toStringAsFixed(0)}x'
    '${layout.canvasHeight.toStringAsFixed(0)} in '
    '${layoutWatch.elapsedMilliseconds}ms',
  );

  final PerspectiveRequest request = PerspectiveRequest(
    treeId: tree.id,
    restoreGeneration: 0,
    dataRevision: 0,
    centerId: tree.people[tree.people.length ~/ 2].id,
    requestSequence: 1,
  );
  final Stopwatch visibleWatch = Stopwatch()..start();
  final PerspectiveSnapshot snapshot = const PerspectiveComputer().compute(
    tree,
    request,
  );
  // Simulate first-frame label work for the first 40 visible people.
  int resolved = 0;
  for (final person in tree.people.take(40)) {
    if (snapshot.resolutionFor(person.id) != null) {
      resolved++;
    }
  }
  visibleWatch.stop();
  print(
    'lazy snapshot first-visible ($resolved targets) in '
    '${visibleWatch.elapsedMilliseconds}ms',
  );

  final Stopwatch fullWatch = Stopwatch()..start();
  final int count = snapshot.resolutions.length;
  fullWatch.stop();
  print(
    'full forced resolutions=$count in ${fullWatch.elapsedMilliseconds}ms '
    '(includes previous 40 cached)',
  );
}
