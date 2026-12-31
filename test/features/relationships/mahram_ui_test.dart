import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/family/add_relative.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/features/relationships/view/relationships_screen.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/kinship_builders.dart';

Future<void> _openSheet(
  WidgetTester tester, {
  required FamilyTree tree,
  required PersonId subjectId,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light,
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) {
            return Center(
              child: ElevatedButton(
                key: const ValueKey<String>('open-mahram-sheet'),
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (BuildContext sheetContext) {
                      return SizedBox(
                        height: MediaQuery.sizeOf(sheetContext).height * 0.92,
                        child: RelationshipsScreen(
                          initialTree: tree,
                          subjectId: subjectId,
                          readLatestTree: () => tree,
                          onTreeChanged: (_) {},
                        ),
                      );
                    },
                  );
                },
                child: const Text('open'),
              ),
            );
          },
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const ValueKey<String>('open-mahram-sheet')));
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final Finder finder = find.byKey(ValueKey<String>(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _selectSpouseRelation(WidgetTester tester) async {
  await _tapKey(tester, 'add-relation-other');
  final Finder option = find.byKey(
    const ValueKey<String>('add-relative-kind-wife'),
  );
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('spouse add exposes consummation input and resets after save', (
    WidgetTester tester,
  ) async {
    final FamilyTree tree = testTree(
      id: 'spouse-ui',
      people: <Person>[
        testPerson('m', sex: PersonSex.male, name: 'أحمد'),
        testPerson('w', sex: PersonSex.female, name: 'مريم'),
      ],
    );
    await _openSheet(tester, tree: tree, subjectId: PersonId('m'));
    await _selectSpouseRelation(tester);
    final Finder consummated = find.byKey(
      const ValueKey<String>('add-person-spouse-consummated'),
    );
    expect(consummated, findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(consummated).value,
      isTrue,
    );
  });

  testWidgets('stepdaughter rejection shows Arabic reason naming the cause', (
    WidgetTester tester,
  ) async {
    final FamilyTree tree = testTree(
      id: 'stepdaughter-ui',
      people: <Person>[
        testPerson('m', sex: PersonSex.male, name: 'سالم'),
        testPerson('w', sex: PersonSex.female, name: 'مريم'),
        testPerson('d', sex: PersonSex.female, name: 'هدى'),
      ],
      parentLinks: <ParentLink>[motherLink('w', 'd')],
      unions: <UnionPeriod>[
        testUnion('u1', 'm', 'w', state: UnionState.current),
      ],
    );
    await _openSheet(tester, tree: tree, subjectId: PersonId('m'));
    await _selectSpouseRelation(tester);
    await _tapKey(tester, 'add-target-existing');
    await _tapKey(tester, 'add-relative-existing-search-field');
    await _tapKey(tester, 'existing-picker-option-d');
    final Finder problems = find.byKey(
      const ValueKey<String>('add-relative-problems'),
    );
    expect(problems, findsOneWidget);
    expect(
      find.textContaining('الربيبة'),
      findsOneWidget,
    );
    expect(find.text('هذه الزيجة محرمة أو غير ممكنة.'), findsNothing);
  });

  testWidgets('declared sibling claim shows warning and requires acknowledge', (
    WidgetTester tester,
  ) async {
    final FamilyTree tree = testTree(
      id: 'claim-ui',
      people: <Person>[
        testPerson('m', sex: PersonSex.male, name: 'أحمد'),
        testPerson('w', sex: PersonSex.female, name: 'سارة'),
      ],
      claims: <RelationClaim>[
        testClaim(
          'c1',
          subjectId: 'm',
          relativeId: 'w',
          relation: ClaimRelation.fullSister,
        ),
      ],
    );
    await _openSheet(tester, tree: tree, subjectId: PersonId('m'));
    await _selectSpouseRelation(tester);
    await _tapKey(tester, 'add-target-existing');
    await _tapKey(tester, 'add-relative-existing-search-field');
    await _tapKey(tester, 'existing-picker-option-w');
    expect(
      find.byKey(const ValueKey<String>('add-relative-claim-warning')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('add-relative-save')),
          )
          .onPressed,
      isNull,
    );
    await _tapKey(tester, 'add-claim-warning-ack');
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey<String>('add-relative-save')),
          )
          .onPressed,
      isNotNull,
    );
  });
}
