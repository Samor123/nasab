import 'package:material_ui/material_ui.dart';

import '../../application/perspective/relation_explanation.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/family/union_period.dart';
import '../../features/relationships/widgets/relationship_explanation_panel.dart';
import '../../features/tree/view/tree_screen.dart';
import '../app_destination.dart';
import '../app_preferences.dart';
import '../section_placeholder.dart';
import '../settings_page.dart';

/// Maps shell destinations to their pages.
///
/// N15 replaces the tree placeholder with the static vertical tree view driven
/// by a small synthetic demo family; N17 wires the relationships explanation
/// panel builder into the tree screen without crossing feature imports; N18
/// gives the synthetic demo an owner card so "return to me" has a real target.
/// Later items replace the remaining placeholders and connect real local trees
/// without changing the shell navigation contract.
class AppRouter {
  const AppRouter();

  static final FamilyTree _sampleTree = _buildSampleTree();

  List<AppDestination> get destinations => AppDestination.values;

  Widget buildPage({
    required AppDestination destination,
    required AppPreferencesController preferences,
  }) {
    return switch (destination) {
      AppDestination.tree => TreeScreen(
        tree: _sampleTree,
        explanationPanelBuilder: (
          BuildContext context,
          RelationExplanationViewData data,
        ) => RelationshipExplanationPanel(data: data),
      ),
      AppDestination.settings => SettingsPage(preferences: preferences),
      _ => SectionPlaceholder(destination: destination),
    };
  }
}

/// Small synthetic family used only to demonstrate the N15 vertical drawing.
///
/// It is intentionally separate from the `qa/` test fixture, contains a person
/// with two current marriages so repeated positions are visible, and carries
/// no real family data. It will be replaced when local tree storage lands.
FamilyTree _buildSampleTree() {
  const ParentLinkType biological = ParentLinkType.biological;
  const ParentLinkStatus confirmed = ParentLinkStatus.confirmed;
  return FamilyTree.fromParts(
    id: FamilyTreeId('synthetic-demo'),
    name: 'synthetic-demo',
    ownerId: PersonId('s1'),
    people: <Person>[
      Person(id: PersonId('s1'), displayName: 'سالم', sex: PersonSex.male),
      Person(id: PersonId('s2'), displayName: 'جوهرة', sex: PersonSex.female),
      Person(id: PersonId('s3'), displayName: 'عائشة', sex: PersonSex.female),
      Person(id: PersonId('s4'), displayName: 'فهد', sex: PersonSex.male),
      Person(id: PersonId('s5'), displayName: 'لولوة', sex: PersonSex.female),
      Person(id: PersonId('s6'), displayName: 'راكان', sex: PersonSex.male),
      Person(id: PersonId('s7'), displayName: 'دانة', sex: PersonSex.female),
      Person(id: PersonId('s8'), displayName: 'بدر', sex: PersonSex.male),
    ],
    parentLinks: <ParentLink>[
      ParentLink(
        parentId: PersonId('s1'),
        childId: PersonId('s4'),
        role: ParentRole.father,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s2'),
        childId: PersonId('s4'),
        role: ParentRole.mother,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s1'),
        childId: PersonId('s5'),
        role: ParentRole.father,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s3'),
        childId: PersonId('s5'),
        role: ParentRole.mother,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s5'),
        childId: PersonId('s7'),
        role: ParentRole.mother,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s6'),
        childId: PersonId('s7'),
        role: ParentRole.father,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s5'),
        childId: PersonId('s8'),
        role: ParentRole.mother,
        type: biological,
        status: confirmed,
      ),
      ParentLink(
        parentId: PersonId('s6'),
        childId: PersonId('s8'),
        role: ParentRole.father,
        type: biological,
        status: confirmed,
      ),
    ],
    unions: <UnionPeriod>[
      UnionPeriod(
        id: UnionId('u1'),
        personAId: PersonId('s1'),
        personBId: PersonId('s2'),
        state: UnionState.current,
      ),
      UnionPeriod(
        id: UnionId('u2'),
        personAId: PersonId('s1'),
        personBId: PersonId('s3'),
        state: UnionState.current,
      ),
      UnionPeriod(
        id: UnionId('u3'),
        personAId: PersonId('s5'),
        personBId: PersonId('s6'),
        state: UnionState.current,
      ),
    ],
  );
}
