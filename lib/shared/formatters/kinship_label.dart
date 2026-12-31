import '../../domain/family/claim.dart';
import '../../domain/family/family_tree.dart';
import '../../domain/family/parent_link.dart';
import '../../domain/family/person.dart';
import '../../domain/kinship/kinship_engine.dart';
import '../../domain/kinship/relation_code.dart';
import '../../domain/kinship/relation_evidence.dart';
import '../../domain/kinship/relation_meaning.dart';
import '../../domain/kinship/resolution/relation_ranker.dart';
import '../../l10n/app_localizations.dart';
import 'kinship_lineage_phrase.dart';
import 'localized_digits.dart';

/// Groups of the Arabic kinship display dictionary in docs/Nasab.md.
///
/// Each proven [RelationCode] belongs to one primary group. Relations that are
/// composed from documented role paths (for example a spouse's parent or an
/// uncle's wife) use [KinshipPathLabelFormatter] and the same dictionary.
enum KinshipDictionaryGroup {
  family,
  ancestors,
  branches,
  siblings,
  bothSides,
  distantGenerations,
  affinity,
  inLaws,
  otherRelations,
  extendedFamily,
}

/// Display-ready label for one completed kinship resolution.
class KinshipDisplayLabel {
  KinshipDisplayLabel({
    required this.primaryCode,
    required this.primary,
    required Iterable<String> allLabels,
    Iterable<String> historicalLabels = const <String>[],
    Iterable<RelationClaim> pendingClaims = const <RelationClaim>[],
    required this.additionalBadge,
    required this.isUndetermined,
    required this.isIncomplete,
    required this.isDeclaredOnly,
    required this.notice,
    this.usesComposedLayout = false,
  }) : allLabels = List<String>.unmodifiable(allLabels),
       historicalLabels = List<String>.unmodifiable(historicalLabels),
       pendingClaims = List<RelationClaim>.unmodifiable(pendingClaims);

  final RelationCode primaryCode;
  final String primary;
  final List<String> allLabels;

  /// Labels of relations that are proven only through historical/ended unions.
  /// They stay out of the current card but remain available in details.
  final List<String> historicalLabels;
  final List<RelationClaim> pendingClaims;

  /// Arabic `+٢`-style badge when the count is exact, "other relations" when
  /// the search is incomplete, or `null` when no additional indicator applies.
  final String? additionalBadge;
  final bool isUndetermined;
  final bool isIncomplete;
  final bool isDeclaredOnly;
  final String? notice;

  /// Whether the primary wording is composed from a confirmed path and needs
  /// the readable two-line card treatment with a full tooltip/semantics.
  final bool usesComposedLayout;
}

/// Formats kinship meanings and counters from the center's perspective.
///
/// The formatter only turns stable [RelationCode] values and resolution numbers
/// into localized display text. It never derives a relation, guesses a sex or
/// changes the ranked order produced by the domain layer. Missing evidence has
/// an explicit fallback label instead of being presented as a relation.
class KinshipLabelFormatter {
  const KinshipLabelFormatter(this.localizations);

  final AppLocalizations localizations;

