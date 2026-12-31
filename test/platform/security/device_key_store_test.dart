import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/ports/device_key_store.dart';
import 'package:nasab/platform/security/device_key_store.dart';

import '../../support/fake_device_key_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('nasab/device_key_store');
  final List<MethodCall> calls = <MethodCall>[];

  setUp(() {
    calls.clear();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  void mockHandler(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          calls.add(call);
          return handler(call);
        });
  }

  test('requests the production and development namespaces by name', () async {
    mockHandler((MethodCall call) async {
      final String namespace =
          (call.arguments as Map<Object?, Object?>)['namespace'] as String;
      return namespace == 'production' ? deviceKeyA : deviceKeyB;
    });
    final MethodChannelDeviceKeyStore store =
        const MethodChannelDeviceKeyStore();

    final String production = await store.getOrCreateDatabaseKey(
      namespace: DeviceKeyNamespace.production,
    );
    final String development = await store.getOrCreateDatabaseKey(
      namespace: DeviceKeyNamespace.development,
    );

    expect(production, deviceKeyA);
    expect(development, deviceKeyB);
    expect(calls, hasLength(2));
    expect(calls[0].method, 'getOrCreateDatabaseKey');
    expect(
      (calls[0].arguments as Map<Object?, Object?>)['namespace'],
      'production',
    );
    expect(
      (calls[1].arguments as Map<Object?, Object?>)['namespace'],
      'development',
    );
  });

  test(
    'validates the returned key format and rejects malformed output',
    () async {
      final MethodChannelDeviceKeyStore store =
          const MethodChannelDeviceKeyStore();
      for (final Object? output in <Object?>[
        deviceKeyA.toUpperCase(),
        'abc',
        '${deviceKeyA.substring(2)}zz',
        'g' * 64,
        123,
        null,
      ]) {
        mockHandler((_) async => output);
        await expectLater(
          store.getOrCreateDatabaseKey(
            namespace: DeviceKeyNamespace.production,
          ),
          throwsA(isA<DeviceKeyStoreException>()),
          reason: 'output=$output',
        );
      }
    },
  );

  test(
    'maps platform failure codes without leaking platform details',
    () async {
      mockHandler((MethodCall call) async {
        throw PlatformException(
          code: (call.arguments as Map<Object?, Object?>)['code'] as String,
          message: 'secret detail that must not surface',
        );
      });
      final MethodChannelDeviceKeyStore store =
          const MethodChannelDeviceKeyStore();

      final Map<String, DeviceKeyStoreFailureCode> expected =
          <String, DeviceKeyStoreFailureCode>{
            'KEYSTORE_UNAVAILABLE':
                DeviceKeyStoreFailureCode.keyStoreUnavailable,
            'KEY_INVALID': DeviceKeyStoreFailureCode.keyInvalid,
            'WRAPPED_KEY_CORRUPT': DeviceKeyStoreFailureCode.wrappedKeyCorrupt,
            'PREF_WRITE_FAILED': DeviceKeyStoreFailureCode.prefWriteFailed,
            'INVALID_NAMESPACE': DeviceKeyStoreFailureCode.invalidNamespace,
          };
      for (final MapEntry<String, DeviceKeyStoreFailureCode> entry
          in expected.entries) {
        mockHandler((_) async {
          throw PlatformException(
            code: entry.key,
            message: 'secret detail that must not surface',
          );
        });
        try {
          await store.getOrCreateDatabaseKey(
            namespace: DeviceKeyNamespace.production,
          );
          fail('expected DeviceKeyStoreException for ${entry.key}');
        } catch (error) {
          expect(error, isA<DeviceKeyStoreException>());
          final DeviceKeyStoreException failure =
              error as DeviceKeyStoreException;
          expect(failure.code, entry.value, reason: entry.key);
          expect(failure.toString(), isNot(contains('secret detail')));
        }
      }
    },
  );

  test(
    'maps missing plugin and unknown platform codes to unavailable',
    () async {
      final MethodChannelDeviceKeyStore store =
          const MethodChannelDeviceKeyStore();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      await expectLater(
        store.getOrCreateDatabaseKey(namespace: DeviceKeyNamespace.production),
        throwsA(
          isA<DeviceKeyStoreException>().having(
            (DeviceKeyStoreException e) => e.code,
            'code',
            DeviceKeyStoreFailureCode.keyStoreUnavailable,
          ),
        ),
      );

      mockHandler((_) async {
        throw PlatformException(code: 'SOMETHING_NEW', message: 'x');
      });
      await expectLater(
        store.getOrCreateDatabaseKey(namespace: DeviceKeyNamespace.production),
        throwsA(
          isA<DeviceKeyStoreException>().having(
            (DeviceKeyStoreException e) => e.code,
            'code',
            DeviceKeyStoreFailureCode.keyStoreUnavailable,
          ),
        ),
      );
    },
  );
}
