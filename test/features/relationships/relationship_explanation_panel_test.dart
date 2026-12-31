import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/app/theme/app_theme.dart';
import 'package:nasab/application/perspective/relation_explanation.dart';
import 'package:nasab/domain/family/claim.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/kinship_engine.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_meaning.dart';
import 'package:nasab/features/relationships/widgets/relationship_explanation_panel.dart';
import 'package:nasab/l10n/app_localizations.dart';

import '../../support/kinship_builders.dart';
import '../../support/qa_domain_tree.dart';
import '../../support/qa_family.dart';

Widget _wrap(
  Widget child, {
  Locale locale = const Locale('ar'),
  ThemeMode themeMode = ThemeMode.light,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: themeMode,
    home: Scaffold(body: SafeArea(child: child)),
  );
}

RelationExplanationViewData _data(
  FamilyTree tree,
  String centerId,
  String targetId, {
  int selectedExplanationIndex = 0,
  bool incomplete = false,
  void Function(int index)? onSelectExplanation,
  void Function()? onClose,
}) {
  final KinshipResolution resolved = KinshipEngine(tree)
      .resolve(centerId: PersonId(centerId), targetId: PersonId(targetId));
  final KinshipResolution resolution = incomplete
      ? KinshipResolution(
          centerId: resolved.centerId,
          targetId: resolved.targetId,
          meanings: resolved.meanings,
          isComplete: false,
        )
      : resolved;
  return RelationExplanationViewData(
    tree: tree,
    centerId: PersonId(centerId),
    targetId: PersonId(targetId),
    resolution: resolution,
    selectedExplanationIndex: selectedExplanationIndex,
    onSelectExplanation: onSelectExplanation ?? (int index) {},
    onClose: onClose ?? () {},
  );
}

Widget _constrained(Widget panel, {double width = 360, double height = 460}) =>
    Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width, maxHeight: height),
        child: panel,
      ),
    );

