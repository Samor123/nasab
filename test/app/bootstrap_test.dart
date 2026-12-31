import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/app_preferences.dart';
import 'package:nasab/app/bootstrap.dart';
import 'package:nasab/app/nasab_app.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/ports/family_repository.dart';
import 'package:nasab/features/trees/view/start_screen.dart';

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
  test('initializeAppServices keeps both services when both succeed', () async {
    final _FakeRepository repository = _FakeRepository();
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    final AppBootstrapServices services = await initializeAppServices(
      openRepository: () async => repository,
      loadPreferences: () async => controller,
    );

    expect(services.repository, same(repository));
    expect(services.preferences, same(controller));
  });

  test('repository failure does not discard loaded preferences', () async {
    final AppPreferencesController controller = AppPreferencesController();
    addTearDown(controller.dispose);

    final AppBootstrapServices services = await initializeAppServices(
      openRepository: () async => throw StateError('database unavailable'),
      loadPreferences: () async => controller,
    );

    expect(services.repository, isNull);
    expect(services.preferences, same(controller));
  });

  test('preferences failure does not discard an opened repository', () async {
    final _FakeRepository repository = _FakeRepository();

    final AppBootstrapServices services = await initializeAppServices(
      openRepository: () async => repository,
      loadPreferences: () async => throw StateError('preferences unavailable'),
    );

    expect(services.repository, same(repository));
    expect(services.preferences, isNull);
  });

  test('both failures resolve to empty services', () async {
    final AppBootstrapServices services = await initializeAppServices(
      openRepository: () async => throw StateError('repository'),
      loadPreferences: () async => throw StateError('preferences'),
    );

    expect(services.repository, isNull);
    expect(services.preferences, isNull);
  });

  testWidgets('debug bootstrap starts NasabApp with default auto preferences', (
    WidgetTester tester,
  ) async {
    await bootstrap();
    await tester.pumpAndSettle();

    expect(find.byType(NasabApp), findsOneWidget);
    expect(find.byType(StartScreen), findsOneWidget);
    final BuildContext context = tester.element(find.byType(StartScreen));
    expect(Theme.of(context).colorScheme.surface, const Color(0xFFFFFFFF));
    final MaterialApp app = tester.widget<MaterialApp>(
      find.byType(MaterialApp),
    );
    expect(app.theme, AppTheme.light);
    expect(app.darkTheme, AppTheme.dark);
    expect(app.themeMode, ThemeMode.system);
    expect(app.locale, const Locale('ar'));
  });
}
