import 'family_repository.dart';
import 'media_store.dart';

/// Crash-recovery journal for media references created during one restore.
abstract class RestoreJournal {
  Future<void> begin();

  Future<void> recordMediaRef(String ref);

  Future<void> clear();

  Future<void> recover({
    required FamilyRepository repository,
    required MediaStore mediaStore,
  });
}