  static const Map<RelationCode, KinshipDictionaryGroup>
  dictionaryGroups = <RelationCode, KinshipDictionaryGroup>{
    RelationCode.father: KinshipDictionaryGroup.family,
    RelationCode.mother: KinshipDictionaryGroup.family,
    RelationCode.son: KinshipDictionaryGroup.family,
    RelationCode.daughter: KinshipDictionaryGroup.family,
    RelationCode.childUnspecified: KinshipDictionaryGroup.family,
    RelationCode.wife: KinshipDictionaryGroup.family,
    RelationCode.husband: KinshipDictionaryGroup.family,
    RelationCode.spouseUnspecified: KinshipDictionaryGroup.family,
    RelationCode.fullBrother: KinshipDictionaryGroup.siblings,
    RelationCode.fullSister: KinshipDictionaryGroup.siblings,
    RelationCode.fullSiblingUnspecified: KinshipDictionaryGroup.siblings,
    RelationCode.paternalBrother: KinshipDictionaryGroup.siblings,
    RelationCode.paternalSister: KinshipDictionaryGroup.siblings,
    RelationCode.paternalSiblingUnspecified: KinshipDictionaryGroup.siblings,
    RelationCode.maternalBrother: KinshipDictionaryGroup.siblings,
    RelationCode.maternalSister: KinshipDictionaryGroup.siblings,
    RelationCode.maternalSiblingUnspecified: KinshipDictionaryGroup.siblings,
    RelationCode.brotherUnspecified: KinshipDictionaryGroup.siblings,
    RelationCode.sisterUnspecified: KinshipDictionaryGroup.siblings,
    RelationCode.siblingUnspecified: KinshipDictionaryGroup.siblings,
    RelationCode.brothersSon: KinshipDictionaryGroup.siblings,
    RelationCode.brothersDaughter: KinshipDictionaryGroup.siblings,
    RelationCode.brothersChildUnspecified: KinshipDictionaryGroup.siblings,
    RelationCode.sistersSon: KinshipDictionaryGroup.siblings,
    RelationCode.sistersDaughter: KinshipDictionaryGroup.siblings,
    RelationCode.sistersChildUnspecified: KinshipDictionaryGroup.siblings,
    RelationCode.siblingsSon: KinshipDictionaryGroup.siblings,
    RelationCode.siblingsDaughter: KinshipDictionaryGroup.siblings,
    RelationCode.siblingsChildUnspecified: KinshipDictionaryGroup.siblings,
    RelationCode.siblingsDescendantMale: KinshipDictionaryGroup.siblings,
    RelationCode.siblingsDescendantFemale: KinshipDictionaryGroup.siblings,
    RelationCode.siblingsDescendantUnspecified: KinshipDictionaryGroup.siblings,
    RelationCode.paternalGrandfather: KinshipDictionaryGroup.ancestors,
    RelationCode.paternalGrandmother: KinshipDictionaryGroup.ancestors,
    RelationCode.maternalGrandfather: KinshipDictionaryGroup.ancestors,
    RelationCode.maternalGrandmother: KinshipDictionaryGroup.ancestors,
    RelationCode.paternalGreatGrandfather: KinshipDictionaryGroup.ancestors,
    RelationCode.paternalGreatGrandmother: KinshipDictionaryGroup.ancestors,
    RelationCode.maternalGreatGrandfather: KinshipDictionaryGroup.ancestors,
    RelationCode.maternalGreatGrandmother: KinshipDictionaryGroup.ancestors,
    RelationCode.sonsSon: KinshipDictionaryGroup.branches,
    RelationCode.sonsDaughter: KinshipDictionaryGroup.branches,
    RelationCode.sonsChildUnspecified: KinshipDictionaryGroup.branches,
    RelationCode.daughtersSon: KinshipDictionaryGroup.branches,
    RelationCode.daughtersDaughter: KinshipDictionaryGroup.branches,
    RelationCode.daughtersChildUnspecified: KinshipDictionaryGroup.branches,
    RelationCode.grandson: KinshipDictionaryGroup.branches,
    RelationCode.granddaughter: KinshipDictionaryGroup.branches,
    RelationCode.grandchildUnspecified: KinshipDictionaryGroup.branches,
    RelationCode.greatGrandson: KinshipDictionaryGroup.branches,
    RelationCode.greatGranddaughter: KinshipDictionaryGroup.branches,
    RelationCode.greatGrandchildUnspecified: KinshipDictionaryGroup.branches,
    RelationCode.paternalUncle: KinshipDictionaryGroup.bothSides,
    RelationCode.paternalAunt: KinshipDictionaryGroup.bothSides,
    RelationCode.fatherSiblingUnspecified: KinshipDictionaryGroup.bothSides,
    RelationCode.maternalUncle: KinshipDictionaryGroup.bothSides,
    RelationCode.maternalAunt: KinshipDictionaryGroup.bothSides,
    RelationCode.motherSiblingUnspecified: KinshipDictionaryGroup.bothSides,
    RelationCode.paternalUncleSon: KinshipDictionaryGroup.bothSides,
    RelationCode.paternalUncleDaughter: KinshipDictionaryGroup.bothSides,
    RelationCode.paternalUncleChildUnspecified:
        KinshipDictionaryGroup.bothSides,
    RelationCode.paternalAuntSon: KinshipDictionaryGroup.bothSides,
    RelationCode.paternalAuntDaughter: KinshipDictionaryGroup.bothSides,
    RelationCode.paternalAuntChildUnspecified: KinshipDictionaryGroup.bothSides,
    RelationCode.maternalUncleSon: KinshipDictionaryGroup.bothSides,
    RelationCode.maternalUncleDaughter: KinshipDictionaryGroup.bothSides,
    RelationCode.maternalUncleChildUnspecified:
        KinshipDictionaryGroup.bothSides,
    RelationCode.maternalAuntSon: KinshipDictionaryGroup.bothSides,
    RelationCode.maternalAuntDaughter: KinshipDictionaryGroup.bothSides,
    RelationCode.maternalAuntChildUnspecified: KinshipDictionaryGroup.bothSides,
    RelationCode.paternalCousinMale: KinshipDictionaryGroup.bothSides,
    RelationCode.paternalCousinFemale: KinshipDictionaryGroup.bothSides,
    RelationCode.paternalCousinUnspecified: KinshipDictionaryGroup.bothSides,
    RelationCode.maternalCousinMale: KinshipDictionaryGroup.bothSides,
    RelationCode.maternalCousinFemale: KinshipDictionaryGroup.bothSides,
    RelationCode.maternalCousinUnspecified: KinshipDictionaryGroup.bothSides,
    RelationCode.paternalGreatUncle: KinshipDictionaryGroup.distantGenerations,
    RelationCode.paternalGreatAunt: KinshipDictionaryGroup.distantGenerations,
    RelationCode.paternalGreatSiblingUnspecified:
        KinshipDictionaryGroup.distantGenerations,
    RelationCode.maternalGreatUncle: KinshipDictionaryGroup.distantGenerations,
    RelationCode.maternalGreatAunt: KinshipDictionaryGroup.distantGenerations,
    RelationCode.maternalGreatSiblingUnspecified:
        KinshipDictionaryGroup.distantGenerations,
    RelationCode.paternalDistantCousinMale:
        KinshipDictionaryGroup.distantGenerations,
    RelationCode.paternalDistantCousinFemale:
        KinshipDictionaryGroup.distantGenerations,
    RelationCode.paternalDistantCousinUnspecified:
        KinshipDictionaryGroup.distantGenerations,
    RelationCode.maternalDistantCousinMale:
        KinshipDictionaryGroup.distantGenerations,
    RelationCode.maternalDistantCousinFemale:
        KinshipDictionaryGroup.distantGenerations,
    RelationCode.maternalDistantCousinUnspecified:
        KinshipDictionaryGroup.distantGenerations,
    RelationCode.sonsWife: KinshipDictionaryGroup.affinity,
    RelationCode.sistersHusband: KinshipDictionaryGroup.inLaws,
    RelationCode.daughtersHusband: KinshipDictionaryGroup.inLaws,
    RelationCode.wifesSistersHusband: KinshipDictionaryGroup.inLaws,
    RelationCode.husbandsBrothersWife: KinshipDictionaryGroup.otherRelations,
    RelationCode.coWife: KinshipDictionaryGroup.otherRelations,
    RelationCode.brothersWife: KinshipDictionaryGroup.extendedFamily,
    RelationCode.wifesFather: KinshipDictionaryGroup.inLaws,
    RelationCode.wifesMother: KinshipDictionaryGroup.inLaws,
    RelationCode.husbandsFather: KinshipDictionaryGroup.inLaws,
    RelationCode.husbandsMother: KinshipDictionaryGroup.inLaws,
    RelationCode.wifesBrother: KinshipDictionaryGroup.inLaws,
    RelationCode.wifesSister: KinshipDictionaryGroup.inLaws,
    RelationCode.husbandsBrother: KinshipDictionaryGroup.inLaws,
    RelationCode.husbandsSister: KinshipDictionaryGroup.inLaws,
    RelationCode.fathersWife: KinshipDictionaryGroup.extendedFamily,
    RelationCode.mothersHusband: KinshipDictionaryGroup.extendedFamily,
    RelationCode.stepson: KinshipDictionaryGroup.extendedFamily,
    RelationCode.stepdaughter: KinshipDictionaryGroup.extendedFamily,
    RelationCode.paternalUncleWife: KinshipDictionaryGroup.inLaws,
    RelationCode.maternalUncleWife: KinshipDictionaryGroup.inLaws,
    RelationCode.paternalAuntHusband: KinshipDictionaryGroup.inLaws,
    RelationCode.maternalAuntHusband: KinshipDictionaryGroup.inLaws,
    RelationCode.husbandsSistersHusband: KinshipDictionaryGroup.inLaws,
    RelationCode.wifesBrothersWife: KinshipDictionaryGroup.inLaws,
    RelationCode.grandsonsWife: KinshipDictionaryGroup.inLaws,
    RelationCode.motherOfMyChildren: KinshipDictionaryGroup.otherRelations,
    RelationCode.fatherOfMyChildren: KinshipDictionaryGroup.otherRelations,
    RelationCode.granddaughtersHusband: KinshipDictionaryGroup.inLaws,
    RelationCode.husbandsGrandfather: KinshipDictionaryGroup.inLaws,
    RelationCode.husbandsGrandmother: KinshipDictionaryGroup.inLaws,
    RelationCode.wifesGrandfather: KinshipDictionaryGroup.inLaws,
    RelationCode.wifesGrandmother: KinshipDictionaryGroup.inLaws,
    RelationCode.fosterFather: KinshipDictionaryGroup.extendedFamily,
    RelationCode.fosterMother: KinshipDictionaryGroup.extendedFamily,
    RelationCode.fosterChildMale: KinshipDictionaryGroup.extendedFamily,
    RelationCode.fosterChildFemale: KinshipDictionaryGroup.extendedFamily,
    RelationCode.fosterChildUnspecified: KinshipDictionaryGroup.extendedFamily,
    RelationCode.composedPath: KinshipDictionaryGroup.otherRelations,
  };