void main() {
  late FamilyTree base;
  late FamilyTree affinity;
  late FamilyTree unknown;

  setUpAll(() {
    final QaFamilyDataset dataset = QaFamilyDataset.load();
    base = domainTreeFromFixture(dataset.treeById('base')!);
    affinity = domainTreeFromFixture(dataset.treeById('affinity')!);
    unknown = domainTreeFromFixture(dataset.treeById('unknown')!);
  });

  testWidgets(
    'lists both Khalid paths and selects or closes without changing data',
    (WidgetTester tester) async {
      final List<int> selected = <int>[];
      int closes = 0;
      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(
              data: _data(
                base,
                'p7',
                'p4',
                onSelectExplanation: selected.add,
                onClose: () => closes++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('relation-explanation-panel')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('relation-explanation-title')),
            )
            .data,
        'كيف نرتبط؟',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-subtitle'),
              ),
            )
            .data,
        'خالد من منظور عمر',
      );
      expect(
        find.byKey(
          const ValueKey<String>('relation-explanation-meaning-paternal_uncle'),
        ),
        findsOneWidget,
      );
      expect(find.text('عمي'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-0'),
              ),
            )
            .data,
        'أبي أحمد، أبوه محمد، ابنه خالد. إذن خالد عمي.',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-1'),
              ),
            )
            .data,
        'أبي أحمد، أمه فاطمة، ابنها خالد. إذن خالد عمي.',
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('relation-explanation-path-0')),
          matching: find.byIcon(Icons.radio_button_checked_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('relation-explanation-path-1')),
          matching: find.byIcon(Icons.radio_button_unchecked_rounded),
        ),
        findsOneWidget,
      );
      final Material selectedPath = tester.widget<Material>(
        find
            .ancestor(
              of: find.byKey(
                const ValueKey<String>('relation-explanation-path-0'),
              ),
              matching: find.byType(Material),
            )
            .first,
      );
      final Material unselectedPath = tester.widget<Material>(
        find
            .ancestor(
              of: find.byKey(
                const ValueKey<String>('relation-explanation-path-1'),
              ),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(
        (selectedPath.shape! as RoundedRectangleBorder).side,
        const BorderSide(color: Color(0xFF4338CA), width: 1.6),
      );
      expect(
        (unselectedPath.shape! as RoundedRectangleBorder).side,
        const BorderSide(color: Color(0xFF475569), width: 1),
      );
      expect(selectedPath.color, const Color(0x124F46E5));
      expect(unselectedPath.color, const Color(0xB3FFFFFF));

      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-path-1')),
      );
      await tester.pumpAndSettle();
      expect(selected, <int>[1]);

      await tester.tap(
        find.byKey(const ValueKey<String>('relation-explanation-close')),
      );
      await tester.pumpAndSettle();
      expect(closes, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reveals every distinct relation with its own path', (
    WidgetTester tester,
  ) async {
    final List<int> selected = <int>[];
    await tester.pumpWidget(
      _wrap(
        _constrained(
          RelationshipExplanationPanel(
            data: _data(
              affinity,
              'p1',
              'p5',
              selectedExplanationIndex: 1,
              onSelectExplanation: selected.add,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(
        const ValueKey<String>('relation-explanation-meaning-sisters_husband'),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey<String>(
          'relation-explanation-meaning-wifes_sisters_husband',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('صهري (زوج أختي)'), findsOneWidget);
    expect(find.text('عديلي (زوج أخت زوجتي)'), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('relation-explanation-sentence-0'),
            ),
          )
          .data,
      'أبي عادل، ابنته ندى، زوجها باسل. إذن باسل صهري (زوج أختي).',
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('relation-explanation-sentence-1'),
            ),
          )
          .data,
      'زوجتي مريم، أبوها حسن، ابنته هدى، زوجها باسل. إذن باسل عديلي (زوج أخت زوجتي).',
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('relation-explanation-path-1')),
        matching: find.byIcon(Icons.radio_button_checked_rounded),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('relation-explanation-path-0')),
    );
    await tester.pumpAndSettle();
    expect(selected, <int>[0]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'A06 shows two son-in-law relations with different paths for the same person',
    (WidgetTester tester) async {
      final FamilyTree tree = FamilyTree.fromIllustrativeParts(
        id: FamilyTreeId('a06_panel'),
        name: 'a06_panel',
        people: <Person>[
          ...base.people,
          testPerson('p9', sex: PersonSex.male, name: 'هاني'),
        ],
        parentLinks: base.parentLinks,
        unions: <UnionPeriod>[
          ...base.unions,
          testUnion('u2', 'p8', 'p9'),
          testUnion('u3', 'p5', 'p9'),
        ],
      );
      final KinshipResolution resolution = KinshipEngine(tree)
          .resolve(centerId: PersonId('p3'), targetId: PersonId('p9'));
      expect(
        resolution.meanings.map((RelationMeaning m) => m.code).toSet(),
        <RelationCode>{
          RelationCode.daughtersHusband,
          RelationCode.sistersHusband,
        },
      );

      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(data: _data(tree, 'p3', 'p9')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey<String>(
            'relation-explanation-meaning-daughters_husband',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>(
            'relation-explanation-meaning-sisters_husband',
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('صهري (زوج ابنتي)'), findsOneWidget);
      expect(find.text('صهري (زوج أختي)'), findsOneWidget);
      final List<String> sentences = <String>[
        for (int index = 0; index < 2; index++)
          tester
              .widget<Text>(
                find.byKey(
                  ValueKey<String>('relation-explanation-sentence-$index'),
                ),
              )
              .data!,
      ];
      expect(sentences, hasLength(2));
      expect(sentences.toSet(), <String>{
        'ابنتي ليان، زوجها هاني. إذن هاني صهري (زوج ابنتي).',
        'أبي محمد، ابنته سارة، زوجها هاني. إذن هاني صهري (زوج أختي).',
      });
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'localizes the panel title, subtitle, labels and paths in English',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(data: _data(base, 'p7', 'p4')),
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('relation-explanation-title')),
            )
            .data,
        'How are we related?',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-subtitle'),
              ),
            )
            .data,
        "خالد from عمر's perspective",
      );
      expect(find.text('My paternal uncle'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-0'),
              ),
            )
            .data,
        'My father أحمد, his father محمد, his son خالد. '
        'So خالد is my paternal uncle.',
      );
      expect(find.byTooltip('Close explanation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'keeps declaration-only, undetermined and incomplete wording explicit',
    (WidgetTester tester) async {
      FamilyTree claimTree = testTree(
        id: 'claim_panel',
        people: <Person>[
          testPerson('me', sex: PersonSex.male, name: 'أحمد'),
          testPerson('uncle', sex: PersonSex.male, name: 'سعيد'),
        ],
      );
      claimTree = acceptedTree(
        claimTree.tryAddClaim(
          testClaim(
            'c1',
            subjectId: 'me',
            relativeId: 'uncle',
            relation: ClaimRelation.maternalUncle,
          ),
        ),
      );
      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(data: _data(claimTree, 'me', 'uncle')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('خالي'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-0'),
              ),
            )
            .data,
        'إفادة مسجلة من المستخدم دون مسار مثبت',
      );
      expect(find.textContaining('إذن'), findsNothing);

      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(data: _data(unknown, 'p1', 'p4')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey<String>('relation-explanation-fallback-undetermined'),
        ),
        findsOneWidget,
      );
      expect(find.text('لم تتحدد القرابة من البيانات المتاحة'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(
              data: _data(base, 'p7', 'p4', selectedExplanationIndex: 0),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-incomplete')),
        findsNothing,
      );

      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(
              data: _data(base, 'p7', 'p4', incomplete: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('relation-explanation-incomplete')),
        findsOneWidget,
      );
      expect(find.text('لم يكتمل تحديد القرابة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'F15 shows the unspecified sibling reason for structural and declaration-only meanings in both languages',
    (WidgetTester tester) async {
      final FamilyTree sharedMotherOnly = testTree(
        id: 'panel_shared_mother',
        people: <Person>[
          testPerson('m', sex: PersonSex.female, name: 'الأم'),
          testPerson('a', sex: PersonSex.male, name: 'أحمد'),
          testPerson('b', sex: PersonSex.female, name: 'نورة'),
        ],
        parentLinks: <ParentLink>[motherLink('m', 'a'), motherLink('m', 'b')],
      );
      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(
              data: _data(sharedMotherOnly, 'a', 'b'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>(
                  'relation-explanation-meaning-sister_unspecified',
                ),
              ),
            )
            .data,
        'أختي',
      );
      final String arabicStructural = tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('relation-explanation-sentence-0'),
            ),
          )
          .data!;
      expect(
        arabicStructural,
        endsWith(
          'إذن نورة أختي. نوع الأخوّة غير محدد: لم يُسجَّل والد أحد الطرفين أو كلاهما.',
        ),
      );
      expect(arabicStructural, isNot(contains('(نوع الأخوّة غير محدد)')));

      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(
              data: _data(sharedMotherOnly, 'a', 'b'),
            ),
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      final String englishStructural = tester
          .widget<Text>(
            find.byKey(
              const ValueKey<String>('relation-explanation-sentence-0'),
            ),
          )
          .data!;
      expect(
        englishStructural,
        endsWith(
          'So نورة is my sister. '
          'Sibling type is unspecified: the father of one or both sides is not recorded.',
        ),
      );

      FamilyTree claimTree = testTree(
        id: 'panel_general_sibling_claim',
        people: <Person>[
          testPerson('me', sex: PersonSex.male, name: 'أحمد'),
          testPerson('other', sex: PersonSex.female, name: 'نورة'),
        ],
      );
      claimTree = acceptedTree(
        claimTree.tryAddClaim(
          testClaim(
            'c1',
            subjectId: 'me',
            relativeId: 'other',
            relation: ClaimRelation.siblingUnspecified,
          ),
        ),
      );
      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(data: _data(claimTree, 'me', 'other')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sentence-0'),
              ),
            )
            .data,
        'إفادة مسجلة من المستخدم دون مسار مثبت',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sibling-reason'),
              ),
            )
            .data,
        'نوع الأخوّة غير محدد: الإفادة المسجلة لم تحدد النوع.',
      );

      await tester.pumpWidget(
        _wrap(
          _constrained(
            RelationshipExplanationPanel(data: _data(claimTree, 'me', 'other')),
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey<String>('relation-explanation-sibling-reason'),
              ),
            )
            .data,
        'Sibling type is unspecified: the recorded declaration does not name it.',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'fits a narrow screen at 200 percent text in both languages and themes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      for (final ThemeMode mode in <ThemeMode>[
        ThemeMode.light,
        ThemeMode.dark,
      ]) {
        for (final Locale locale in <Locale>[
          const Locale('ar'),
          const Locale('en'),
        ]) {
          await tester.pumpWidget(
            _wrap(
              _constrained(
                RelationshipExplanationPanel(data: _data(base, 'p7', 'p4')),
                width: 296,
                height: 420,
              ),
              locale: locale,
              themeMode: mode,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$locale $mode');
          expect(
            find.byKey(const ValueKey<String>('relation-explanation-panel')),
            findsOneWidget,
          );
          expect(
            Directionality.of(
              tester.element(
                find.byKey(
                  const ValueKey<String>('relation-explanation-panel'),
                ),
              ),
            ),
            locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          );
        }
      }
    },
  );
}
