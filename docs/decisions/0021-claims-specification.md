# 0021 • مواصفة الإفادات (Claims Specification)

- التاريخ: 2026-12-29 (ضمن R04)
- الحالة: معتمد (مواصفة)

## ١. الغرض والنطاق

يُعرّف هذا المستند **مواصفة الإفادات** (Claims) التي تُسجَّل قبل وجود
الروابط المؤكدة. هو **مواصفة** مع تغيير طفيف في محرك الدمج (engine) لضمان
عدم تضاعف الصلة. المصادر: `docs/Nasab.md` §٣.٤، `docs/Nasab-Audit.md` §٣،
`docs/decisions/0020-relation-model.md` (R03)، `lib/domain/family/claim.dart`
و`lib/domain/kinship/rules/claim_rules.dart`.

## ٢. الأنواع المسموحة (`ClaimRelation`)

18 نوعًا، كلها أنواع أخوّة (full/paternal/maternal × brother/sister/unspecified)
وعمومة/خؤولة (paternal/maternal uncle/aunt + unspecified). لا إفادة لأب/أم/زوج
(هذه روابط مؤكدة، لا إفادات). كل نوع يُقابل رمز معنى ثابت (`ClaimRules.codeFor`).

## ٣. الاتجاه والتناظر

- إفادة = (subject, relative, relation): صاحب المنظور → القريب.
- اتجاهية: `claimsBetween(s, r)` ≠ `claimsBetween(r, s)`. الاتجاه العكسي
  (symmetry) يُسجَّل بادعاء منفصل من الطرف الآخر.
- عزل: معرّفات متطابقة في شجرة أخرى لا تتسرب.

## ٤. الاشتقاق (Derivation)

- **دعم (support):** إفادة متسقة مع وقائع مؤكدة → `verified` ودمجها في
  المعنى المثبت (retaining source).
- **اشتقاق عكسي (reverse):** إفادة محددة (full brother) تُدعم بمشتق عام
  (sibling unspecified) من same target sex → معنى واحد، لا صلتان. (R04 criterion ٣.)
- **اشتقاق متعدي (transitive):** إفادة أخوّة لا تخلق والدين وهميين ولا
  فروعًا (K05, K06).
- **تعارض:** إفادة تناقض وقائع مؤكدة → `underReview`، لا معنى، listed in
  `pendingClaims`.

## ٥. معيار الاكتمال والاندماج في الوقائع

- إفادة معلنة (declared) تبقى إفادة (`ClaimEvidence`) حتى تُدعم.
- عند دعمها تُدمج في المعنى المثبت (`withClaim`)، لا تكرار.
- при سحب الدليل: `needsConfirmation`، إبقاء الإفادة.
- при تأكيد: `declared`.

## ٦. منع تعايش إفادتين مستحيلتين أو إفادة تنفيها الوقائع

- تكرار معرّف إفادة أو إفادة متطابقة → rejected (`duplicateClaimId`/`duplicateClaim`).
- إفادة تنفيها الوقائع → `underReview`.
- إفادة للشخص نفسه → rejected (`claimSelfReference`).
- إفادة لمجهول → rejected (`unknownPerson`).

## ٧. واجهة المراجعة

- إفادات `underReview` تُعرض في `pendingClaims` بواجهة مراجعة (R09/R10).
- تعارض إفادة يُعرض بواجهته (R09).

## ٨. الحدود (Out of Scope)

- R06/R07: search implementation.
- R09/R10: duplicate detection/merge UI.
- R04 يحدد المواصفة + contract tests. التغيير في engine (dynamic supporting
  codes) minimal.
