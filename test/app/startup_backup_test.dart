import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/bootstrap.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/ports/family_repository.dart';

class _FakeRepository implements FamilyRepository {
  @override
  Future<void> deleteTree(FamilyTreeId id) async {}

  @override
  Future<List<FamilyTreeId>> listTreeIds() async => const <FamilyTreeId>[];

  @override
  Future<FamilyTree?> loadTree(FamilyTreeId id) async => null;

  @override
  Future<void> saveTree(FamilyTree tree) async {}
}

void main() {
  test(
    'startup clears temp backups and recovers interrupted restores',
    () async {
      final _FakeRepository repository = _FakeRepository();
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);
      int cleared = 0;
      int recovered = 0;

      final AppBootstrapServices services = await initializeAppServices(
        openRepository: () async => repository,
        loadPreferences: () async => controller,
        clearTempBackups: () async {
          cleared += 1;
        },
        recoverInterruptedRestore: (FamilyRepository repo) async {
          expect(repo, same(repository));
          recovered += 1;
        },
      );

      expect(cleared, 1);
      expect(recovered, 1);
      expect(services.repository, same(repository));
      expect(services.preferences, same(controller));
      expect(services.failure, isNull);
      expect(services.isReady, isTrue);
    },
  );

  test(
    'temp cleanup and recovery failures never hide other services or fail boot',
    () async {
      final _FakeRepository repository = _FakeRepository();
      final AppPreferencesController controller = AppPreferencesController();
      addTearDown(controller.dispose);

      final AppBootstrapServices services = await initializeAppServices(
        openRepository: () async => repository,
        loadPreferences: () async => controller,
        clearTempBackups: () async {
          throw StateError('temp dir unavailable');
        },
        recoverInterruptedRestore: (FamilyRepository repo) async {
          throw StateError('journal corrupt');
        },
      );

      expect(services.repository, same(repository));
      expect(services.preferences, same(controller));
      expect(services.failure, isNull);
      expect(services.isReady, isTrue);
    },
  );
}
