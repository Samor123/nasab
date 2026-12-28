# 0020 • نموذج العلاقة (Relation Model)

- التاريخ: 2026-12-29 (ضمن R03)
- الحالة: معتمد (وثيقة نموذج)

## ١. الغرض والنطاق

يُعرّف هذا المستند **نموذج العلاقة** (Relation Model) الذي ستُبنى عليه محركات
البحث R06/R07 والتسمية R08. هو **مواصفة**، لا تغييرًا في كود. العيوب
الموجودة في المحرك القائم (`KinshipEngine` (N07–N12)) تُعدّ **حالات قبول**
للمحرك الجديد، لا إصلاحات في كود سيُستبدل. لا تُمسّ `lib/domain/` في هذا
البند.

المصادر: `docs/Nasab.md` §٣ (عقد محرك القرابة)، `docs/Nasab-Review.md`
§٢ (منطق الاختيار)، `docs/Nasab-Audit.md` §٣ (عقد محرك القرابة)،
`lib/domain/kinship/*` (الواقع المنفّذ).

## ٢. دلالات النتائج الثلاث

لكل زوج (مركز، هدف) داخل شجرة واحدة، تُنتج `KinshipResolution` **إحدى**
الحالات التالية، وهي **متنافية** (لا تتعايش):

| الحالة | الرمز | المعنى | الدليل |
|---|---|---|---|
| **مثبتة** (proven) | أي `RelationCode` ما عدا `undetermined`/`searchIncomplete` | صلة مثبتة بدليل (نسب بيولوجي مؤكّد، أو زواج، أو إفادة متسقة) | `RelationMeaning.evidences` غير فارغة |
| **غير محدّدة** (undetermined) | `RelationCode.undetermined` | **غياب مثبت**: لا صلة قابلة للاشتقاق من البيانات المتاحة، والبحث **اكتمل** | لا دليل |
| **بحث غير مكتمل** (searchIncomplete) | `RelationCode.searchIncomplete` | **غياب غير مثبت**: البحث توقّف قبل الاكتمال، فلا حكم بالنفي | لا دليل |

**الفرق الحاسم:** `undetermined` = "لا توجد صلة (أثبتنا ذلك)"؛
`searchIncomplete` = "لا نعلم (لم ننتهِ)". محرك غير مكتمل **لا يُصدر**
`undetermined` أبدًا (Audit §٣.٧). `isComplete=false` ⇒ `additionalRelationCount=null`
(لا عدد غير متحقق). `isUndetermined` requires `isComplete && single undetermined`.

**الصلات المعلنة (claims):** إفادة متسقة مع الوقائع تندمج في المعنى المثبت
( retaining source). إفادة متناقضة تبقى `pendingClaims` (قيد المراجعة) **دون**
Meaning — R04 يفصّلها.

## ٣. رموز العلاقات (`RelationCode`)

- **ثابتة (wire-stable):** كل رمز له `code` سلسلة لاتينية (e.g. `full_brother`).
  لا يُغيّر after release; new codes appended.
- **مستقلة عن العرض:** Wording lives in `l10n`/formatters (N13, decision 0008).
- **97 رمزًا:** 95 meaning + `search_incomplete` + `undetermined`.
- **تجميع (declaration order):** blood (direct lineage → siblings → ancestors →
  descendants → sibling descendants → uncles/aunts → cousins → distant), then
  affinity, then `searchIncomplete`, then `undetermined` (always last).
- **ترتيب كسر التعادل:** declaration order inside one ranking tier of
  `RelationRanker` (N12).
- **لا تخمين جنس:** `brother_unspecified`, `sibling_unspecified`,
  `child_unspecified`, `spouse_unspecified` exist for unknown sex.

## ٤. تكافؤ مسارين (Path Equivalence) وعدّ الصلات (Counting)

**قاعدة ١ — صلة واحدة لكل رمز معنى (one meaning per code):**
`EvidenceMerger` collapses all proofs of the same `RelationCode` into one
`RelationMeaning`, keeping every distinct proof in `evidences`. Two paths
yielding the same code → one meaning, not two.

**قاعدة ٢ — صلة واحدة لكل "صلة متميزة" (distinct connection):**
اشتراك الشقيقين في الأب والأم = **صلة واحدة** (`full_brother`), not two
(father-path + mother-path). ابن العم who is also ابن خالة = **صلتان**
(`paternal_cousin_*` + `maternal_cousin_*`). Counting is by **meaning**, not
by path. (Nasab-Review §٢ "منطق الاختيار".)

**قاعدة ٣ — لا تُعد كل سلسلة من الروابط قرابة جديدة:** المحرك لا يعتمد على
أقصر مسار وحده ولا على استعراض جميع المسارات (Audit §٣.٧).

**قاعدة ٤ — Equivalence check:** Two paths are equivalent iff they produce the
same `RelationCode` (after role/sex resolution). Equivalence is tested by
`provenRelationCount`, not by path length or evidence count.

## ٥. تفريق صلات الأبناء عن ألقاب المصاهرة

