# 0023 • بحث النسب (Lineage Search) — R06

- التاريخ: 2026-12-29 (ضمن R06)
- الحالة: مكتمل (بحث + اختبارات قبول وخصائص)

## ١. الغرض والنطاق

يُوثّق هذا المستند **بحث النسب** (Lineage Search) الذي يُستنتج relations blood (direct lineage, siblings, ancestors, descendants, collateral/cousins) across generations, conforme to model R03 (0020). هو **بحث** (search), not labeling (R08) nor affinity (R07). روابط الكفالة (foster) excluded explicitly; breastfeeding (R01) not lineage. حدود البحث (maxGenerations=32, maxVisitedNodes=20000, maxCandidatePaths=2048) per R03 §7.

## ٢. التغييرات والقرارات

- بحث النسب موجود في `lib/domain/kinship/rules/lineage_path_rules.dart` (`LineagePathRules.evaluateWithLimits`) مع فهارس `LineagePathIndex` (Expando) و`_strictAncestors`/`_canonicalPaths`.
- `KinshipEngine.resolve` يجمع نتائج `LineageRules` + `SiblingRules` + `LineagePathRules` + `AffinityRules` + claims.
- حدود البحث تُبلّغ عبر `searchIncomplete` (never `undetermined` on incomplete search).
- Counting by meaning (code), not by path: double cousin yields two distinct meanings.
- Performance optimized in N33: fixed indexes, lazy perspective, virtualized rendering.

## ٣. قبول (Acceptance)

1. والد الزوجة «جد لأم» عند تمركز الابن دون ربط يدوي: child -> mother -> maternal grandfather resolved as `maternalGrandfather`.
2. ابن العم المزدوج صلتان: paternal + maternal branch codes, provenRelationCount=2.
3. حالات عيوب المحرك (E1–E12) covered by existing + new tests.
4. أداء ضمن أرقام R03 (1ms for 32-generation chain; N33 profile on device).
5. اختبارات خصائص على 40 رسمًا عشوائيًا (6–12 أشخاص، 2–3 أجيال) with cousin-marriage-shaped links: no crash, unique codes, incomplete ⇒ null count.

## ٤. الحدود (Out of Scope)

- R07: affinity search.
- R08: labeling from golden table.
- R09/R10: duplicate detection/merge.
- Foster/breastfeeding not lineage.

## ٥. التراجع

حذف `test/domain/kinship/r06_lineage_search_test.dart` و `docs/decisions/0023-lineage-search-r06.md`, and revert R06 row in Plan.md to «لم يبدأ». No changes to `lib/` or `pubspec`.