  static Iterable<RelationCode> codesInGroup(KinshipDictionaryGroup group) =>
      dictionaryGroups.entries
          .where(
            (MapEntry<RelationCode, KinshipDictionaryGroup> entry) =>
                entry.value == group,
          )
          .map(
            (MapEntry<RelationCode, KinshipDictionaryGroup> entry) => entry.key,
          );

  /// The Arabic or English display label for one stable relation code.
  ///
  /// Special meanings `search_incomplete` and `undetermined` never become a
  /// guessed relation; they keep explicit fallback wording.
  String labelForCode(RelationCode code) => switch (code) {
    RelationCode.father => localizations.relationFather,
    RelationCode.mother => localizations.relationMother,
    RelationCode.son => localizations.relationSon,
    RelationCode.daughter => localizations.relationDaughter,
    RelationCode.childUnspecified => localizations.relationChildUnspecified,
    RelationCode.fullBrother => localizations.relationFullBrother,
    RelationCode.fullSister => localizations.relationFullSister,
    RelationCode.fullSiblingUnspecified =>
      localizations.relationFullSiblingUnspecified,
    RelationCode.paternalBrother => localizations.relationPaternalBrother,
    RelationCode.paternalSister => localizations.relationPaternalSister,
    RelationCode.paternalSiblingUnspecified =>
      localizations.relationPaternalSiblingUnspecified,
    RelationCode.maternalBrother => localizations.relationMaternalBrother,
    RelationCode.maternalSister => localizations.relationMaternalSister,
    RelationCode.maternalSiblingUnspecified =>
      localizations.relationMaternalSiblingUnspecified,
    RelationCode.brotherUnspecified => localizations.relationBrotherUnspecified,
    RelationCode.sisterUnspecified => localizations.relationSisterUnspecified,
    RelationCode.siblingUnspecified => localizations.relationSiblingUnspecified,
    RelationCode.paternalGrandfather =>
      localizations.relationPaternalGrandfather,
    RelationCode.paternalGrandmother =>
      localizations.relationPaternalGrandmother,
    RelationCode.maternalGrandfather =>
      localizations.relationMaternalGrandfather,
    RelationCode.maternalGrandmother =>
      localizations.relationMaternalGrandmother,
    RelationCode.paternalGreatGrandfather =>
      localizations.relationPaternalGreatGrandfather,
    RelationCode.paternalGreatGrandmother =>
      localizations.relationPaternalGreatGrandmother,
    RelationCode.maternalGreatGrandfather =>
      localizations.relationMaternalGreatGrandfather,
    RelationCode.maternalGreatGrandmother =>
      localizations.relationMaternalGreatGrandmother,
    RelationCode.sonsSon => localizations.relationSonsSon,
    RelationCode.sonsDaughter => localizations.relationSonsDaughter,
    RelationCode.sonsChildUnspecified =>
      localizations.relationSonsChildUnspecified,
    RelationCode.daughtersSon => localizations.relationDaughtersSon,
    RelationCode.daughtersDaughter => localizations.relationDaughtersDaughter,
    RelationCode.daughtersChildUnspecified =>
      localizations.relationDaughtersChildUnspecified,
    RelationCode.grandson => localizations.relationGrandson,
    RelationCode.granddaughter => localizations.relationGranddaughter,
    RelationCode.grandchildUnspecified =>
      localizations.relationGrandchildUnspecified,
    RelationCode.greatGrandson => localizations.relationGreatGrandson,
    RelationCode.greatGranddaughter => localizations.relationGreatGranddaughter,
    RelationCode.greatGrandchildUnspecified =>
      localizations.relationGreatGrandchildUnspecified,
    RelationCode.brothersSon => localizations.relationBrothersSon,
    RelationCode.brothersDaughter => localizations.relationBrothersDaughter,
    RelationCode.brothersChildUnspecified =>
      localizations.relationBrothersChildUnspecified,
    RelationCode.sistersSon => localizations.relationSistersSon,
    RelationCode.sistersDaughter => localizations.relationSistersDaughter,
    RelationCode.sistersChildUnspecified =>
      localizations.relationSistersChildUnspecified,
    RelationCode.siblingsSon => localizations.relationSiblingsSon,
    RelationCode.siblingsDaughter => localizations.relationSiblingsDaughter,
    RelationCode.siblingsChildUnspecified =>
      localizations.relationSiblingsChildUnspecified,
    RelationCode.siblingsDescendantMale =>
      localizations.relationSiblingsDescendantMale,
    RelationCode.siblingsDescendantFemale =>
      localizations.relationSiblingsDescendantFemale,
    RelationCode.siblingsDescendantUnspecified =>
      localizations.relationSiblingsDescendantUnspecified,
    RelationCode.paternalUncle => localizations.relationPaternalUncle,
    RelationCode.paternalAunt => localizations.relationPaternalAunt,
    RelationCode.fatherSiblingUnspecified =>
      localizations.relationFatherSiblingUnspecified,
    RelationCode.maternalUncle => localizations.relationMaternalUncle,
    RelationCode.maternalAunt => localizations.relationMaternalAunt,
    RelationCode.motherSiblingUnspecified =>
      localizations.relationMotherSiblingUnspecified,
    RelationCode.paternalGreatUncle => localizations.relationPaternalGreatUncle,
    RelationCode.paternalGreatAunt => localizations.relationPaternalGreatAunt,
    RelationCode.paternalGreatSiblingUnspecified =>
      localizations.relationPaternalGreatSiblingUnspecified,
    RelationCode.maternalGreatUncle => localizations.relationMaternalGreatUncle,
    RelationCode.maternalGreatAunt => localizations.relationMaternalGreatAunt,
    RelationCode.maternalGreatSiblingUnspecified =>
      localizations.relationMaternalGreatSiblingUnspecified,
    RelationCode.paternalUncleSon => localizations.relationPaternalUncleSon,
    RelationCode.paternalUncleDaughter =>
      localizations.relationPaternalUncleDaughter,
    RelationCode.paternalUncleChildUnspecified =>
      localizations.relationPaternalUncleChildUnspecified,
    RelationCode.paternalAuntSon => localizations.relationPaternalAuntSon,
    RelationCode.paternalAuntDaughter =>
      localizations.relationPaternalAuntDaughter,
    RelationCode.paternalAuntChildUnspecified =>
      localizations.relationPaternalAuntChildUnspecified,
    RelationCode.maternalUncleSon => localizations.relationMaternalUncleSon,
    RelationCode.maternalUncleDaughter =>
      localizations.relationMaternalUncleDaughter,
    RelationCode.maternalUncleChildUnspecified =>
      localizations.relationMaternalUncleChildUnspecified,
    RelationCode.maternalAuntSon => localizations.relationMaternalAuntSon,
    RelationCode.maternalAuntDaughter =>
      localizations.relationMaternalAuntDaughter,
    RelationCode.maternalAuntChildUnspecified =>
      localizations.relationMaternalAuntChildUnspecified,
    RelationCode.paternalCousinMale => localizations.relationPaternalCousinMale,
    RelationCode.paternalCousinFemale =>
      localizations.relationPaternalCousinFemale,
    RelationCode.paternalCousinUnspecified =>
      localizations.relationPaternalCousinUnspecified,
    RelationCode.maternalCousinMale => localizations.relationMaternalCousinMale,
    RelationCode.maternalCousinFemale =>
      localizations.relationMaternalCousinFemale,
    RelationCode.maternalCousinUnspecified =>
      localizations.relationMaternalCousinUnspecified,
    RelationCode.paternalDistantCousinMale =>
      localizations.relationPaternalDistantCousinMale,
    RelationCode.paternalDistantCousinFemale =>
      localizations.relationPaternalDistantCousinFemale,
    RelationCode.paternalDistantCousinUnspecified =>
      localizations.relationPaternalDistantCousinUnspecified,
    RelationCode.maternalDistantCousinMale =>
      localizations.relationMaternalDistantCousinMale,
    RelationCode.maternalDistantCousinFemale =>
      localizations.relationMaternalDistantCousinFemale,
    RelationCode.maternalDistantCousinUnspecified =>
      localizations.relationMaternalDistantCousinUnspecified,
    RelationCode.wife => localizations.relationWife,
    RelationCode.husband => localizations.relationHusband,
    RelationCode.spouseUnspecified => localizations.relationSpouseUnspecified,
    RelationCode.brothersWife => localizations.relationBrothersWife,
    RelationCode.sistersHusband => localizations.relationSistersHusband,
    RelationCode.sonsWife => localizations.relationSonsWife,
    RelationCode.daughtersHusband => localizations.relationDaughtersHusband,
    RelationCode.wifesSistersHusband =>
      localizations.relationWifesSistersHusband,
    RelationCode.husbandsBrothersWife =>
      localizations.relationHusbandsBrothersWife,
    RelationCode.coWife => localizations.relationCoWife,
    RelationCode.wifesFather => localizations.relationWifesFather,
    RelationCode.wifesMother => localizations.relationWifesMother,
    RelationCode.husbandsFather => localizations.relationHusbandsFather,
    RelationCode.husbandsMother => localizations.relationHusbandsMother,
    RelationCode.wifesBrother => localizations.relationWifesBrother,
    RelationCode.wifesSister => localizations.relationWifesSister,
    RelationCode.husbandsBrother => localizations.relationHusbandsBrother,
    RelationCode.husbandsSister => localizations.relationHusbandsSister,
    RelationCode.fathersWife => localizations.relationFathersWife,
    RelationCode.mothersHusband => localizations.relationMothersHusband,
    RelationCode.stepson => localizations.relationStepson,
    RelationCode.stepdaughter => localizations.relationStepdaughter,
    RelationCode.paternalUncleWife => localizations.relationPaternalUncleWife,
    RelationCode.maternalUncleWife => localizations.relationMaternalUncleWife,
    RelationCode.paternalAuntHusband =>
      localizations.relationPaternalAuntHusband,
    RelationCode.maternalAuntHusband =>
      localizations.relationMaternalAuntHusband,
    RelationCode.husbandsSistersHusband =>
      localizations.relationHusbandsSistersHusband,
    RelationCode.wifesBrothersWife => localizations.relationWifesBrothersWife,
    RelationCode.grandsonsWife => localizations.relationGrandsonsWife,
    RelationCode.motherOfMyChildren => localizations.relationMotherOfMyChildren,
    RelationCode.fatherOfMyChildren => localizations.relationFatherOfMyChildren,
    RelationCode.granddaughtersHusband =>
      localizations.relationGranddaughtersHusband,
    RelationCode.husbandsGrandfather =>
      localizations.relationHusbandsGrandfather,
    RelationCode.husbandsGrandmother =>
      localizations.relationHusbandsGrandmother,
    RelationCode.wifesGrandfather => localizations.relationWifesGrandfather,
    RelationCode.wifesGrandmother => localizations.relationWifesGrandmother,
    RelationCode.fosterFather => localizations.relationFosterFather,
    RelationCode.fosterMother => localizations.relationFosterMother,
    RelationCode.fosterChildMale => localizations.relationFosterChildMale,
    RelationCode.fosterChildFemale => localizations.relationFosterChildFemale,
    RelationCode.fosterChildUnspecified =>
      localizations.relationFosterChildUnspecified,
    RelationCode.composedPath => localizations.relationComposedPath,
    RelationCode.searchIncomplete => localizations.relationSearchIncomplete,
    RelationCode.undetermined => localizations.relationUndetermined,
  };

