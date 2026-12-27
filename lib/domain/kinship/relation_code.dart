/// Stable machine meaning of a kinship relation from the center to a target.
///
/// The [code] value is the stable contract identifier used by tests and
/// formatters. It is independent from the Arabic or English wording and from
/// the center's display settings. Codes that are part of the synthetic fixture
/// contract are kept even before their inference rules land in later plan
/// items, so the vocabulary never shifts between layers.
enum RelationCode {
  father('father'),
  mother('mother'),
  son('son'),
  daughter('daughter'),
  childUnspecified('child_unspecified'),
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
  paternalGrandfather('paternal_grandfather'),
  paternalUncle('paternal_uncle'),
  paternalAunt('paternal_aunt'),
  wife('wife'),
  brothersWife('brothers_wife'),
  brothersSon('brothers_son'),
  sistersHusband('sisters_husband'),
  wifesSistersHusband('wifes_sisters_husband'),
  coWife('co_wife'),
  undetermined('undetermined');

  const RelationCode(this.code);

  /// Stable wire identifier, for example `full_brother`.
  final String code;
}
