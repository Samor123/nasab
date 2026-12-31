import 'package:nasab/domain/family/parent_link.dart';
import 'package:nasab/domain/family/person.dart';
import 'package:nasab/domain/kinship/relation_code.dart';

/// One independently approved F15 oracle row for mixed collateral branches.
///
/// [ascentRoles] lists the biological parent roles from the center upward.
/// [descentSexes] lists the recorded sexes of the descending people, starting
/// with the branch sibling and ending with the target. The expectations are
/// literal Arabic and English phrases fixed before implementation.
class F15MixedCollateralOracleCase {
  const F15MixedCollateralOracleCase({
    required this.id,
    required this.ascentRoles,
    required this.descentSexes,
    required this.code,
    required this.arabic,
    required this.english,
  });

  final String id;
  final List<ParentRole> ascentRoles;
  final List<PersonSex?> descentSexes;
  final RelationCode code;
  final String arabic;
  final String english;
}

const ParentRole _f = ParentRole.father;
const ParentRole _m = ParentRole.mother;
const PersonSex _male = PersonSex.male;
const PersonSex _female = PersonSex.female;
const PersonSex? _unknown = null;

/// Literal expectations for the owner's mixed-branch sample, the four
/// grandparent sides at depths three, four and five, and distant cousins whose
/// branch, intermediate or target sex is unknown.
const List<F15MixedCollateralOracleCase> f15MixedCollateralOracle =
    <F15MixedCollateralOracleCase>[
      // Owner sample: son -> father -> paternal grandmother -> her parent ->
      // her sister. The stable code stays paternalGreatAunt while the phrase is
      // composed from the actual mixed path.
      F15MixedCollateralOracleCase(
        id: 'owner-sample',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'خالة أبي',
        english: 'maternal aunt of my father',
      ),

      // Depth 3: four grandparent sides x male/female/unknown.
      F15MixedCollateralOracleCase(
        id: 'd3-ff-male',
        ascentRoles: <ParentRole>[_f, _f, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.paternalGreatUncle,
        arabic: 'عم أبي',
        english: 'paternal uncle of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-ff-female',
        ascentRoles: <ParentRole>[_f, _f, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'عمة أبي',
        english: 'paternal aunt of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-ff-unknown',
        ascentRoles: <ParentRole>[_f, _f, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'عم أبي أو عمة أبي',
        english: 'paternal uncle of my father or paternal aunt of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-fm-male',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.paternalGreatUncle,
        arabic: 'خال أبي',
        english: 'maternal uncle of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-fm-female',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'خالة أبي',
        english: 'maternal aunt of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-fm-unknown',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'خال أبي أو خالة أبي',
        english: 'maternal uncle of my father or maternal aunt of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-mf-male',
        ascentRoles: <ParentRole>[_m, _f, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.maternalGreatUncle,
        arabic: 'عم أمي',
        english: 'paternal uncle of my mother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-mf-female',
        ascentRoles: <ParentRole>[_m, _f, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.maternalGreatAunt,
        arabic: 'عمة أمي',
        english: 'paternal aunt of my mother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-mf-unknown',
        ascentRoles: <ParentRole>[_m, _f, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'عم أمي أو عمة أمي',
        english: 'paternal uncle of my mother or paternal aunt of my mother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-mm-male',
        ascentRoles: <ParentRole>[_m, _m, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.maternalGreatUncle,
        arabic: 'خال أمي',
        english: 'maternal uncle of my mother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-mm-female',
        ascentRoles: <ParentRole>[_m, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.maternalGreatAunt,
        arabic: 'خالة أمي',
        english: 'maternal aunt of my mother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd3-mm-unknown',
        ascentRoles: <ParentRole>[_m, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'خال أمي أو خالة أمي',
        english: 'maternal uncle of my mother or maternal aunt of my mother',
      ),

      // Depth 4: all grandparent/branch-parent combinations x target sex.
      F15MixedCollateralOracleCase(
        id: 'd4-fff-male',
        ascentRoles: <ParentRole>[_f, _f, _f, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.paternalGreatUncle,
        arabic: 'عم جدي لأبي',
        english: 'paternal uncle of my paternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-fff-female',
        ascentRoles: <ParentRole>[_f, _f, _f, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'عمة جدي لأبي',
        english: 'paternal aunt of my paternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-fff-unknown',
        ascentRoles: <ParentRole>[_f, _f, _f, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'عم جدي لأبي أو عمة جدي لأبي',
        english: 'paternal uncle of my paternal grandfather or paternal aunt of my paternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-ffm-male',
        ascentRoles: <ParentRole>[_f, _f, _m, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.paternalGreatUncle,
        arabic: 'خال جدي لأبي',
        english: 'maternal uncle of my paternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-ffm-female',
        ascentRoles: <ParentRole>[_f, _f, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'خالة جدي لأبي',
        english: 'maternal aunt of my paternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-ffm-unknown',
        ascentRoles: <ParentRole>[_f, _f, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'خال جدي لأبي أو خالة جدي لأبي',
        english: 'maternal uncle of my paternal grandfather or maternal aunt of my paternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-fmf-male',
        ascentRoles: <ParentRole>[_f, _m, _f, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.paternalGreatUncle,
        arabic: 'عم جدتي لأبي',
        english: 'paternal uncle of my paternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-fmf-female',
        ascentRoles: <ParentRole>[_f, _m, _f, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'عمة جدتي لأبي',
        english: 'paternal aunt of my paternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-fmf-unknown',
        ascentRoles: <ParentRole>[_f, _m, _f, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'عم جدتي لأبي أو عمة جدتي لأبي',
        english: 'paternal uncle of my paternal grandmother or paternal aunt of my paternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-fmm-male',
        ascentRoles: <ParentRole>[_f, _m, _m, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.paternalGreatUncle,
        arabic: 'خال جدتي لأبي',
        english: 'maternal uncle of my paternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-fmm-female',
        ascentRoles: <ParentRole>[_f, _m, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'خالة جدتي لأبي',
        english: 'maternal aunt of my paternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-fmm-unknown',
        ascentRoles: <ParentRole>[_f, _m, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'خال جدتي لأبي أو خالة جدتي لأبي',
        english: 'maternal uncle of my paternal grandmother or maternal aunt of my paternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mff-male',
        ascentRoles: <ParentRole>[_m, _f, _f, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.maternalGreatUncle,
        arabic: 'عم جدي لأمي',
        english: 'paternal uncle of my maternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mff-female',
        ascentRoles: <ParentRole>[_m, _f, _f, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.maternalGreatAunt,
        arabic: 'عمة جدي لأمي',
        english: 'paternal aunt of my maternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mff-unknown',
        ascentRoles: <ParentRole>[_m, _f, _f, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'عم جدي لأمي أو عمة جدي لأمي',
        english: 'paternal uncle of my maternal grandfather or paternal aunt of my maternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mfm-male',
        ascentRoles: <ParentRole>[_m, _f, _m, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.maternalGreatUncle,
        arabic: 'خال جدي لأمي',
        english: 'maternal uncle of my maternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mfm-female',
        ascentRoles: <ParentRole>[_m, _f, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.maternalGreatAunt,
        arabic: 'خالة جدي لأمي',
        english: 'maternal aunt of my maternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mfm-unknown',
        ascentRoles: <ParentRole>[_m, _f, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'خال جدي لأمي أو خالة جدي لأمي',
        english: 'maternal uncle of my maternal grandfather or maternal aunt of my maternal grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mmf-male',
        ascentRoles: <ParentRole>[_m, _m, _f, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.maternalGreatUncle,
        arabic: 'عم جدتي لأمي',
        english: 'paternal uncle of my maternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mmf-female',
        ascentRoles: <ParentRole>[_m, _m, _f, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.maternalGreatAunt,
        arabic: 'عمة جدتي لأمي',
        english: 'paternal aunt of my maternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mmf-unknown',
        ascentRoles: <ParentRole>[_m, _m, _f, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'عم جدتي لأمي أو عمة جدتي لأمي',
        english: 'paternal uncle of my maternal grandmother or paternal aunt of my maternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mmm-male',
        ascentRoles: <ParentRole>[_m, _m, _m, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.maternalGreatUncle,
        arabic: 'خال جدتي لأمي',
        english: 'maternal uncle of my maternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mmm-female',
        ascentRoles: <ParentRole>[_m, _m, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.maternalGreatAunt,
        arabic: 'خالة جدتي لأمي',
        english: 'maternal aunt of my maternal grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd4-mmm-unknown',
        ascentRoles: <ParentRole>[_m, _m, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'خال جدتي لأمي أو خالة جدتي لأمي',
        english: 'maternal uncle of my maternal grandmother or maternal aunt of my maternal grandmother',
      ),

      // Depth 5: great-grandparent side and branch parent x target sex.
      F15MixedCollateralOracleCase(
        id: 'd5-fff-male',
        ascentRoles: <ParentRole>[_f, _f, _f, _f, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.paternalGreatUncle,
        arabic: 'عم جدي الأكبر لأبي',
        english: 'paternal uncle of my paternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-fff-female',
        ascentRoles: <ParentRole>[_f, _f, _f, _f, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'عمة جدي الأكبر لأبي',
        english: 'paternal aunt of my paternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-fff-unknown',
        ascentRoles: <ParentRole>[_f, _f, _f, _f, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'عم جدي الأكبر لأبي أو عمة جدي الأكبر لأبي',
        english: 'paternal uncle of my paternal great-grandfather or paternal aunt of my paternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-ffm-male',
        ascentRoles: <ParentRole>[_f, _f, _f, _m, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.paternalGreatUncle,
        arabic: 'خال جدي الأكبر لأبي',
        english: 'maternal uncle of my paternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-ffm-female',
        ascentRoles: <ParentRole>[_f, _f, _f, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'خالة جدي الأكبر لأبي',
        english: 'maternal aunt of my paternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-ffm-unknown',
        ascentRoles: <ParentRole>[_f, _f, _f, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'خال جدي الأكبر لأبي أو خالة جدي الأكبر لأبي',
        english: 'maternal uncle of my paternal great-grandfather or maternal aunt of my paternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-fmf-male',
        ascentRoles: <ParentRole>[_f, _f, _m, _f, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.paternalGreatUncle,
        arabic: 'عم جدتي الكبرى لأبي',
        english: 'paternal uncle of my paternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-fmf-female',
        ascentRoles: <ParentRole>[_f, _f, _m, _f, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'عمة جدتي الكبرى لأبي',
        english: 'paternal aunt of my paternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-fmf-unknown',
        ascentRoles: <ParentRole>[_f, _f, _m, _f, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'عم جدتي الكبرى لأبي أو عمة جدتي الكبرى لأبي',
        english: 'paternal uncle of my paternal great-grandmother or paternal aunt of my paternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-fmm-male',
        ascentRoles: <ParentRole>[_f, _f, _m, _m, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.paternalGreatUncle,
        arabic: 'خال جدتي الكبرى لأبي',
        english: 'maternal uncle of my paternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-fmm-female',
        ascentRoles: <ParentRole>[_f, _f, _m, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'خالة جدتي الكبرى لأبي',
        english: 'maternal aunt of my paternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-fmm-unknown',
        ascentRoles: <ParentRole>[_f, _f, _m, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'خال جدتي الكبرى لأبي أو خالة جدتي الكبرى لأبي',
        english: 'maternal uncle of my paternal great-grandmother or maternal aunt of my paternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mff-male',
        ascentRoles: <ParentRole>[_m, _f, _f, _f, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.maternalGreatUncle,
        arabic: 'عم جدي الأكبر لأمي',
        english: 'paternal uncle of my maternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mff-female',
        ascentRoles: <ParentRole>[_m, _f, _f, _f, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.maternalGreatAunt,
        arabic: 'عمة جدي الأكبر لأمي',
        english: 'paternal aunt of my maternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mff-unknown',
        ascentRoles: <ParentRole>[_m, _f, _f, _f, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'عم جدي الأكبر لأمي أو عمة جدي الأكبر لأمي',
        english: 'paternal uncle of my maternal great-grandfather or paternal aunt of my maternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mfm-male',
        ascentRoles: <ParentRole>[_m, _f, _f, _m, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.maternalGreatUncle,
        arabic: 'خال جدي الأكبر لأمي',
        english: 'maternal uncle of my maternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mfm-female',
        ascentRoles: <ParentRole>[_m, _f, _f, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.maternalGreatAunt,
        arabic: 'خالة جدي الأكبر لأمي',
        english: 'maternal aunt of my maternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mfm-unknown',
        ascentRoles: <ParentRole>[_m, _f, _f, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'خال جدي الأكبر لأمي أو خالة جدي الأكبر لأمي',
        english: 'maternal uncle of my maternal great-grandfather or maternal aunt of my maternal great-grandfather',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mmf-male',
        ascentRoles: <ParentRole>[_m, _f, _m, _f, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.maternalGreatUncle,
        arabic: 'عم جدتي الكبرى لأمي',
        english: 'paternal uncle of my maternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mmf-female',
        ascentRoles: <ParentRole>[_m, _f, _m, _f, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.maternalGreatAunt,
        arabic: 'عمة جدتي الكبرى لأمي',
        english: 'paternal aunt of my maternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mmf-unknown',
        ascentRoles: <ParentRole>[_m, _f, _m, _f, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'عم جدتي الكبرى لأمي أو عمة جدتي الكبرى لأمي',
        english: 'paternal uncle of my maternal great-grandmother or paternal aunt of my maternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mmm-male',
        ascentRoles: <ParentRole>[_m, _f, _m, _m, _f],
        descentSexes: <PersonSex?>[_male],
        code: RelationCode.maternalGreatUncle,
        arabic: 'خال جدتي الكبرى لأمي',
        english: 'maternal uncle of my maternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mmm-female',
        ascentRoles: <ParentRole>[_m, _f, _m, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.maternalGreatAunt,
        arabic: 'خالة جدتي الكبرى لأمي',
        english: 'maternal aunt of my maternal great-grandmother',
      ),
      F15MixedCollateralOracleCase(
        id: 'd5-mmm-unknown',
        ascentRoles: <ParentRole>[_m, _f, _m, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'خال جدتي الكبرى لأمي أو خالة جدتي الكبرى لأمي',
        english: 'maternal uncle of my maternal great-grandmother or maternal aunt of my maternal great-grandmother',
      ),

      // Mixed distant cousins and distributed unknown genders.
      F15MixedCollateralOracleCase(
        id: 'distant-paternal-uncle-son',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_male, _male],
        code: RelationCode.paternalDistantCousinMale,
        arabic: 'ابن خال أبي',
        english: 'son of maternal uncle of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'distant-maternal-aunt-daughter',
        ascentRoles: <ParentRole>[_m, _f, _m],
        descentSexes: <PersonSex?>[_female, _female],
        code: RelationCode.maternalDistantCousinFemale,
        arabic: 'ابنة عمة أمي',
        english: 'daughter of paternal aunt of my mother',
      ),
      F15MixedCollateralOracleCase(
        id: 'distant-unknown-branch-male',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_unknown, _male],
        code: RelationCode.paternalDistantCousinMale,
        arabic: 'ابن خال أبي أو ابن خالة أبي',
        english: 'son of maternal uncle of my father or son of maternal aunt of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'distant-known-branch-unknown-target',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_male, _unknown],
        code: RelationCode.paternalDistantCousinUnspecified,
        arabic: 'ابن خال أبي أو ابنة خال أبي',
        english: 'son of maternal uncle of my father or daughter of maternal uncle of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'distant-unknown-intermediate',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_male, _unknown, _male],
        code: RelationCode.paternalDistantCousinMale,
        arabic: 'ابن ابن خال أبي أو ابن ابنة خال أبي',
        english: 'son of son of maternal uncle of my father or son of daughter of maternal uncle of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'distant-unknown-branch-and-target',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_unknown, _unknown],
        code: RelationCode.paternalDistantCousinUnspecified,
        arabic: 'ابن خال أبي أو ابنة خال أبي أو ابن خالة أبي أو ابنة خالة أبي',
        english: 'son of maternal uncle of my father or daughter of maternal uncle of my father or son of maternal aunt of my father or daughter of maternal aunt of my father',
      ),
    ];

/// Literal expectations when [KinshipLabelFormatter.labelForProven] receives
/// no tree. Great uncle/aunt labels still compose from parent roles and the
/// code sex; distant cousins fall back to the stable dictionary label.
const List<F15MixedCollateralOracleCase> f15TreeNullOracle =
    <F15MixedCollateralOracleCase>[
      F15MixedCollateralOracleCase(
        id: 'tree-null-owner-great-aunt',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_female],
        code: RelationCode.paternalGreatAunt,
        arabic: 'خالة أبي',
        english: 'maternal aunt of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'tree-null-unknown-branch',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_unknown],
        code: RelationCode.paternalGreatSiblingUnspecified,
        arabic: 'خال أبي أو خالة أبي',
        english: 'maternal uncle of my father or maternal aunt of my father',
      ),
      F15MixedCollateralOracleCase(
        id: 'tree-null-distant-cousin-fallback',
        ascentRoles: <ParentRole>[_f, _m, _f],
        descentSexes: <PersonSex?>[_male, _male],
        code: RelationCode.paternalDistantCousinMale,
        arabic: 'قريب بعيد من جهة أبي',
        english: 'Distant paternal male cousin',
      ),
    ];

/// Reverse of the owner sample computed from a new inverted path, not by
/// reversing words.
const String f15ReverseOwnerCode = 'siblingsDescendantMale';
const String f15ReverseOwnerArabic = 'حفيد أحد إخوتي';
const String f15ReverseOwnerEnglish = "My sibling's grandson";
