/// Stable machine meaning of a kinship relation from the center to a target.
///
/// The [code] value is the stable contract identifier used by tests and
/// formatters. It is independent from the Arabic or English wording and from
/// the center's display settings. Codes that are part of the synthetic fixture
/// contract are kept even before their inference rules land in later plan
/// items, so the vocabulary never shifts between layers.
///
/// Declaration order groups blood relations from the closest circle outward
/// and stays the stable tie-break order inside one ranking tier of
/// `RelationRanker`. Affinity codes follow the blood groups, then
/// [searchIncomplete], and [undetermined] always stays last.
enum RelationCode {
  // Direct lineage.
  father('father'),
  mother('mother'),
  son('son'),
  daughter('daughter'),
  childUnspecified('child_unspecified'),

  // Siblings.
  fullBrother('full_brother'),
  fullSister('full_sister'),
  fullSiblingUnspecified('full_sibling_unspecified'),
  paternalBrother('paternal_brother'),
  paternalSister('paternal_sister'),
  paternalSiblingUnspecified('paternal_sibling_unspecified'),
  maternalBrother('maternal_brother'),
  maternalSister('maternal_sister'),
  maternalSiblingUnspecified('maternal_sibling_unspecified'),
  brotherUnspecified('brother_unspecified'),
  sisterUnspecified('sister_unspecified'),
  siblingUnspecified('sibling_unspecified'),

  // Ancestors above the parents.
  paternalGrandfather('paternal_grandfather'),
  paternalGrandmother('paternal_grandmother'),
  maternalGrandfather('maternal_grandfather'),
  maternalGrandmother('maternal_grandmother'),
  paternalGreatGrandfather('paternal_great_grandfather'),
  paternalGreatGrandmother('paternal_great_grandmother'),
  maternalGreatGrandfather('maternal_great_grandfather'),
  maternalGreatGrandmother('maternal_great_grandmother'),

  // Descendants below the children.
  sonsSon('sons_son'),
  sonsDaughter('sons_daughter'),
  sonsChildUnspecified('sons_child_unspecified'),
  daughtersSon('daughters_son'),
  daughtersDaughter('daughters_daughter'),
  daughtersChildUnspecified('daughters_child_unspecified'),
  grandson('grandson'),
  granddaughter('granddaughter'),
  grandchildUnspecified('grandchild_unspecified'),
  greatGrandson('great_grandson'),
  greatGranddaughter('great_granddaughter'),
  greatGrandchildUnspecified('great_grandchild_unspecified'),

  // Descendants of siblings.
  brothersSon('brothers_son'),
  brothersDaughter('brothers_daughter'),
  brothersChildUnspecified('brothers_child_unspecified'),
  sistersSon('sisters_son'),
  sistersDaughter('sisters_daughter'),
  sistersChildUnspecified('sisters_child_unspecified'),
  siblingsSon('siblings_son'),
  siblingsDaughter('siblings_daughter'),
  siblingsChildUnspecified('siblings_child_unspecified'),
  siblingsDescendantMale('siblings_descendant_male'),
  siblingsDescendantFemale('siblings_descendant_female'),
  siblingsDescendantUnspecified('siblings_descendant_unspecified'),

  // Uncles and aunts: siblings of a parent or of a higher ancestor.
  paternalUncle('paternal_uncle'),
  paternalAunt('paternal_aunt'),
  fatherSiblingUnspecified('father_sibling_unspecified'),
  maternalUncle('maternal_uncle'),
  maternalAunt('maternal_aunt'),
  motherSiblingUnspecified('mother_sibling_unspecified'),
  paternalGreatUncle('paternal_great_uncle'),
  paternalGreatAunt('paternal_great_aunt'),
  paternalGreatSiblingUnspecified('paternal_great_sibling_unspecified'),
  maternalGreatUncle('maternal_great_uncle'),
  maternalGreatAunt('maternal_great_aunt'),
  maternalGreatSiblingUnspecified('maternal_great_sibling_unspecified'),