**مبدأ:** صلات الأبناء (blood children: `son`/`daughter`/`child_unspecified`)
**منفصلة** عن ألقاب المصاهرة (`sons_wife`, `daughters_husband`, `wife`,
`husband`, …). لا يُدمج `son` مع `sons_wife` despite shared person; they are
different `RelationCode`s → different meanings → "+1" indicator.

- `son` (blood) ≠ `sons_wife` (affinity) — distinct codes, distinct meanings.
- A wife who is also a cousin yields **two** meanings (`wife` + `paternal_cousin_*`),
  shown as primary + "+1" (Nasab.md acceptance: "إذا كانت مريم زوجة أحمد وابنة
  عمه تظهر الصلتان").
- Affinity codes never create blood lineage; `establishesBiologicalLineage` is
  the only gate for lineage (N07).

## ٦. نموذج الزمن (Time Model)

**حالات الاتحاد (UnionState) — ست حالات دورة حياة + مجهول:**
`contracted`, `current`, `revocablyDivorced`, `irrevocablyDivorced`,
`waitingPeriod`, `widowed`, `unknown`.

**قاعدة:** union is a separate record per period; same two people may marry
again via a distinct `UnionId`. Parenthood is independent of union (no
implicit marriage from shared children).

**التواريخ الجزئية (PartialDate):**
- دقة: `year` / `month` / `day`.
- تقويم: `gregorian` / `hijri`; **لا تحويل صامت** بين التقويمين؛ تواريخ
  مختلفي التقويم **غير قابلة للمقارنة** (return false).
- `rawValue`: إلزامي غير فارغ للتقريب، يُحفظ حرفيًا.
- `isApproximate`: flag.

**المجهول:** حدود مجهولة = `null` (لا تخمين). حالة اتحاد مجهولة = `unknown`.

**تزامن المصاهرة (affinity over time):** عديل/سلفة/ضرة تتطلب تقاطعًا مؤكدًا
للفترات: `latestPossibleStart ≤ earliestPossibleEnd` في الاتجاهين. الحاليان
يتقاطعان دائمًا. تطابق سنة النهاية مع سنة البداية أو الشهر وحده أو اختلاف
التقويم أو النهاية المجهولة **لا** يثبت تزامنًا (N10).

## ٧. حدود البحث والأداء (Measurable Numbers)

`KinshipSearchLimits` (defaults, documented & tested in
`test/domain/kinship/search_limits_test.dart` and
`test/domain/kinship/relation_model_contract_test.dart`):

| Parameter | Default | Meaning |
|---|---|---|
| `maxGenerations` | 32 | max parent/child steps in one canonical path |
| `maxVisitedNodes` | 20000 | max node expansions per search |
| `maxCandidatePaths` | 2048 | max candidate lineage paths kept |

**Direct lineage, sibling checks, explicit unions:** local & complete (no bound).
**Cross-generation path search:** bounded; on hit → `searchIncomplete`, never
absence.

**Performance evidence (R03 benchmark, `flutter test`
`relation_model_contract_test.dart`):**
- 32-generation chain resolution: **1 ms** (complete, `isComplete=true`).
- Bound: resolution of a 32-deep ancestor must complete in < 1000 ms (soft).

Direct lineage/siblings/affinity are O(links) and unaffected by depth bounds.

## ٨. عيوب المحرك القائم — حالات قبول للم handicap الجديد

هذه ليست إصلاحات (R03 doesn't touch code). هي **حالات قبول** (acceptance
cases) للم handicap R06/R07. المراجع: K01–K09 في `qa/checks.md`.

| # | العيب/الحالة | الاختبار |
|---|---|---|
| E1 | لا يستنتج زواج محمد–فاطمة لمجرد الأبناء | K01 |
| E2 | إلغاء زواج واحد يُلغي العديل (search over union periods) | K02, K04 |
| E3 | لا تخمين جنس نور أو نوع الأخوّة | K03 |
| E4 | تداخل غير محسوم ≠ تزامن (سنوات/أشهر/تقويمان) | K04 |
| E5 | أخ لأب وأخ لأم بلا والد مشترك ≠ أخوان | B01 |
| E6 | زواج الأقارب يخلق صلتين، لا تضاعف | B03, K08 |
| E7 | دمج جد بحفيده → cycle rejected | K07 |
| E8 | إفادة «خالي» قبل تسجيل الأم → لا أم وهمية | K05 |
| E9 | اشتباه تكرار أم → مراجعة، ثم شقيق после دمج | K06 |
| E10 | كفالة ≠ نسب | K09 |
| E11 | 3 صلات متميزة → "+2" | Nasab.md acceptance |
| E12 | عدم اكتمال البحث → "صلات أخرى", not count | N12 |

## ٩. الحدود (Out of Scope for R03)

- R06: search implementation (lineage).
- R07: affinity search implementation.
- R08: labeling from golden table (R05).
- R09/R10: duplicate detection/merge.
- R03 defines the **model** only; code changes happen in those rows.

## ١٠. التراجع

حذف `docs/decisions/0020-relation-model.md` و
`test/domain/kinship/relation_model_contract_test.dart`، وتحديث صف R03 في
`Plan.md` إلى «لم يبدأ». لا تغييرات في `lib/` أو `pubspec` أو `qa/`.
