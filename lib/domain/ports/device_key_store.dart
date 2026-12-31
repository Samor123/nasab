/// Namespaces for per-device database keys.
///
/// Production and development keys are stored under separate Android Keystore
/// aliases and separate wrapped-key envelopes so neither mode can open the
/// other mode's database.
enum DeviceKeyNamespace { production, development }

/// Classified failures reported by a [DeviceKeyStore].
enum DeviceKeyStoreFailureCode {
  keyStoreUnavailable,
  keyInvalid,
  wrappedKeyCorrupt,
  prefWriteFailed,
  invalidNamespace,
  unknown,
}

/// Failure raised when a device key cannot be obtained safely.
///
/// [cause] is kept for diagnostics only; [toString] never includes platform
/// messages, key material or wrapped envelopes.
class DeviceKeyStoreException implements Exception {
  const DeviceKeyStoreException(this.code, {this.cause});

  final DeviceKeyStoreFailureCode code;
  final Object? cause;

  @override
  String toString() => 'DeviceKeyStoreException(${code.name})';
}

/// Provides the per-device random database key for one namespace.
abstract class DeviceKeyStore {
  Future<String> getOrCreateDatabaseKey({
    required DeviceKeyNamespace namespace,
  });
}
