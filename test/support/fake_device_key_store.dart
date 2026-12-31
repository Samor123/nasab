import 'package:nasab/domain/ports/device_key_store.dart';

/// Deterministic valid 64-character lowercase hex keys for synthetic tests.
const String deviceKeyA =
    '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
const String deviceKeyB =
    'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
const String deviceKeyC =
    '1111111111111111111111111111111111111111111111111111111111111111';

class FakeDeviceKeyStore implements DeviceKeyStore {
  FakeDeviceKeyStore({Map<DeviceKeyNamespace, String>? keys, this.error})
    : keys =
          keys ??
          <DeviceKeyNamespace, String>{
            DeviceKeyNamespace.production: deviceKeyA,
            DeviceKeyNamespace.development: deviceKeyB,
          };

  final Map<DeviceKeyNamespace, String> keys;
  Object? error;
  final List<DeviceKeyNamespace> calls = <DeviceKeyNamespace>[];

  @override
  Future<String> getOrCreateDatabaseKey({
    required DeviceKeyNamespace namespace,
  }) async {
    calls.add(namespace);
    final Object? failure = error;
    if (failure != null) {
      throw failure;
    }
    final String? key = keys[namespace];
    if (key == null) {
      throw StateError('missing fake key for ${namespace.name}');
    }
    return key;
  }
}