  /// Formats one derived meaning; unproven meanings keep their fallback.
  ///
  /// When [tree] is supplied, deep lineage labels use the recorded sex of the
  /// intermediate people to compose the exact branch (for example
  /// `ابن ابنة حفيدي` versus `ابن ابن حفيدي`). Without it the depth still
  /// distinguishes generations, using the documented generic branch wording.
  String labelForMeaning(RelationMeaning meaning, {FamilyTree? tree}) {
    if (meaning.code == RelationCode.undetermined) {
      return localizations.relationUndetermined;
    }
    if (meaning.code == RelationCode.searchIncomplete) {
      return localizations.relationSearchIncomplete;
    }
    return labelForProven(meaning.code, meaning.evidence, tree: tree);
  }

  /// Formats one proven relation code with its primary [evidence].
  ///
  /// Stable codes such as `greatGrandson` cover every descendant three or more
  /// generations below the center. The card label uses the exact lineage depth
  /// from [LineagePathEvidence] so the third, fourth and fifth generations do
  /// not collapse into one wording. Non-lineage evidence and claims keep the
  /// plain dictionary label.
  String labelForProven(
    RelationCode code,
    RelationEvidence? evidence, {
    FamilyTree? tree,
  }) {
    if (code == RelationCode.composedPath && evidence is ComposedPathEvidence) {
      return _composedPathLabel(evidence, tree);
    }
    if (evidence is ClaimDerivedLineageEvidence) {
      final bool isGreatCollateral = _isGreatCollateralCode(code);
      final bool isDistantCousin = _isDistantCousinCode(code);
      if (isGreatCollateral || (isDistantCousin && tree != null)) {
        return composeKinshipBridgeLineagePhrase(
          ascendingSteps: evidence.ascendingSteps,
          bridgeFromPersonId: evidence.bridgeFromPersonId,
          bridgeToPersonId: evidence.bridgeToPersonId,
          descendingSteps: evidence.descendingSteps,
          tree: tree,
          localizations: localizations,
          labelForCode: labelForCode,
          targetSexOverride: isDistantCousin ? null : _targetSexForCode(code),
        ).nominative;
      }
      return labelForCode(code);
    }
    if (evidence is LineagePathEvidence) {
      final String? descendant = _descendantDepthLabel(code, evidence, tree);
      if (descendant != null) {
        return descendant;
      }
      final String? ancestor = _ancestorDepthLabel(code, evidence, tree);
      if (ancestor != null) {
        return ancestor;
      }
      final bool isGreatCollateral = _isGreatCollateralCode(code);
      final bool isDistantCousin = _isDistantCousinCode(code);
      if (isGreatCollateral || (isDistantCousin && tree != null)) {
        return composeKinshipLineagePhrase(
          steps: evidence.steps,
          tree: tree,
          localizations: localizations,
          labelForCode: labelForCode,
          targetSexOverride: isDistantCousin ? null : _targetSexForCode(code),
        ).nominative;
      }
    }
    return labelForCode(code);
  }