  // Cousins: children of uncles and aunts, and their further descendants.
  paternalUncleSon('paternal_uncle_son'),
  paternalUncleDaughter('paternal_uncle_daughter'),
  paternalUncleChildUnspecified('paternal_uncle_child_unspecified'),
  paternalAuntSon('paternal_aunt_son'),
  paternalAuntDaughter('paternal_aunt_daughter'),
  paternalAuntChildUnspecified('paternal_aunt_child_unspecified'),
  maternalUncleSon('maternal_uncle_son'),
  maternalUncleDaughter('maternal_uncle_daughter'),
  maternalUncleChildUnspecified('maternal_uncle_child_unspecified'),
  maternalAuntSon('maternal_aunt_son'),
  maternalAuntDaughter('maternal_aunt_daughter'),
  maternalAuntChildUnspecified('maternal_aunt_child_unspecified'),
  paternalCousinMale('paternal_cousin_male'),
  paternalCousinFemale('paternal_cousin_female'),
  paternalCousinUnspecified('paternal_cousin_unspecified'),
  maternalCousinMale('maternal_cousin_male'),
  maternalCousinFemale('maternal_cousin_female'),
  maternalCousinUnspecified('maternal_cousin_unspecified'),
  paternalDistantCousinMale('paternal_distant_cousin_male'),
  paternalDistantCousinFemale('paternal_distant_cousin_female'),
  paternalDistantCousinUnspecified('paternal_distant_cousin_unspecified'),
  maternalDistantCousinMale('maternal_distant_cousin_male'),
  maternalDistantCousinFemale('maternal_distant_cousin_female'),
  maternalDistantCousinUnspecified('maternal_distant_cousin_unspecified'),

  // Affinity: explicit spouses and in-laws derived from union records.
  wife('wife'),
  husband('husband'),
  spouseUnspecified('spouse_unspecified'),
  brothersWife('brothers_wife'),
  sistersHusband('sisters_husband'),
  sonsWife('sons_wife'),
  daughtersHusband('daughters_husband'),
  wifesSistersHusband('wifes_sisters_husband'),
  husbandsBrothersWife('husbands_brothers_wife'),
  coWife('co_wife'),

  // General symmetric affinity (R07).
  wifesFather('wifes_father'),
  wifesMother('wifes_mother'),
  husbandsFather('husbands_father'),
  husbandsMother('husbands_mother'),
  wifesBrother('wifes_brother'),
  wifesSister('wifes_sister'),
  husbandsBrother('husbands_brother'),
  husbandsSister('husbands_sister'),
  fathersWife('fathers_wife'),
  mothersHusband('mothers_husband'),
  stepson('stepson'),
  stepdaughter('stepdaughter'),
  paternalUncleWife('paternal_uncle_wife'),
  maternalUncleWife('maternal_uncle_wife'),
  paternalAuntHusband('paternal_aunt_husband'),
  maternalAuntHusband('maternal_aunt_husband'),
  husbandsSistersHusband('husbands_sisters_husband'),
  wifesBrothersWife('wifes_brothers_wife'),
  grandsonsWife('grandsons_wife'),

  // T04 shared-children, symmetric in-law, and foster relations.
  motherOfMyChildren('mother_of_my_children'),
  fatherOfMyChildren('father_of_my_children'),
  granddaughtersHusband('granddaughters_husband'),
  husbandsGrandfather('husbands_grandfather'),
  husbandsGrandmother('husbands_grandmother'),
  wifesGrandfather('wifes_grandfather'),
  wifesGrandmother('wifes_grandmother'),
  fosterFather('foster_father'),
  fosterMother('foster_mother'),
  fosterChildMale('foster_child_male'),
  fosterChildFemale('foster_child_female'),
  fosterChildUnspecified('foster_child_unspecified'),

  // Confirmed fallback path when no named relation is available (F7).
  composedPath('composed_path'),

  // Bounded search did not finish, so no conclusion about absence is valid.
  searchIncomplete('search_incomplete'),

  // Explicit absence of a derivable relation.
  undetermined('undetermined');

  const RelationCode(this.code);

  /// Stable wire identifier, for example `full_brother`.
  final String code;
}
