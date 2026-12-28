import 'dart:typed_data';

/// Contract for storing, loading and lifecycle-managing protected media bytes
/// (photos and thumbnails) outside the family database.
///
/// Implementations live in the data layer. The domain only knows about opaque
/// references returned by [store]; it never sees file paths, encryption or
/// storage details.
abstract class MediaStore {
  /// Stores [bytes] and returns an opaque reference that can be persisted in a
  /// person profile ([Person.photoRef]).
  Future<String> store(
    Uint8List bytes, {
    String? mimeType,
    String? fileName,
  });

  /// Loads the stored bytes for [ref], or null when the reference is unknown.
  Future<Uint8List?> load(String ref);

  /// Returns a thumbnail for [ref], generating and caching it when needed.
  /// Returns null when the reference is unknown.
  Future<Uint8List?> thumbnail(String ref, {int size = 128});

  /// Permanently removes [ref] and all of its derived files.
  Future<void> delete(String ref);

  /// Increments the reference count of [ref].
  Future<void> retain(String ref);

  /// Decrements the reference count of [ref] and removes the media when the
  /// count reaches zero.
  Future<void> release(String ref);

  /// Returns the current reference count of [ref] (0 when unknown).
  Future<int> referenceCount(String ref);
}