  /// Formats the primary label, all proven labels and the exact/incomplete
  /// additional-relation indicator of [resolution].
  KinshipDisplayLabel formatResolution(
    KinshipResolution resolution, {
    FamilyTree? tree,
  }) {
    final RelationRanker ranker = const RelationRanker();
    final List<RelationMeaning> visibleProven = <RelationMeaning>[];
    final List<String> currentLabels = <String>[];
    final List<String> historicalLabels = <String>[];
    for (final RelationMeaning meaning in resolution.meanings) {
      if (!meaning.isProven) {
        currentLabels.add(labelForMeaning(meaning, tree: tree));
        continue;
      }
      bool isHistorical;
      try {
        isHistorical =
            ranker.priorityOf(meaning).tier == RelationTier.historical;
      } on ArgumentError {
        isHistorical = false;
      }
      if (isHistorical) {
        historicalLabels.add(labelForMeaning(meaning, tree: tree));
      } else {
        visibleProven.add(meaning);
        currentLabels.add(labelForMeaning(meaning, tree: tree));
      }
    }
    final RelationMeaning? primaryMeaning = visibleProven.isNotEmpty
        ? visibleProven.first
        : (!resolution.primary.isProven ||
                  ranker.priorityOf(resolution.primary).tier !=
                      RelationTier.historical
              ? resolution.primary
              : null);
    final RelationMeaning primaryToShow =
        primaryMeaning ?? const RelationMeaning.undetermined();
    final bool isDeclaredOnly = resolution.meanings.any(
      (RelationMeaning meaning) =>
          meaning.isProven && meaning.evidence is ClaimEvidence,
    );
    final String? additionalBadge;
    if (!resolution.isComplete) {
      additionalBadge = localizations.relationMoreRelations;
    } else {
      final int count = visibleProven.length > 1 ? visibleProven.length - 1 : 0;
      additionalBadge = count > 0 ? formatAdditionalCount(count) : null;
    }
    return KinshipDisplayLabel(
      primaryCode: primaryToShow.code,
      primary: labelForMeaning(primaryToShow, tree: tree),
      allLabels: currentLabels,
      historicalLabels: historicalLabels,
      pendingClaims: resolution.pendingClaims,
      additionalBadge: additionalBadge,
      isUndetermined: resolution.isUndetermined,
      isIncomplete: resolution.isSearchIncomplete,
      isDeclaredOnly: isDeclaredOnly,
      notice: isDeclaredOnly ? localizations.relationDeclaredOnlyNotice : null,
      usesComposedLayout: _usesComposedLayout(primaryToShow, tree),
    );
  }

