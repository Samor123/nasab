import 'package:flutter/services.dart';

import '../../domain/ports/device_key_store.dart';

/// [DeviceKeyStore] backed by the Android Keystore method channel.
///
/// The platform produces the random key and returns it as 64 lowercase hex
/// characters. Dart only validates that format and maps platform failures to
/// classified [DeviceKeyStoreException]s; it never generates key material and
/// never includes platform messages in error text.
class MethodChannelDeviceKeyStore implements DeviceKeyStore {
  const MethodChannelDeviceKeyStore({
    MethodChannel channel = const MethodChannel('nasab/device_key_store'),
  }) : _channel = channel;

  final MethodChannel _channel;

  static final RegExp _keyPattern = RegExp(r'^[0-9a-f]{64}$');

  @override
  Future<String> getOrCreateDatabaseKey({
    required DeviceKeyNamespace namespace,
  }) async {
    final Object? result;
    try {
      result = await _channel.invokeMethod<Object?>(
        'getOrCreateDatabaseKey',
        <String, Object?>{'namespace': namespace.name},
      );
    } on PlatformException catch (error) {
      throw DeviceKeyStoreException(_mapPlatformCode(error.code));
    } on MissingPluginException {
      throw const DeviceKeyStoreException(
        DeviceKeyStoreFailureCode.keyStoreUnavailable,
      );
    } catch (_) {
      throw const DeviceKeyStoreException(
        DeviceKeyStoreFailureCode.unknown,
      );
    }
    if (result is! String || !_keyPattern.hasMatch(result)) {
      throw const DeviceKeyStoreException(
        DeviceKeyStoreFailureCode.keyInvalid,
      );
    }
    return result;
  }

  static DeviceKeyStoreFailureCode _mapPlatformCode(String code) {
    return switch (code) {
      'KEYSTORE_UNAVAILABLE' => DeviceKeyStoreFailureCode.keyStoreUnavailable,
      'KEY_INVALID' => DeviceKeyStoreFailureCode.keyInvalid,
      'WRAPPED_KEY_CORRUPT' => DeviceKeyStoreFailureCode.wrappedKeyCorrupt,
      'PREF_WRITE_FAILED' => DeviceKeyStoreFailureCode.prefWriteFailed,
      'INVALID_NAMESPACE' => DeviceKeyStoreFailureCode.invalidNamespace,
      _ => DeviceKeyStoreFailureCode.keyStoreUnavailable,
    };
  }
}
