import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String _read(String relativePath) =>
    File(relativePath).readAsStringSync(encoding: const SystemEncoding());

Iterable<File> _dartFilesUnder(String directory) sync* {
  for (final FileSystemEntity entity in Directory(
    directory,
  ).listSync(recursive: true, followLinks: false)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      yield entity;
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('legacy passphrase appears only in the legacy migration module', () {
    const String legacyPassphrase = 'nasab-local-device-passphrase';
    final List<String> offenders = <String>[];
    for (final File file in _dartFilesUnder('lib')) {
      final String relative = p
          .relative(file.path, from: Directory.current.path)
          .replaceAll(r'\', '/');
      final String content = file.readAsStringSync();
      if (relative == 'lib/data/database/device_database.dart') {
        expect(
          legacyPassphrase.allMatches(content).length,
          1,
          reason: 'the legacy constant must be declared exactly once',
        );
        expect(content, contains('legacy'));
        continue;
      }
      if (content.contains(legacyPassphrase)) {
        offenders.add(relative);
      }
    }
    expect(offenders, isEmpty);
    expect(File('lib/data/database/device_database.dart').existsSync(), isTrue);
    expect(_read('lib/app/bootstrap.dart'), isNot(contains(legacyPassphrase)));
  });

  test('app_database never self-restores a failed open from memory', () {
    final String source = _read('lib/data/database/app_database.dart');
    expect(source, isNot(contains('writeAsBytes')));
    expect(source, isNot(contains('readAsBytes')));
    expect(source, isNot(contains('returns null')));
    expect(source, contains('DatabaseOpenException'));
    expect(source, contains('PRAGMA key'));
    expect(source, contains('PRAGMA cipher'));
  });

  test('Kotlin Keystore channel matches Dart channel and security rules', () {
    final String kotlin = _read(
      'android/app/src/main/kotlin/com/example/nasab/MainActivity.kt',
    );
    for (final String required in <String>[
      'nasab/device_key_store',
      'configureFlutterEngine',
      'super.configureFlutterEngine',
      'AndroidKeyStore',
      'nasab_db_key_',
      'KeyGenParameterSpec',
      'PURPOSE_ENCRYPT',
      'PURPOSE_DECRYPT',
      'BLOCK_MODE_GCM',
      'ENCRYPTION_PADDING_NONE',
      'setKeySize(256)',
      'setRandomizedEncryptionRequired(true)',
      'SecureRandom',
      'AES/GCM/NoPadding',
      'MODE_PRIVATE',
      'commit()',
      'Base64.NO_WRAP',
      'KEYSTORE_UNAVAILABLE',
      'KEY_INVALID',
      'WRAPPED_KEY_CORRUPT',
      'PREF_WRITE_FAILED',
      'INVALID_NAMESPACE',
      'KeyPermanentlyInvalidatedException',
    ]) {
      expect(kotlin, contains(required), reason: required);
    }
    expect(kotlin, isNot(contains('Log.')));
    expect(kotlin, isNot(contains('println')));
    expect(kotlin, contains('"production"'));
    expect(kotlin, contains('"development"'));

    // Random keys are never generated on the Dart side; Dart only validates
    // the platform-produced 64 lowercase hex key.
    final String dart = _read('lib/platform/security/device_key_store.dart');
    expect(dart, contains("MethodChannel('nasab/device_key_store')"));
    expect(dart, contains('[0-9a-f]{64}'));
    expect(dart, isNot(contains('Random(')));
    expect(dart, isNot(contains('Random.secure')));
  });

  test('release signing never falls back to debug and fails loudly', () {
    final String gradle = _read('android/app/build.gradle.kts');
    expect(gradle, isNot(contains('signingConfigs.getByName("debug")')));
    expect(gradle, isNot(contains('getByName("debug")')));
    expect(gradle, contains('key.properties'));
    for (final String required in <String>[
      'GradleException',
      'keyAlias',
      'keyPassword',
      'storeFile',
      'storePassword',
    ]) {
      expect(gradle, contains(required), reason: required);
    }
    expect(gradle, contains('release'));
    final String gitignore = _read('.gitignore');
    expect(gitignore, contains('key.properties'));
    expect(gitignore, contains('*.jks'));
    expect(gitignore, contains('*.keystore'));
  });

  test('bootstrap has no debug persistence bypass or in-memory fallback', () {
    final String bootstrap = _read('lib/app/bootstrap.dart');
    expect(bootstrap, isNot(contains('runApp(const NasabApp())')));
    expect(bootstrap, isNot(contains("fileName: 'nasab.db'" )));
    expect(bootstrap, contains('DeviceKeyNamespace.development'));
    expect(bootstrap, contains('DeviceKeyNamespace.production'));
    final String app = _read('lib/app/nasab_app.dart');
    expect(app, isNot(contains('LocalTreesController()')));
    expect(app, contains('startupErrorTitle'));
  });

  test('no hard-coded published passphrase in generated or test source', () {
    // Only test sources and the single migration module may mention it.
    const String legacyPassphrase = 'nasab-local-device-passphrase';
    final List<String> forbidden = <String>[];
    for (final File file in _dartFilesUnder('lib')) {
      final String relative = p
          .relative(file.path, from: Directory.current.path)
          .replaceAll(r'\', '/');
      if (relative == 'lib/data/database/device_database.dart') {
        continue;
      }
      if (file.readAsStringSync().contains(legacyPassphrase)) {
        forbidden.add(relative);
      }
    }
    expect(forbidden, isEmpty);
  });
}