  bool _usesComposedLayout(RelationMeaning meaning, FamilyTree? tree) {
    if (!meaning.isProven) {
      return false;
    }
    if (meaning.code == RelationCode.composedPath) {
      return true;
    }
    final RelationEvidence? evidence = meaning.evidence;
    if (evidence is ClaimDerivedLineageEvidence) {
      if (_isGreatCollateralCode(meaning.code)) {
        return true;
      }
      return _isDistantCousinCode(meaning.code) && tree != null;
    }
    if (evidence is! LineagePathEvidence) {
      return false;
    }
    if (_isGreatCollateralCode(meaning.code)) {
      return true;
    }
    return _isDistantCousinCode(meaning.code) && tree != null;
  }

  /// Formats an exact positive count as `+٢` in Arabic or `+2` in English, and
  /// returns an empty string when there is no additional relation to show.
  String formatAdditionalCount(int count) {
    if (count <= 0) {
      return '';
    }
    final String digits = formatLocalizedDigits(
      count,
      useArabicIndicDigits: localizations.localeName.startsWith('ar'),
    );
    return '+$digits';
  }

  /// Localized title of one dictionary coverage group.
  String groupLabel(KinshipDictionaryGroup group) => switch (group) {
    KinshipDictionaryGroup.family => localizations.dictionaryGroupFamily,
    KinshipDictionaryGroup.ancestors => localizations.dictionaryGroupAncestors,
    KinshipDictionaryGroup.branches => localizations.dictionaryGroupBranches,
    KinshipDictionaryGroup.siblings => localizations.dictionaryGroupSiblings,
    KinshipDictionaryGroup.bothSides => localizations.dictionaryGroupBothSides,
    KinshipDictionaryGroup.distantGenerations =>
      localizations.dictionaryGroupDistantGenerations,
    KinshipDictionaryGroup.affinity => localizations.dictionaryGroupAffinity,
    KinshipDictionaryGroup.inLaws => localizations.dictionaryGroupInLaws,
    KinshipDictionaryGroup.otherRelations =>
      localizations.dictionaryGroupOtherRelations,
    KinshipDictionaryGroup.extendedFamily =>
      localizations.dictionaryGroupExtendedFamily,
  };

