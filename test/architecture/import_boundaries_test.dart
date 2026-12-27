import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'import_boundaries.dart';

void main() {
  group('repository lib import boundaries', () {
    test('all Dart files under lib are classified and pass', () {
      final ImportBoundaryReport report = analyzeLibDirectory(Directory('lib'));
      expect(report.violations, isEmpty, reason: report.violations.join('\n'));
      expect(report.scannedFiles, contains('main.dart'));

      final int dartFilesOnDisk = Directory('lib')
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where((File file) => file.path.endsWith('.dart'))
          .length;
      expect(
        report.scannedFiles.length + report.exemptGeneratedFiles.length,
        dartFilesOnDisk,
        reason: 'every Dart file under lib must be scanned or exempt',
      );
      for (final String path in report.scannedFiles) {
        expect(classifyLibrary(path).layer, isNot(LibraryLayer.unclassified));
      }
    });
  });

  group('layer dependency matrix from docs/Architecture.md', () {
    test('accepts allowed project and external dependencies', () {
      final Map<String, String> sources = <String, String>{
        'main.dart': '''
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/bootstrap.dart';
void main() {}
''',
        'app/bootstrap.dart': '''
import 'package:nasab/core/result.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/data/repositories/local_family_repository.dart';
import 'package:nasab/platform/security/device_key_store.dart';
import 'package:nasab/shared/widgets/empty_state.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
import 'package:nasab/l10n/app_ar.dart';
''',
        'core/result.dart': "import 'dart:async';",
        'domain/family/person.dart': '''
import 'dart:math';
import 'package:nasab/core/result.dart';
import '../validation/graph_validator.dart';
''',
        'domain/validation/graph_validator.dart':
            "import '../family/person.dart';",
        'application/family/add_relative.dart': '''
import 'package:nasab/core/result.dart';
import 'package:nasab/domain/family/person.dart';
''',
        'data/repositories/local_family_repository.dart': '''
import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:nasab/core/result.dart';
import 'package:nasab/domain/family/person.dart';
''',
        'platform/security/device_key_store.dart': '''
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:nasab/domain/ports/family_repository.dart';
''',
        'domain/ports/family_repository.dart': '',
        'shared/widgets/empty_state.dart': '''
import 'package:flutter/material.dart';
import 'package:nasab/core/result.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/l10n/app_ar.dart';
''',
        'l10n/app_ar.dart': "import 'package:flutter/widgets.dart';",
        'features/tree/view/tree_screen.dart': '''
import 'package:flutter/material.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/core/result.dart';
import 'package:nasab/shared/widgets/empty_state.dart';
import 'package:nasab/l10n/app_ar.dart';
import '../state/tree_controller.dart';
''',
        'features/tree/state/tree_controller.dart':
            "import 'package:nasab/domain/family/person.dart';",
      };

      final ImportBoundaryReport report = analyzeLibrarySources(sources);
      expect(report.violations, isEmpty, reason: report.violations.join('\n'));
      expect(report.passes, isTrue);
    });

    test('rejects a feature importing another feature', () {
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          'features/tree/view/tree_screen.dart':
              "import 'package:nasab/features/people/view/people_screen.dart';",
          'features/people/view/people_screen.dart': '',
        },
      );
      expect(report.violations, hasLength(1));
      expect(report.violations.single.rule, 'layer-boundary');
      expect(report.violations.single.message, contains('features/tree'));
      expect(report.violations.single.message, contains('features/people'));
    });

    test('rejects pure layers importing Flutter, packages or system SDK', () {
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          'core/result.dart': "import 'package:flutter/foundation.dart';",
          'domain/family/person.dart': "import 'package:sqflite/sqflite.dart';",
          'application/family/add_relative.dart': "import 'dart:io';",
          'domain/validation/graph_validator.dart':
              "import 'dart:ui' show Color;",
        },
      );
      expect(
        report.violations.map((ImportViolation v) => v.source).toSet(),
        <String>{
          'application/family/add_relative.dart',
          'core/result.dart',
          'domain/family/person.dart',
          'domain/validation/graph_validator.dart',
        },
      );
      expect(
        report.violations.every(
          (ImportViolation v) => v.rule == 'external-dependency',
        ),
        isTrue,
      );
    });

    test('rejects data importing application and platform importing data', () {
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          'application/family/add_relative.dart': '',
          'data/repositories/local_family_repository.dart':
              "import 'package:nasab/application/family/add_relative.dart';",
          'platform/security/device_key_store.dart': "import 'package:nasab/data/repositories/local_family_repository.dart';",
        },
      );
      expect(report.violations, hasLength(2));
      expect(
        report.violations.map((ImportViolation v) => v.source).toSet(),
        <String>{
          'data/repositories/local_family_repository.dart',
          'platform/security/device_key_store.dart',
        },
      );
    });

    test('UI layers may use Flutter but not system libraries', () {
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          'features/tree/view/tree_screen.dart': '''
import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'dart:io';
''',
          'shared/widgets/empty_state.dart': "import 'dart:io';",
          'app/bootstrap.dart': "import 'dart:ffi';",
          'l10n/app_ar.dart': "import 'dart:io';",
        },
      );
      expect(
        report.violations.map((ImportViolation v) => v.source).toSet(),
        <String>{
          'app/bootstrap.dart',
          'features/tree/view/tree_screen.dart',
          'l10n/app_ar.dart',
          'shared/widgets/empty_state.dart',
        },
      );
      expect(
        report.violations.every(
          (ImportViolation v) => v.message.contains('restricted'),
        ),
        isTrue,
      );
    });

    test('main may import app and Flutter but not data', () {
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          'main.dart': '''
import 'package:material_ui/material_ui.dart';
import 'package:nasab/data/database/app_database.dart';
''',
          'data/database/app_database.dart': '',
        },
      );
      expect(report.violations, hasLength(1));
      expect(report.violations.single.source, 'main.dart');
      expect(report.violations.single.rule, 'layer-boundary');
    });
  });

  group('synthetic failure cases', () {
    test('detects a UI feature importing the database via package:nasab', () {
      const String screen = 'features/people/view/people_screen.dart';
      const String database = 'data/database/app_database.dart';
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          screen: "import 'package:nasab/data/database/app_database.dart';",
          database: "import 'package:sqflite/sqflite.dart';",
        },
      );
      expect(report.passes, isFalse);
      final List<ImportViolation> violations = report.violationsFor(screen);
      expect(violations, hasLength(1));
      expect(violations.single.rule, 'layer-boundary');
      expect(
        violations.single.uri,
        'package:nasab/data/database/app_database.dart',
      );
      expect(violations.single.chain, <String>[screen, database]);
      expect(violations.single.message, contains('features/people'));
      expect(violations.single.message, contains('data'));
    });

    test('detects the same database import through a relative path', () {
      const String screen = 'features/people/view/people_screen.dart';
      const String database = 'data/database/app_database.dart';
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          screen: "import '../../../data/database/app_database.dart';",
          database: '',
        },
      );
      expect(report.passes, isFalse);
      final ImportViolation violation = report.violationsFor(screen).single;
      expect(violation.rule, 'layer-boundary');
      expect(violation.uri, '../../../data/database/app_database.dart');
      expect(violation.chain, <String>[screen, database]);
    });

    test('checks conditional import URIs as real dependencies', () {
      const String screen = 'features/tree/view/tree_screen.dart';
      const String database = 'data/database/app_database.dart';
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          screen: '''
import 'stub.dart'
    if (dart.library.io) 'package:nasab/data/database/app_database.dart';
''',
          'features/tree/view/stub.dart': '',
          database: '',
        },
      );
      final ImportViolation violation = report.violationsFor(screen).single;
      expect(violation.rule, 'layer-boundary');
      expect(violation.uri, 'package:nasab/data/database/app_database.dart');
      expect(violation.chain, <String>[screen, database]);
    });

    test('detects a package:nasab import from shared into data', () {
      const String widget = 'shared/widgets/person_avatar.dart';
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          widget: "import 'package:nasab/data/media/local_media_store.dart';",
          'data/media/local_media_store.dart': '',
        },
      );
      expect(report.violationsFor(widget).single.rule, 'layer-boundary');
      expect(report.violationsFor(widget).single.chain, <String>[
        widget,
        'data/media/local_media_store.dart',
      ]);
    });

    test('detects an export barrel hiding the database from the UI', () {
      const String screen = 'features/tree/view/tree_screen.dart';
      const String barrel = 'features/tree/barrel.dart';
      const String database = 'data/database/app_database.dart';
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          screen: "import 'package:nasab/features/tree/barrel.dart';",
          barrel: "export 'package:nasab/data/database/app_database.dart';",
          database: 'class AppDatabase {}',
        },
      );
      expect(report.passes, isFalse);
      final List<ImportViolation> screenViolations = report.violationsFor(
        screen,
      );
      expect(screenViolations, hasLength(1));
      expect(screenViolations.single.rule, 'export-chain');
      expect(screenViolations.single.chain, <String>[screen, barrel, database]);
      expect(report.violationsFor(barrel).single.rule, 'layer-boundary');
    });

    test('detects multi-hop export chains and tolerates export cycles', () {
      const String screen = 'features/tree/view/tree_screen.dart';
      const String barrel = 'features/tree/barrel.dart';
      const String nested = 'features/tree/barrels/nested.dart';
      const String database = 'data/database/app_database.dart';
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          screen: "import '../barrel.dart';",
          barrel: '''
export 'barrels/nested.dart';
export 'barrel.dart';
export '../shared_cycle.dart';
''',
          nested: "export 'package:nasab/data/database/app_database.dart';",
          database: '',
          'features/tree/shared_cycle.dart': '''
export 'barrel.dart';
import 'package:nasab/features/tree/view/tree_screen.dart';
''',
        },
      );
      final ImportViolation chainViolation = report
          .violationsFor(screen)
          .firstWhere((ImportViolation v) => v.rule == 'export-chain');
      expect(chainViolation.chain, <String>[screen, barrel, nested, database]);
      expect(
        report.violations.every(
          (ImportViolation v) =>
              !v.message.contains('StackOverflow') && v.line > 0,
        ),
        isTrue,
      );
    });

    test('detects a domain barrel re-exporting Flutter', () {
      const String person = 'domain/family/person.dart';
      const String barrel = 'domain/family/barrel.dart';
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          person: "import 'barrel.dart';",
          barrel: "export 'package:flutter/material.dart';",
        },
      );
      final ImportViolation fromPerson = report.violationsFor(person).single;
      expect(fromPerson.rule, 'export-chain');
      expect(fromPerson.chain.last, 'package:flutter/material.dart');
      expect(report.violationsFor(barrel).single.rule, 'external-dependency');
    });

    test('exempts only defined generated libraries as sources', () {
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          'features/tree/view/tree_screen.dart':
              "import 'package:nasab/data/database/app_database.g.dart';",
          'data/database/app_database.dart': '',
          'data/database/app_database.g.dart': '''
import 'package:nasab/features/tree/view/tree_screen.dart';
''',
          'data/database/app_database.freezed.dart': '''
import 'package:nasab/features/tree/view/tree_screen.dart';
''',
          'data/database/app_database.mocks.dart': '''
import 'package:nasab/features/tree/view/tree_screen.dart';
''',
          'l10n/app_localizations.dart': '''
import 'package:nasab/features/tree/view/tree_screen.dart';
''',
          'l10n/app_localizations_ar.dart': '''
import 'package:nasab/features/tree/view/tree_screen.dart';
''',
          'l10n/app_localizations_en.dart': '''
import 'package:nasab/features/tree/view/tree_screen.dart';
''',
          'features/tree/view/tree_screen.g.dart': '''
import 'package:nasab/data/database/app_database.dart';
''',
          'features/tree/view/not_generated_g.dart': '''
import 'package:nasab/data/database/app_database.dart';
''',
        },
      );

      expect(report.exemptGeneratedFiles, <String>[
        'data/database/app_database.freezed.dart',
        'data/database/app_database.g.dart',
        'data/database/app_database.mocks.dart',
        'features/tree/view/tree_screen.g.dart',
        'l10n/app_localizations.dart',
        'l10n/app_localizations_ar.dart',
        'l10n/app_localizations_en.dart',
      ]);
      expect(
        report.scannedFiles,
        containsAll(<String>[
          'data/database/app_database.dart',
          'features/tree/view/not_generated_g.dart',
          'features/tree/view/tree_screen.dart',
        ]),
      );
      expect(
        report.violationsFor('features/tree/view/not_generated_g.dart'),
        hasLength(1),
      );
      expect(
        report.violationsFor('features/tree/view/tree_screen.dart'),
        hasLength(1),
        reason: 'importing a generated data library is still a layer breach',
      );
      expect(
        report.violations.where(
          (ImportViolation v) =>
              v.source != 'features/tree/view/tree_screen.dart' &&
              v.source != 'features/tree/view/not_generated_g.dart',
        ),
        isEmpty,
      );
    });

    test('rejects generated name lookalikes outside the defined patterns', () {
      expect(isGeneratedLibrary('data/database/app_database.g.dart'), isTrue);
      expect(isGeneratedLibrary('domain/family/person.freezed.dart'), isTrue);
      expect(isGeneratedLibrary('test/mocks.mocks.dart'), isTrue);
      expect(isGeneratedLibrary('l10n/app_localizations.dart'), isTrue);
      expect(isGeneratedLibrary('l10n/app_localizations_ar.dart'), isTrue);
      expect(isGeneratedLibrary('l10n/other_localizations.dart'), isFalse);
      expect(
        isGeneratedLibrary('data/database/app_database.g.dart.dart'),
        isFalse,
      );
      expect(isGeneratedLibrary('data/database/app_database_g.dart'), isFalse);
    });

    test('detects escaping relative paths and unresolved libraries', () {
      const String source = 'app/bootstrap.dart';
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          source: '''
import '../../test/widget_test.dart';
import 'package:nasab/domain/missing.dart';
import 'missing_local.dart';
import '/absolute/path.dart';
''',
        },
      );
      final List<ImportViolation> violations = report.violationsFor(source);
      expect(violations, hasLength(4));
      expect(violations.map((ImportViolation v) => v.rule).toList(), <String>[
        'escapes-lib',
        'unresolved-import',
        'unresolved-import',
        'unresolved-import',
      ]);
    });

    test('rejects unclassified libraries and imports into them', () {
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          'utils/helpers.dart': "import 'package:nasab/core/result.dart';",
          'core/result.dart': '',
          'features/tree/view/tree_screen.dart':
              "import 'package:nasab/utils/helpers.dart';",
        },
      );
      final ImportViolation unclassified = report
          .violationsFor('utils/helpers.dart')
          .single;
      expect(unclassified.rule, 'unclassified-library');
      final ImportViolation importer = report
          .violationsFor('features/tree/view/tree_screen.dart')
          .single;
      expect(importer.rule, 'layer-boundary');
      expect(importer.chain, <String>[
        'features/tree/view/tree_screen.dart',
        'utils/helpers.dart',
      ]);
    });

    test('ignores commented or quoted text that looks like a directive', () {
      final ImportBoundaryReport report = analyzeLibrarySources(
        <String, String>{
          'domain/family/person.dart': '''
// import 'package:flutter/material.dart';
/* export 'package:nasab/data/database/app_database.dart';
   /* nested comment */
*/
library family.person;
const String note = "import 'package:flutter/material.dart';";
const String rawNote = r"import 'package:sqflite/sqflite.dart';";
class Person {}
''',
        },
      );
      expect(report.violations, isEmpty, reason: report.violations.join('\n'));
    });
  });
}
