/// Kind of family link recorded between people.
///
/// Links are distinct from derived kinship: a link is an asserted fact, while
/// kinship is computed from links. [parental], [union], [breastfeeding],
/// [foster] and [claim] are the five link kinds recognised by the domain.
enum FamilyLinkKind {
  parental,
  union,
  breastfeeding,
  foster,
  claim,
}