  String _composedPathLabel(ComposedPathEvidence evidence, FamilyTree? tree) {
    final List<ComposedPathStep> steps = evidence.steps;
    if (steps.isEmpty) {
      return localizations.relationComposedPath;
    }
    _ComposedPhrase phrase = _composedFirstStep(steps.first, tree);
    for (int index = 1; index < steps.length; index++) {
      phrase = _composedAppend(phrase, steps[index], tree);
    }
    return phrase.nominative;
  }

  _ComposedPhrase _composedFirstStep(ComposedPathStep step, FamilyTree? tree) {
    switch (step.kind) {
      case ComposedPathStepKind.toParent:
        final ParentRole? role = step.parentLink?.role;
        if (role == ParentRole.father) {
          return _ComposedPhrase.same(localizations.relationFather);
        }
        if (role == ParentRole.mother) {
          return _ComposedPhrase.same(localizations.relationMother);
        }
        return _ComposedPhrase.same(switch (tree
            ?.personById(step.toPersonId)
            ?.sex) {
          PersonSex.male => localizations.relationFather,
          PersonSex.female => localizations.relationMother,
          null => localizations.composedFirstParentUnspecified,
        });
      case ComposedPathStepKind.toChild:
        return _ComposedPhrase.same(switch (tree
            ?.personById(step.toPersonId)
            ?.sex) {
          PersonSex.male => localizations.relationSon,
          PersonSex.female => localizations.relationDaughter,
          null => localizations.relationChildUnspecified,
        });
      case ComposedPathStepKind.spouse:
        return _ComposedPhrase.same(switch (tree
            ?.personById(step.toPersonId)
            ?.sex) {
          PersonSex.male => localizations.relationHusband,
          PersonSex.female => localizations.relationWife,
          null => localizations.relationSpouseUnspecified,
        });
      case ComposedPathStepKind.sibling:
        return _ComposedPhrase.same(switch (tree
            ?.personById(step.toPersonId)
            ?.sex) {
          PersonSex.male => localizations.relationSiblingPlainMale,
          PersonSex.female => localizations.relationSiblingPlainFemale,
          null => localizations.relationSiblingPlainUnspecified,
        });
    }
  }

  _ComposedPhrase _composedAppend(
    _ComposedPhrase phrase,
    ComposedPathStep step,
    FamilyTree? tree,
  ) {
    final String inner = _composedOf(phrase);
    switch (step.kind) {
      case ComposedPathStepKind.toParent:
        final ParentRole? role = step.parentLink?.role;
        if (role == ParentRole.father) {
          return _ComposedPhrase.same(localizations.composedFatherOf(inner));
        }
        if (role == ParentRole.mother) {
          return _ComposedPhrase.same(localizations.composedMotherOf(inner));
        }
        return _ComposedPhrase.same(switch (tree
            ?.personById(step.toPersonId)
            ?.sex) {
          PersonSex.male => localizations.composedFatherOf(inner),
          PersonSex.female => localizations.composedMotherOf(inner),
          null => localizations.composedParentOfUnspecified(inner),
        });
      case ComposedPathStepKind.toChild:
        return _ComposedPhrase.same(switch (tree
            ?.personById(step.toPersonId)
            ?.sex) {
          PersonSex.male => localizations.composedSonOf(inner),
          PersonSex.female => localizations.composedDaughterOf(inner),
          null => localizations.composedChildOfUnspecified(inner),
        });
      case ComposedPathStepKind.spouse:
        return _ComposedPhrase.same(switch (tree
            ?.personById(step.toPersonId)
            ?.sex) {
          PersonSex.male => localizations.composedHusbandOf(inner),
          PersonSex.female => localizations.composedWifeOf(inner),
          null => localizations.composedSpouseOfUnspecified(inner),
        });
      case ComposedPathStepKind.sibling:
        final PersonSex? sex = tree?.personById(step.toPersonId)?.sex;
        if (sex == PersonSex.male) {
          return _ComposedPhrase(
            localizations.composedBrotherOf(inner),
            localizations.composedBrotherGenitiveOf(inner),
          );
        }
        if (sex == PersonSex.female) {
          return _ComposedPhrase.same(localizations.composedSisterOf(inner));
        }
        return _ComposedPhrase.same(
          localizations.composedSiblingOfUnspecified(inner),
        );
    }
  }

  String _composedOf(_ComposedPhrase phrase) {
    final String value = phrase.genitive;
    if (value.isEmpty || !localizations.localeName.startsWith('en')) {
      return value;
    }
    return '${value[0].toLowerCase()}${value.substring(1)}';
  }

  String? _descendantDepthLabel(
    RelationCode code,
    LineagePathEvidence evidence,
    FamilyTree? tree,
  ) {
    final bool isDeepDescendant =
        code == RelationCode.greatGrandson ||
        code == RelationCode.greatGranddaughter ||
        code == RelationCode.greatGrandchildUnspecified;
    if (!isDeepDescendant ||
        evidence.ascentLength != 0 ||
        evidence.descentLength < 3 ||
        evidence.steps.length != evidence.descentLength) {
      return null;
    }
    if (evidence.descentLength == 3) {
      return labelForCode(code);
    }
    final List<LineageStep> steps = evidence.steps;
    final RelationCode baseCode;
    if (tree == null) {
      baseCode = RelationCode.greatGrandson;
    } else {
      baseCode = switch (tree.personById(steps[2].link.childId)?.sex) {
        PersonSex.male => RelationCode.greatGrandson,
        PersonSex.female => RelationCode.greatGranddaughter,
        null => RelationCode.greatGrandchildUnspecified,
      };
    }
    _DepthPhrase phrase = _DepthPhrase.same(labelForCode(baseCode));
    for (int index = 3; index < steps.length; index++) {
      final PersonSex? sex;
      if (tree != null) {
        sex = tree.personById(steps[index].link.childId)?.sex;
      } else if (index == steps.length - 1) {
        sex = _descendantTargetSex(code);
      } else {
        sex = PersonSex.male;
      }
      phrase = _childPhrase(phrase, sex);
    }
    return phrase.nominative;
  }

