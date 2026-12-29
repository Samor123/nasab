import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasab/domain/family/family_tree.dart';
import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/family/union_period.dart';
import 'package:nasab/domain/kinship/relation_code.dart';
import 'package:nasab/domain/kinship/relation_evidence.dart';
import 'package:nasab/l10n/app_localizations.dart';
import 'package:nasab/shared/formatters/kinship_label.dart';

import '../../support/f7_composed_path_oracle.dart';
import '../../support/kinship_builders.dart';

class _BuiltOraclePath {
  const _BuiltOraclePath(this.tree, this.evidence);

  final FamilyTree tree;
  final ComposedPathEvidence evidence;
}

PersonSex? _sexFromOracle(String? sex) => switch (sex) {
  'male' => PersonSex.male,
  'female' => PersonSex.female,
  _ => null,
};

_BuiltOraclePath _buildOraclePath(F7PhraseOracle oracle) {
  final List<Person> people = <Person>[];
  final List<ParentLink> links = <ParentLink>[];
  final List<UnionPeriod> unions = <UnionPeriod>[];
  final List<ComposedPathStep> steps = <ComposedPathStep>[];
  int sharedIndex = 0;

  PersonSex? sexOfStep(F7OracleStep step) {
    if (step.kind == 'parent') {
      return step.role == 'mother' ? PersonSex.female : PersonSex.male;
    }
    return _sexFromOracle(step.sex);
  }

  final int length = oracle.steps.length;
  people.add(testPerson('p0', name: 'center'));
  for (int index = 0; index < length; index++) {
    final F7OracleStep spec = oracle.steps[index];
    final String fromId = 'p$index';
    final String toId = 'p${index + 1}';
    people.add(testPerson(toId, sex: sexOfStep(spec), name: toId));
    switch (spec.kind) {
      case 'parent':
        final ParentLink link = ParentLink(
          parentId: PersonId(toId),
          childId: PersonId(fromId),
          role: spec.role == 'mother' ? ParentRole.mother : ParentRole.father,
          type: ParentLinkType.biological,
          status: ParentLinkStatus.confirmed,
        );
        links.add(link);
        steps.add(
          ComposedPathStep(
            kind: ComposedPathStepKind.toParent,
            fromPersonId: PersonId(fromId),
            toPersonId: PersonId(toId),
            parentLink: link,
          ),
        );
      case 'child':
        final ParentLink link = ParentLink(
          parentId: PersonId(fromId),
          childId: PersonId(toId),
          role: ParentRole.father,
          type: ParentLinkType.biological,
          status: ParentLinkStatus.confirmed,
        );
        links.add(link);
        steps.add(
          ComposedPathStep(
            kind: ComposedPathStepKind.toChild,
            fromPersonId: PersonId(fromId),
            toPersonId: PersonId(toId),
            parentLink: link,
          ),
        );
      case 'spouse':
        final UnionPeriod union = testUnion(
          'u${index + 1}',
          fromId,
          toId,
          state: UnionState.current,
        );
        unions.add(union);
        steps.add(
          ComposedPathStep(
            kind: ComposedPathStepKind.spouse,
            fromPersonId: PersonId(fromId),
            toPersonId: PersonId(toId),
            union: union,
          ),
        );
      case 'sibling':
        final String sharedId = 'shared${sharedIndex++}';
        people.add(testPerson(sharedId, sex: PersonSex.male));
        final ParentLink fromLink = testLink(
          parentId: sharedId,
          childId: fromId,
          role: ParentRole.father,
        );
        final ParentLink toLink = testLink(
          parentId: sharedId,
          childId: toId,
          role: ParentRole.father,
        );
        links.add(fromLink);
        links.add(toLink);
        final SiblingKind siblingKind = switch (spec.siblingKind) {
          'full' => SiblingKind.full,
          'paternal' => SiblingKind.paternal,
          'maternal' => SiblingKind.maternal,
          _ => SiblingKind.unspecified,
        };
        steps.add(
          ComposedPathStep(
            kind: ComposedPathStepKind.sibling,
            fromPersonId: PersonId(fromId),
            toPersonId: PersonId(toId),
            siblingEvidence: SiblingEvidence(
              kind: siblingKind,
              sharedParentIds: <PersonId>[PersonId(sharedId)],
              centerParentLinks: <ParentLink>[fromLink],
              targetParentLinks: <ParentLink>[toLink],
            ),
          ),
        );
    }
  }
  final FamilyTree tree = testTree(
    id: 'oracle_${oracle.id}',
    people: people,
    parentLinks: links,
    unions: unions,
  );
  return _BuiltOraclePath(tree, ComposedPathEvidence(steps: steps));
}

void main() {
  late AppLocalizations ar;
  late AppLocalizations en;
  late KinshipLabelFormatter arabic;
  late KinshipLabelFormatter english;

  setUpAll(() {
    ar = lookupAppLocalizations(const Locale('ar'));
    en = lookupAppLocalizations(const Locale('en'));
    arabic = KinshipLabelFormatter(ar);
    english = KinshipLabelFormatter(en);
  });

  test('oracle table covers every required role, gender and position', () {
    expect(f7ComposedPathPhraseOracle.length, greaterThanOrEqualTo(40));
    expect(
      f7ComposedPathPhraseOracle.map((F7PhraseOracle item) => item.id).toSet(),
      hasLength(f7ComposedPathPhraseOracle.length),
    );
    expect(
      f7ComposedPathPhraseOracle.every(
        (F7PhraseOracle item) =>
            item.arabic.trim().isNotEmpty && item.english.trim().isNotEmpty,
      ),
      isTrue,
    );
    expect(f7TestLocalMigrationScenarios, isNotEmpty);
    expect(
      f7TestLocalMigrationScenarios.every(
        (String scenario) => scenario.trim().isNotEmpty,
      ),
      isTrue,
    );
    expect(
      f7ComposedPathPhraseOracle.any(
        (F7PhraseOracle item) =>
            item.arabic.contains('والد أو والدة') ||
            item.arabic.contains('ابن أو ابنة') ||
            item.arabic.contains('أخ أو أخت'),
      ),
      isTrue,
    );
  });

  for (final F7PhraseOracle oracle in f7ComposedPathPhraseOracle) {
    test('oracle ${oracle.id} matches Arabic and English literally', () {
      final _BuiltOraclePath built = _buildOraclePath(oracle);
      final String arabicLabel = arabic.labelForProven(
        RelationCode.composedPath,
        built.evidence,
        tree: built.tree,
      );
      final String englishLabel = english.labelForProven(
        RelationCode.composedPath,
        built.evidence,
        tree: built.tree,
      );
      expect(arabicLabel, oracle.arabic, reason: '${oracle.id} ar');
      expect(englishLabel, oracle.english, reason: '${oracle.id} en');
      expect(arabicLabel, isNot(contains('عديل')));
      expect(arabicLabel, isNot(contains('زوجته')));
    });
  }
}