  String? _ancestorDepthLabel(
    RelationCode code,
    LineagePathEvidence evidence,
    FamilyTree? tree,
  ) {
    final bool isDeepAncestor =
        code == RelationCode.paternalGreatGrandfather ||
        code == RelationCode.paternalGreatGrandmother ||
        code == RelationCode.maternalGreatGrandfather ||
        code == RelationCode.maternalGreatGrandmother;
    if (!isDeepAncestor ||
        evidence.descentLength != 0 ||
        evidence.ascentLength < 3 ||
        evidence.steps.length != evidence.ascentLength) {
      return null;
    }
    if (evidence.ascentLength == 3) {
      return labelForCode(code);
    }
    final List<LineageStep> steps = evidence.steps;
    final bool throughFather = steps[0].link.role == ParentRole.father;
    final bool baseIsMale = steps[2].link.role == ParentRole.father;
    final RelationCode baseCode = throughFather
        ? (baseIsMale
              ? RelationCode.paternalGreatGrandfather
              : RelationCode.paternalGreatGrandmother)
        : (baseIsMale
              ? RelationCode.maternalGreatGrandfather
              : RelationCode.maternalGreatGrandmother);
    _DepthPhrase phrase = _DepthPhrase.same(labelForCode(baseCode));
    for (int index = 3; index < steps.length; index++) {
      final PersonSex? sex;
      if (tree != null) {
        sex = tree.personById(steps[index].link.parentId)?.sex;
      } else if (index == steps.length - 1) {
        sex = _ancestorTargetSex(code);
      } else {
        sex = PersonSex.male;
      }
      phrase = _parentPhrase(phrase, sex);
    }
    return phrase.nominative;
  }

  String _of(_DepthPhrase phrase) {
    final String value = phrase.genitive;
    if (value.isEmpty || !localizations.localeName.startsWith('en')) {
      return value;
    }
    return '${value[0].toLowerCase()}${value.substring(1)}';
  }

  _DepthPhrase _childPhrase(_DepthPhrase parent, PersonSex? sex) {
    final String inner = _of(parent);
    return _DepthPhrase.same(switch (sex) {
      PersonSex.male => localizations.pathSonOf(inner),
      PersonSex.female => localizations.pathDaughterOf(inner),
      null => localizations.pathChildOfUnspecified(inner),
    });
  }

  _DepthPhrase _parentPhrase(_DepthPhrase child, PersonSex? sex) {
    final String inner = _of(child);
    return switch (sex) {
      PersonSex.male => _DepthPhrase(
        localizations.pathFatherOf(inner),
        localizations.pathFatherGenitiveOf(inner),
      ),
      PersonSex.female => _DepthPhrase.same(localizations.pathMotherOf(inner)),
      null => _DepthPhrase.same(localizations.pathParentOfUnspecified(inner)),
    };
  }

  PersonSex? _descendantTargetSex(RelationCode code) => switch (code) {
    RelationCode.greatGrandson => PersonSex.male,
    RelationCode.greatGranddaughter => PersonSex.female,
    _ => null,
  };

  PersonSex? _ancestorTargetSex(RelationCode code) => switch (code) {
    RelationCode.paternalGreatGrandfather ||
    RelationCode.maternalGreatGrandfather => PersonSex.male,
    RelationCode.paternalGreatGrandmother ||
    RelationCode.maternalGreatGrandmother => PersonSex.female,
    _ => null,
  };
}

bool _isGreatCollateralCode(RelationCode code) =>
    code == RelationCode.paternalGreatUncle ||
    code == RelationCode.paternalGreatAunt ||
    code == RelationCode.paternalGreatSiblingUnspecified ||
    code == RelationCode.maternalGreatUncle ||
    code == RelationCode.maternalGreatAunt ||
    code == RelationCode.maternalGreatSiblingUnspecified;

bool _isDistantCousinCode(RelationCode code) =>
    code == RelationCode.paternalDistantCousinMale ||
    code == RelationCode.paternalDistantCousinFemale ||
    code == RelationCode.paternalDistantCousinUnspecified ||
    code == RelationCode.maternalDistantCousinMale ||
    code == RelationCode.maternalDistantCousinFemale ||
    code == RelationCode.maternalDistantCousinUnspecified;

PersonSex? _targetSexForCode(RelationCode code) => switch (code) {
  RelationCode.paternalGreatUncle ||
  RelationCode.maternalGreatUncle => PersonSex.male,
  RelationCode.paternalGreatAunt ||
  RelationCode.maternalGreatAunt => PersonSex.female,
  _ => null,
};

class _DepthPhrase {
  const _DepthPhrase(this.nominative, this.genitive);

  const _DepthPhrase.same(String text) : nominative = text, genitive = text;

  final String nominative;
  final String genitive;
}

class _ComposedPhrase {
  const _ComposedPhrase(this.nominative, this.genitive);

  const _ComposedPhrase.same(String text) : nominative = text, genitive = text;

  final String nominative;
  final String genitive;
}
