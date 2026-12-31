# 0040 • T03: بوابة المحرمات الكاملة وإدخال الرضاعة المحرّمة والدخول بالزوجة

- التاريخ: 2026-12-31.
- الحالة: **معتمد للتنفيذ** بعد بوابة المراجعة العدائية الثلاثية المستقلة قبل أي كود، بعد تسجيل نتائج المراجعات وإغلاق كل الموانع في هذا المستند وتحديث `docs/FileMap.md` (سجل المحاولة في `Plan.md`).
- يستند إلى: `Plan.md` (صف T03، §٣ قرارات المالك، §٤ جدول المحارم المغلق المأخوذ من آية النساء ٢٣، صف R02، سجل T01/T02)، و`C:\Users\ahmad\Downloads\fix-plan-final.md` البند T03، و`docs/Nasab-Audit.md`، و`docs/Architecture.md`. أولوية المالك المباشرة ثم `Plan.md` ثم `AGENTS.md` ثم `docs/Nasab-Audit.md`.
- لا تُعدَّل الوثائق المحمية `docs/Nasab*.md` ولا `qa/*` ولا `assets/*` ولا `pubspec.yaml`/`pubspec.lock` ولا `android/*` ولا القرارات `0001..0039`.
- **حدود F11/F12/F16:** T03 يملك الحد الأدنى من النموذج والتخزين والنسخ والواجهة اللازم لبوابة المحرمات وإدخال الرضاعة المحرّمة والدخول بالزوجة: حقل حال الدخول على `UnionPeriod`، `BreastfeedingLink` مع أبي الرضاعة، تعديل حالة الدخول لاتحاد قائم، وحفظ/نسخ/ترحيل ذلك. لا يفتح T03 إدارة حالات الاتحاد الكاملة ولا محرر تواريخ الاتحاد ولا واجهة الإفادات (F11/F12)، ولا يفتح قاموس ألقاب الرضاعة ورموز `RelationCode` و`BreastfeedingEvidence` ولفّ الإفادات الرضاعية (F16)؛ تلك تبقى مؤجلة. لا يُخفي T03 أن الرضاعة المحرّمة تدخل بوابة المحرمات وتحفظ وتُدخل من الواجهة فقط.

## 0. نتيجة بوابة المراجعة العدائية قبل التنفيذ (2026-12-31)

ثلاث مراجعات مستقلة قراءة فقط عند `2d087bf696fad29ab94978b9d081f9ab80cd0636` أعادت جميعها **BLOCKED**:

- **(أ) المجال/الفقه/نموذج العلاقات/الدلالات** (`ses_d3236d89dffergUML7AalicwPv`): البوابة الحالية لا تغطي إلا 3 قواعد تقريبية من 23؛ تجاوز `>100` والمتوفى مقصود؛ لا تمثيل للدخول ولا الرضاعة (بلا فحل/أب رضاعة) ولا تحذير إفادة/تجاوز؛ `parentSexMismatch` معلن بلا إصدار؛ مسارات الإضافة والدمج والاستعادة لا تمر كلها ببوابة واحدة؛ `fromParts` الصارم يكسر التحميل القديم و`redactTree` والاختبارات؛ لا مصفوفة 23 صفًا ولا دلالات زمنية/عدة/جمع محسومة؛ رموز أسباب منظمة ورسائل عربية لكل سبب غائبة؛ الأداء بلا فهرس على 10 آلاف شخص.
- **(ب) المعمارية/النطاق/التخزين/الأداء/التسليم** (`ses_d3236d891ffeHvk34gZ8arGviW`): تعارض `qa/family.json` المحمي (`affinity`: `p3` و`p4` شقيقتان وكلتاهما زوجة `p5`) مع منع الجمع بين الأختين؛ لا مسار «قديم للتدقيق» منفصل عن الصارم؛ `UnionPeriod` بلا دخول ولا عمود قاعدة ولا نسخ؛ `breastfeeding_links` جدول معزول لا يقرأه المستودع ولا ينسخ ولا يمر بالبوابة؛ مسارات هروب: `_split` يعيد شجرة سابقة بلا تحقق، `mergeRecords.previousTree` في النسخ، تصنيف الاستعادة `structural` بدل `forbiddenUnion` بعد صرامة `fromParts`، غياب بوابة دفاع ثانية في `RestoreBackup`، خريطة استدعاء ناقصة؛ لا رسائل أسباب منظمة في كل الأسطح؛ اختبارات أداء قائمة ضيقة؛ تعديلات اختبارات مقصودة غير محصورة؛ قائمة الملفات المسموح والمسار الزمني للتسليم.
- **(ج) المنتج/الواجهة العربية/الاختبارات/العملية** (`ses_d3236d891ffdjlTSOORLXfOu4M`): لا حقول ومدخلات للدخول والرضاعة في الواجهة ولا حالة اتحاد/تعديل لاحق للدخول؛ تجاوزات البوابة نفسها؛ لا مسار رسالة عربية تسمّي سبب كل محرّم؛ خطة اختبار 23 × جنسين × عمق كامل ناقصة؛ جرد fixtures غير صالحة تحت البوابة الجديدة (`layout`, `relationship_explanation_panel`, `add_person_other_parent`, `other_parent_sheet`, `affinity_rules`, backup, migration)؛ الأداء/الحدود؛ تناقض نطاق T03 مع F11/F12/F16؛ خطوات التسليم والتحقق والنسخة النظيفة.

**الإغلاق المنفَّذ في هذا القرار قبل الكود:** المصفوفة الـ23 الملزمة والأسباب المستقلة ورسائلها العربية/الإنجليزية (§1–§2)، نموذج الدخول والرضاعة وتعديل الاتحاد (§3)، دلالات الحالات والزمن والمجهول والتعارض والعدة والجمع (§4)، مسار صارم ومسار قديم/تدقيقي ومسار توضيحي دون تعديل `qa/family.json` (§5)، بوابة واحدة وفهرس أداء ومسار استعادة/دمج (§6)، الترحيل v2→v3 وصيغة النسخ v3 وتوافق v1/v2 (§7)، مدخلات الواجهة ومفاتيحها ونصوصها (§8)، قائمة تعديلات الاختبارات المقصودة (§9)، الملفات المسموح/المحمية (§10)، وخطة الاختبار الأحمر ثم الأخضر والتحقق (§11–§12).

## 1. مصفوفة المحارم الـ23 الملزمة (للجنسين وبالعمق الكامل)

لكل صف سبب مستقل (`UnionForbiddenReason`) ورسالة عربية/إنجليزية تسمّي السبب. تُبنى العلاقات على رسمين:

- **B** = روابط الوالدية البيولوجية المؤكدة فقط (`type == biological && status == confirmed`). لا تدخل الكفالة ولا التبني ولا المؤقت ولا `underReview`.
- **L** = B مضافًا إليه لكل `BreastfeedingLink(child, wetNurse, wetNurseHusband?)` حافتا أبوة-رضاعة اصطناعيتان `wetNurse→child` و`milkFather→child` (إن عُرف أبو الرضاعة: صراحةً أو مشتقًا من زوج وحيد مسجّل للمرضعة). هاتان الحافتان لا تُنشئان `ParentLink` ولا نسبًا بيولوجيًا ولا لقبًا؛ تُستعملان في البوابة فقط. إذا كانت العلاقة موجودة في B فسببها نسب، وإلا في L فسببها رضاعة.

اصطلاحات: «أصل» = سلف بعلاقة B/L؛ «فرع» = نسل؛ «شقيق/أخت» = اشتراك والد واحد على الأقل في B/L (شقيق/لأب/لأم/رضاعة)؛ «عم/عمة/خال/خالة» = شقيق أحد أصول الطرف الآخر؛ «ابن/بنت أخ أو أخت» = نسل شقيق/أخت (ويُغطى تلقائيًا بكون أحد الطرفين شقيقًا لأصل الآخر مع عكس الاتجاه)؛ «عقد» = سجل اتحاد بأي حالة (`contracted`/`current`/`revocablyDivorced`/`irrevocablyDivorced`/`waitingPeriod`/`widowed`/`unknown`)؛ «دخل بها» = `UnionPeriod.isConsummatedForMahram` (§3)؛ «نشط» = حالات `contracted`, `current`, `revocablyDivorced`.

| # | الفئة من §٤ | المنظور/الممنوع (للذكر والأنثى بالتناظر) | الشرط والاستثناء | السبب المستقل |
|---|---|---|---|---|
| 1 | الأصول نسبًا | الذكر: الأمهات والجدات وإن علون؛ الأنثى: الآباء والأجداد وإن علوا | أي أصل في B | `lineageAscendant` |
| 2 | الفروع نسبًا | الذكر: البنات وبنات الأولاد وإن نزلن؛ الأنثى: الأبناء وأبناء الأولاد وإن نزلوا | أي فرع في B | `lineageAscendant` (والنص يذكر «أحدهما من أصول الآخر أو فروعه») |
| 3 | الأخوات/الإخوة نسبًا | كل أنواع الأخوة (شقيق/لأب/لأم/غير محدد النوع) | اشتراك والد في B | `lineageSiblings` |
| 4 | العمات والخالات نسبًا | عمات/خالات الطرف وإن علون (شقيقات أي أصل في B) | كذلك كل عم/خال (للأنثى) | `lineageUncleAunt` |
| 5 | بنات وبنو الأخ والأخت نسبًا | بنات الأخ/الأخت وإن نزلن (للذكر) وبنو الأخ/الأخت وإن نزلوا (للأنثى) | يغطيها كون أحد الطرفين شقيقًا لأصل الآخر (الاتجاه المعاكس) | `lineageNephewNiece` |
| 6 | الرضاعة: الأصول | المرضعة وأصولها وأبو الرضاعة وأصوله (للرضيع) | حافتا B/L؛ كل ما حرم بالنسب يحرم بالرضاع | `breastfeedingKinship` إن لم تكن العلاقة نسبًا أيضًا |
| 7 | الرضاعة: الفروع | أولاد المرضعة وأولاد أبي الرضاعة والرضعاء الآخرون وأبناؤهم | علاقة B/L فقط | `breastfeedingKinship` |
| 8 | الرضاعة: الأخوة | أخوة الرضاعة من المرضعة أو الفحل أو الرضاعة المشتركة | اشتراك والد في L | `breastfeedingKinship` |
| 9 | الرضاعة: العمومة والخؤولة وبنات الأخ/الأخت | كل عم/خالة/ابن أخ/بنت أخت بالرضاعة وإن علوا/نزلوا | B/L بالاتجاهين | `breastfeedingKinship` |
| 10 | أم الزوجة وأصولها / أبو الزوج وأصوله | الطرف الأصغر يتزوج أصلًا لزوج الآخر | أي عقد بين أحدهما وفرع الآخر في L (قبل الدخول)؛ يبقى بعد الطلاق/الوفاة | `spouseAscendant` |
| 11 | الربيبة وإن نزلت | الذكر يتزوج فرعًا أنثويًا لزوجته (من غيره) | عقد مع أصلها **وقد دخل بها**؛ بلا دخول جائز إلا مانع آخر | `stepdaughter` |
| 12 | زوج الأم وإن علا | الأنثى تتزوج زوجًا لأمها أو أصلها الأنثوي | **بالدخول بالأم** فقط؛ بلا دخول جائز إلا مانع آخر | `mothersHusband` |
| 13 | حلائل الأبناء وإن نزلوا | الذكر يتزوج زوجة ابنه أو أي فرع ذكر له | عقد الفرع بأي حالة ولو انتهى؛ لا يشترط دخول ولا استمرار | `sonsWife` |
| 14 | زوجة الأب وإن علا | الذكر يتزوج زوجة أبيه أو أي أصل ذكر له | عقد الأصل بأي حالة ولو انتهى؛ لا يشترط دخول | `fathersWife` |
| 15 | ابن الزوج وإن نزل / أزواج البنات وإن نزلن | الأنثى تتزوج ابن زوجها وفرعه الذكر؛ والأنثى/الذكر يتزوج زوج فرعه الأنثوي | عقد الزوج/الفرع بأي حالة؛ يبقى بعد الطلاق/الوفاة | `stepson` / `daughtersHusband` |
| 16 | الجمع بين الأختين | أي رجل مع أختين (نسبًا أو رضاعة) | اتحادان نشطان متزامنان، أو إحداهما في عدة (`revocablyDivorced`/`waitingPeriod`)؛ اخوة الرضاع في L؛ الانفصال التاريخي يُقبل فقط إذا أثبتت التواريخ انفصال الفترة المنتهية قبل بدء الأخرى؛ وإلا `temporalUnknown` | `twoSisters` |
| 17 | المرأة وعمتها أو خالتها | أي رجل مع امرأة وعمتها/خالتها أو ابنة أخيها/أختها وإن علت/نزلت | كما الصف 16 في L | `womanAndAunt` |
| 18 | الخامسة / تعدد الزوجات | الرجل لا يجمع أكثر من 4 زوجات نشطات (contracted/current/revocablyDivorced)؛ والمرأة لا يكون لها اتحادان نشطان | `waitingPeriod` لا تُعد زوجة للرجل لكنها تمنع عقدها؛ `unknown` قد تكون نشطة فتُمنع الزيادة عند بلوغ الحد أو تنتج `temporalUnknown`؛ المنتهية لا تُعد | `fifthWife` / `womanSecondUnion` |
| 19 | العدة | لا عقد على امرأة في عدة (`waitingPeriod` أو `revocablyDivorced`)؛ ولا على من لها اتحاد `unknown` ممكن العدة | يُمنع عقدها حتى تنقضي العدة؛ ولا تُجمع أختها/عمتها في العدة (الصفان 16–17)؛ زوجة الأخ في عدته داخلة في اتحاد نشط/عدة فيمنع عقدها | `iddah` |
| 20 | زوجة الأخ / ذات الزوج | لا عقد على ذات زوج أو في عدة | اتحاد نشط/عدة قائم يمنع تعدد الأزواج (`womanSecondUnion`/`iddah`) | `womanSecondUnion` / `iddah` |
| 21 | المستحيل البنيوي | الاتحاد بالنفس، والد هو ابنه، دورة والدية، الأب والأم لنفس الشخص، والدان بيولوجيان مؤكدان لنفس الدور، تكرار معرّفات/روابط | الرموز البنيوية القائمة (`selfUnion`, `ancestryCycle`, `parentRoleAmbiguous`, `conflictingBiologicalParent`, ...) | رموز `GraphIssueCode` القائمة |
| 22 | الجنس والدور | الأب ذكر والأم أنثى؛ مجهول الجنس لا يُربط والدًا في مسارات الإنشاء؛ المرضعة أنثى وأبو الرضاعة ذكر إن حُددا | `parentSexMismatch` عند التعارض الصريح (ذكر في دور أم/أنثى في دور أب)؛ لا يُستنتج جنس؛ لا يُفرض جنس معروف على الاتحاد نفسه حفاظًا على بيانات مجهولي الجنس القائمة؛ الأمثلة الاصطناعية التوضيحية تعفى من فحص جنس الدور فقط | `parentSexMismatch`/أخطاء البوابة |
| 23 | المستحيل الزمني وعدم تخطي المتوفى | لا اتحاد يبدأ قبل ميلاد طرف أو بعد وفاته؛ ولا ينتهي قبل الميلاد أو بعد الوفاة قطعًا | مقارنة قطعية فقط عبر `PartialDate` (الدقة والتقويم مختلفان ⇒ غير قطعي)؛ `contracted` + `consummated` مرفوض؛ التاريخي لطرف متوفى (`widowed`/`irrevocablyDivorced`) مقبول؛ **لا يُتخطى المتوفى ولا شجرة >100 في أي فحص**؛ لا يُرفض اتحاد قائم/معقود مع متوفى تلقائيًا بلا تاريخ مخالف (تحفظ أمثلة التاريخ) | `unionBeforeBirth` / `unionAfterDeath` / `unionEndBeforeBirth` / `unionEndAfterDeath` / `consummationStateConflict` |

**قاعدة المجهول زمنيًا (حسم T03):** في التسمية يبقى المجهول غير متزامن؛ وفي البوابة **يُمنع** ما لا يُثبت انفصاله: جمع أختين/عمة/خالة في اتحاد منتهٍ بلا تاريخ يفصل (`temporalUnknown`)، واتحاد جديد نشط لامرأة لها اتحاد `unknown` (`temporalUnknown`)، وعقد على طرف له اتحاد `unknown`/عدة في السياقات المانعة. لا يُبطل الاتحاد `unknown` وحده شجرة قائمة إذا لم يقع في أحد هذه التعارضات. يُقبل الاتحاد التاريخي المنفرد (`widowed`/`irrevocablyDivorced`) بلا تواريخ إذا لم يخالف قاعدة أخرى.

**قاعدة المتوفى:** تُفحص كل قواعد المحارم والجمع والحدود والزمن على المتوفين كما الأحياء (بلا استثناء). الحالة النشطة مع متوفى لا تُرفض تلقائيًا بلا تاريخ متناقض (تحفظ أمثلة التاريخ)؛ وتُرفض إذا ثبت بدء الاتحاد أو انتهاؤه بعد الوفاة قطعًا (`unionAfterDeath`/`unionEndAfterDeath`)؛ الحالة المنتهية مع متوفى مقبولة إن صحت بقية القواعد.

## 2. الأسباب المنظمة والرسائل

`lib/domain/validation/mahram_gate.dart` يعرّف `enum UnionForbiddenReason` (بالقيم أعلاه) و`GraphIssue.reason` و`MahramCheckResult(violations, claimWarnings)`. لا تعتمد الواجهة على `GraphIssue.message` الإنجليزي إطلاقًا. يربط `RelationshipsScreen` و`PersonProfileScreen` و`AddRelative` الأسباب بمفاتيح ARB التالية (عربي/إنجليزي في `app_ar.arb`/`app_en.arb` ثم `flutter gen-l10n --format` فقط):

| السبب/الرمز | المفتاح | عربي | English |
|---|---|---|---|
| `lineageAscendant` | `addErrorForbiddenNasabAncestry` | هذه الزيجة محرمة بالنسب: أحدهما من أصول الآخر أو فروعه. | Forbidden by lineage: one party is an ancestor or descendant of the other. |
| `lineageSiblings` | `addErrorForbiddenNasabSiblings` | هذه الزيجة محرمة بالنسب: بين الطرفين أخوّة شقيقة أو لأب أو لأم. | Forbidden by lineage: the parties are siblings (full, paternal, or maternal). |
| `lineageUncleAunt` | `addErrorForbiddenNasabUnclesAunts` | هذه الزيجة محرمة بالنسب: أحدهما عم أو عمة أو خال أو خالة للآخر. | Forbidden by lineage: one party is an uncle or aunt of the other. |
| `lineageNephewNiece` | `addErrorForbiddenNasabNephewsNieces` | هذه الزيجة محرمة بالنسب: أحدهما ابن أو ابنة أخ أو أخت للآخر. | Forbidden by lineage: one party is a nephew or niece of the other. |
| `breastfeedingKinship` | `addErrorForbiddenBreastfeeding` | هذه الزيجة محرمة بالرضاعة: الرضاع يحرّم ما يحرّمه النسب والمصاهرة. | Forbidden by breastfeeding: milk kinship prohibits what lineage and affinity prohibit. |
| `spouseAscendant` | `addErrorForbiddenAffinitySpouseAscendant` | هذه الزيجة محرمة بالمصاهرة: أحدهما من أصول زوج الآخر. | Forbidden by affinity: one party is an ascendant of the other's spouse. |
| `stepdaughter` | `addErrorForbiddenAffinityStepdaughter` | هذه الزيجة محرمة بالمصاهرة: الربيبة تحرم بالدخول بأمها. | Forbidden by affinity: a stepdaughter is prohibited after consummation with her mother. |
| `mothersHusband` | `addErrorForbiddenAffinityMothersHusband` | هذه الزيجة محرمة بالمصاهرة: زوج الأم يحرم بالدخول بالأم. | Forbidden by affinity: a mother's husband is prohibited after consummation with the mother. |
| `sonsWife` | `addErrorForbiddenAffinitySonsWife` | هذه الزيجة محرمة بالمصاهرة: هي زوجة الابن أو أحد فروعه. | Forbidden by affinity: she is the wife of a son or descendant. |
| `stepson` | `addErrorForbiddenAffinityStepson` | هذه الزيجة محرمة بالمصاهرة: هو ابن الزوج أو أحد فروعه. | Forbidden by affinity: he is the husband's son or descendant. |
| `fathersWife` | `addErrorForbiddenAffinityFathersWife` | هذه الزيجة محرمة بالمصاهرة: هي زوجة الأب أو الجد. | Forbidden by affinity: she is the wife of the father or grandfather. |
| `daughtersHusband` | `addErrorForbiddenAffinityDaughtersHusband` | هذه الزيجة محرمة بالمصاهرة: هو زوج الابنة أو إحدى الحفيدات. | Forbidden by affinity: he is the husband of a daughter or granddaughter. |
| `twoSisters` | `addErrorForbiddenTwoSisters` | لا يجوز الجمع بين أختين في وقت واحد ولا أثناء عدة إحداهما. | Two sisters cannot be combined simultaneously or during either waiting period. |
| `womanAndAunt` | `addErrorForbiddenAuntNiece` | لا يجوز الجمع بين امرأة وعمتها أو خالتها في وقت واحد ولا أثناء عدة إحداهما. | A woman and her aunt cannot be combined simultaneously or during a waiting period. |
| `fifthWife` | `addErrorForbiddenFifthWife` | لا يجوز للرجل أن يجمع أكثر من أربع زوجات في وقت واحد. | A man may not have more than four wives at the same time. |
| `womanSecondUnion` | `addErrorForbiddenWomanSecondUnion` | لا يجوز للمرأة أن يكون لها أكثر من زوج واحد في وقت واحد. | A woman may not have more than one husband at the same time. |
| `iddah` | `addErrorForbiddenIddah` | لا يجوز عقد الزواج على امرأة في عدة حتى تنقضي عدتها. | A marriage contract may not be concluded with a woman in her waiting period. |
| `unionBeforeBirth` | `addErrorForbiddenUnionBeforeBirth` | هذه الزيجة مستحيلة زمنيًا: تاريخ بدئها سابق لميلاد أحد الطرفين. | Temporally impossible: the union starts before one party's birth. |
| `unionAfterDeath` | `addErrorForbiddenUnionAfterDeath` | هذه الزيجة مستحيلة زمنيًا: تاريخها لاحق لوفاة أحد الطرفين. | Temporally impossible: the union is later than one party's death. |
| `unionEndBeforeBirth` | `addErrorForbiddenUnionEndBeforeBirth` | هذه الزيجة مستحيلة زمنيًا: تاريخ انتهائها سابق لميلاد أحد الطرفين. | Temporally impossible: the union ends before one party's birth. |
| `unionEndAfterDeath` | `addErrorForbiddenUnionEndAfterDeath` | هذه الزيجة مستحيلة زمنيًا: تاريخ انتهائها لاحق لوفاة أحد الطرفين. | Temporally impossible: the union ends after one party's death. |
| `consummationStateConflict` | `addErrorForbiddenConsummationState` | حالة الاتحاد غير متسقة: لا يكون العقد قبل الدخول مع دخول. | Inconsistent union state: a pre-consummation contract cannot be marked consummated. |
| `temporalUnknown` | `addErrorForbiddenUnknownTemporal` | تعذر التحقق من جواز هذه الزيجة: تاريخ إحدى الزيجتين مجهول أو غير قابل للمقارنة؛ أكمل التواريخ أو صحح الحالة أولًا. | Cannot verify this marriage: a date is unknown or incomparable; complete dates or correct the state first. |
| `claimContradiction` | `addWarningClaimContradictsUnion` | هذه الزيجة تناقض إفادة مسجلة بين الطرفين، وستبقى الإفادة قيد المراجعة إن أكملت. | This marriage contradicts a recorded declaration; it will remain under review if you proceed. |
| `parentSexMismatch` | `addErrorParentSexMismatch` | تعارض الجنس والدور: لا يكون الأب إلا ذكرًا ولا تكون الأم إلا أنثى. | Sex/role conflict: the father must be male and the mother must be female. |
| الرضاعة الذاتية | `addErrorBreastfeedingSelf` | لا يمكن أن تكون المرضعة هي الرضيع نفسه، ولا أن يكون أبو الرضاعة هو الرضيع أو المرضعة. | The wet nurse, milk father, and child must be distinct people. |
| جنس المرضعة/أبي الرضاعة | `addErrorBreastfeedingSex` | المرضعة يجب أن تكون أنثى وأبو الرضاعة يجب أن يكون ذكرًا. | The wet nurse must be female and the milk father must be male. |
| تكرار رابط الرضاعة | `addErrorBreastfeedingDuplicate` | رابط الرضاعة مسجل مسبقًا. | This breastfeeding link is already recorded. |
| مجهول طرف الرضاعة | `addErrorBreastfeedingUnknown` | أحد طرفي رابط الرضاعة غير موجود في الشجرة. | A breastfeeding link references a missing person. |

يبقى `addErrorForbiddenUnion` و`restoreForbiddenUnion` كبديل عام فقط عند غياب سبب مصنّف؛ لا يُستعمل لأي من الأسباب أعلاه. `AddPersonProblem`/`AddRelativeProblem` يحملان `UnionForbiddenReason? reason`، و`PersonProfileProblem` يحمل السبب كذلك.

## 3. نموذج الدخول والرضاعة

### 3.1 الدخول
- `enum ConsummationStatus { unknown, consummated, notConsummated }` في `union_period.dart`.
- `UnionPeriod.consummation` افتراضيه `unknown` (للتوافق مع البيانات القديمة). `UnionPeriod.isConsummatedForMahram`: `false` إذا الحالة `contracted` أو `consummation == notConsummated`، وإلا `true` (يشمل `consummated` و`unknown` غير `contracted` للتوافق مع السلوك السابق). هذا يعني أن العقد قبل الدخول لا يحرم الربيبة، وأن الاتحاد القائم القديم يُعامل كمستهلك حتى يضبط المستخدم خلاف ذلك.
- يُمنع `contracted` + `consummated` بالمدقق (`consummationStateConflict`).
- `UnionPeriod.acknowledgedClaimIds` قائمة `ClaimId` مرتبة فريدة (تخزن تجاوز تحذير الإفادة) ضمن `==`/`hashCode`/`copyWith`.
- يُضاف `FamilyTree.tryUpdateUnion(UnionPeriod updated)` (يستبدل بالمعرّف ويعيد التحقق الصارم) لتعديل الدخول لاحقًا. `tryAddUnion`/`_apply` تفرض البوابة الكاملة.

### 3.2 الرضاعة
- `BreastfeedingLink({required childId, required wetNurseId, PersonId? wetNurseHusbandId})` مع `copyWith`/`==`/`hashCode`.
- أبو الرضاعة الفعلي: `wetNurseHusbandId` إن وُجد؛ وإلا فإذا كان للمرضعة زوج ذكر وحيد في اتحاداتها المسجلة يُشتق؛ وإلا يبقى غير محدد (لا تخمين) وتُطبق علاقات المرضعة وحدها. لا عتبة عدد رضعات أو مدة أو سن يخترعها المنفذ؛ الرابط إقرار المستخدم برضاعة محرّمة ثابتة عنده وفق §٣.٣.
- التحقق البنيوي: الطرفان موجودان، مختلفان، المرضعة ليست ذكرًا صريحًا، أبو الرضاعة ليس أنثى صريحة، لا تكرار لنفس (الرضيع، المرضعة)، لا تعارض في أب الرضاعة لنفس الزوج.
- `FamilyTree.breastfeedingLinks` قائمة غير قابلة للتعديل ضمن `fromParts`/`_apply`، مع `tryAddBreastfeedingLink` و`tryRemoveBreastfeedingLink`، وتنظيفها عند `tryRemovePerson`، وإعادة كتابتها ودمج المكرر عند `tryMergePeople`، وتضمينها في الترحيل والنسخ.
- `GraphValidator` يرصد: `unknownBreastfeedingPerson`, `selfBreastfeedingLink`, `duplicateBreastfeedingLink`, `breastfeedingWetNurseSexMismatch`, `breastfeedingFatherSexMismatch`.

### 3.3 الإفادة غير المؤكدة
- الإفادة (أي حالة غير `verified`، وأيضًا `underReview`) لا تنشئ حرمة بنفسها. إذا كان بين طرفي اتحاد مرشح إفادة مباشرة في أي اتجاه من أنواع الأخوة الاثنتي عشرة أو العمومة/الخؤولة الستة، تُرجع البوابة `claimWarnings` (معرفات الإفادات مرتبة) دون منع بنيوي.
- `AddPersonPlanner`/`AddRelativePlanner` يعرضان التحذير ويمنعان الحفظ حتى يفعّل المستخدم `acknowledgeClaimWarnings`؛ عندها يخزن الاتحاد الجديد `acknowledgedClaimIds`. لا يمكن تجاوز أسباب البوابة البنيوية/الزمنية/المحرمة بالتحذير.
- إضافة إفادة بعد اتحاد قائم لا تُبطل الشجرة ولا تحذف الاتحاد؛ تبقى الإفادة معلنة/قيد مراجعة (تظهر في مراجعة الإفادات ضمن T04).

## 4. دلالات الحالة والزمن (جدول ملزم)

| الحالة | عقد قائم؟ | نشطة/زوجة للرجل؟ | عدة تمنع عقد المرأة؟ | تمنع جمع أختها/عمتها؟ | ملاحظة |
|---|---|---|---|---|---|
| `contracted` | نعم | نعم | لا (قبل الدخول) | نعم | لا دخول؛ `contracted+consummated` مرفوض |
| `current` | نعم | نعم | لا | نعم | الدخول مستقل (`consummation`)؛ لا تاريخ نهاية |
| `revocablyDivorced` | نعم | نعم (زوجة حكمًا) | نعم | نعم | iddah؛ أختها لا تُعقد حتى الانقضاء |
| `waitingPeriod` | نعم (سابق) | لا | نعم | نعم | عدة بائن/وفاة؛ تمنع عقدها ولا تُعد زوجة رابعة |
| `irrevocablyDivorced` | نعم (سابق) | لا | لا | فقط إذا ثبت الانفصال بتاريخين؛ وإلا `temporalUnknown` | انتهى؛ تاريخي مقبول |
| `widowed` | نعم (سابق) | لا | لا | فقط إذا ثبت الانفصال بتاريخين؛ وإلا `temporalUnknown` | انتهى بوفاة؛ متوفى مقبول تاريخيًا |
| `unknown` | محتمل | محتمل | محتمل | نعم/`temporalUnknown` | يُعامل بحذر: يمنع العقد الجديد للطرف ويُدخل في الحدود كاحتمال |

- **المقارنة الزمنية:** تُستخدم `PartialDate.isDefinitelyBefore/After` فقط (لا مقارنة بين تقويمين، ولا قطع عند دقة سنة/شهر). `start` قبل الميلاد/بعد الوفاة و`end` قبل الميلاد/بعد الوفاة قطعًا ⇒ رفض. `current`/`contracted` مع `lifeStatus == deceased` ⇒ رفض `deceasedActiveUnion`. الحالة المنتهية مع متوفى مقبولة ما لم تخالف زمنًا قطعيًا.
- **التزامن/الانفصال:** الانتهاء المنفرد (`irrevocablyDivorced`/`widowed`) لا يمنع زواجًا جديدًا غير محرم إلا عند قاعدة الجمع بين أختين/عمة أو عند تقاطع تواريخ قطعي. عند وجود تاريخ نهاية وتاريخ بدء: إذا ثبت `end <= start` (أي `start` ليس قبل `end` قطعًا) يُعدّ الانفصال مثبتًا؛ غير ذلك `temporalUnknown`.
- **لا تخطي `>100` ولا المتوفين:** تحذف شروط `peopleById.length <= 100` و`lifeStatus == deceased` من المدقق والبوابة، وتُحذف نسخ `ForbiddenUnionGate` الحية.
- **الجنس:** `parentSexMismatch` يصدر لكل رابط والدية بدور أب لشخص أنثى صريح أو دور أم لشخص ذكر صريح (أي نوع/حالة). لا يُشترط جنس معروف للاتحاد نفسه ولا يُستنتج جنس من الاسم؛ مسارات الإنشاء تبقى تمنع ربط مجهول الجنس والدًا (`unknownParentSex`). لا يُفرض جنس على طرفي الاتحاد حفاظًا على البيانات القائمة (مجهول الجنس يبقى مجهولًا).

## 5. الصارم والقديم والتدقيق والتوضيحي (حل تعارض `qa/family.json`)

- `FamilyTree.fromParts(...)`: **صارم دائمًا**؛ يستدعي `GraphValidator.validate(enforceMahramGate: true)` (بلا تخطي >100/متوفى) ويرفض أي مخالفة. تستعمله كل التعديلات (`_apply`)، والاستعادة بعد البوابة، والاختبارات الصارمة الجديدة، والإنشاء الجديد.
- `FamilyTree.fromLegacyParts(...)`: للبيانات المحفوظة القديمة (`LocalFamilyRepository.loadTree`) فقط: يتحقق بنيويًا (روابط/دورات/تكرار/تواريخ أساسية/جنس الدور الصريح) بلا بوابة المحارم، ثم يحسب `List<GraphIssue> legacyMahramIssues` من بوابة المحارم الكاملة ويخزنها. `hasMahramIssues` يصبح `true`؛ التعديلات على شجرة عليها مخالفات قديمة تُرفض بالمدقق الصارم حتى تُصحح (لا حذف صامت). شجرة قديمة بلا مخالفات تعمل عاديًا.
- `KinshipEngine.resolve`: إذا كانت `tree.hasMahramIssues` تُعيد نتيجة `searchIncomplete` (لا تُنتج ألقابًا من بيانات مخالفة) حتى تُصحح. لا تغيير على الأشجار السليمة.
- `FamilyTree.fromIllustrativeParts(...)`: لل fixtures الاصطناعية والبيانات التوضيحية فقط (`qa_domain_tree.dart` وبعض مساعدات الاختبار و`tool/perf_tree_generator.dart`) ولفك تسلسل النسخ قبل بوابة الاستعادة؛ تحقق بنيوي بلا بوابة محارم ولا تدقيق جنس-دور (لأن بعض أمثلة القرابة الاصطناعية تستعمل أدوار والدية بجنس رمزي لأغراض اختبار المحرك) ولا تدقيق. توثَّق في الكود أنها ليست مسار إنتاج. لا تُعدّل `qa/family.json` ولا `qa/checklists`؛ شجرة `affinity` المحمية (`p3`/`p4` أختان وزوجتا `p5`) تبقى كما هي وتُحمَّل عبر المسار التوضيحي في `test/support/qa_domain_tree.dart` فقط، وتبقى اختبارات القرابة/المصاهرة الحالية حرفية. مولّد الأداء يحتفظ بإحصاءاته المثبتة (10000 شخص/5000 زيجة/1570 زيجة أقارب) عبر المسار التوضيحي؛ وتُختبر البوابة الصارمة والأداء على أشجار سليمة مخصصة.
- `BackupSerializer.deserializeTree` يستعمل المسار التوضيحي (بنيويًا) ثم `ForbiddenUnionGate` هو من يرفض المحرم بـ`BackupValidationKind.forbiddenUnion`؛ لا يُصنّف خطأ بنيويًا بدل المحرم.
- `RedactTree` لا يتأثر لأن `parentSexMismatch` لا يعتبر الجنس المجهول تعارضًا (الحذف للتنقيح مقصود). تُمرَّر `breastfeedingLinks` و`mergeRecords` عند إعادة البناء إن لزم.

## 6. البوابة الواحدة، الأسباب، الأداء، والاستعادة

- ملف نقي جديد `lib/domain/validation/mahram_gate.dart`: `MahramGate` + `MahramCheckResult` + `UnionForbiddenReason`. يبني فهرسًا لكل تحقق/نداء: خرائط `peopleById`، أبوة/بنوة البيولوجية، أبوة/بنوة L (مع الرضاعة)، اتحادات لكل شخص، وأسلاف memoized. لا مصفوفة كل الأزواج؛ كل اتحاد مرشح يُفحص عبر فروع/أسلاف الطرفين واتحادات كل منهما فقط. تُرتَّب الأسباب حسب ترتيب الـenum وتُزال التكرارات والفحوص مستقلة عن ترتيب المدخلات.
- `GraphValidator.validate({..., bool enforceMahramGate = true})`: يتحقق بنيويًا أولًا (بما فيه `parentSexMismatch`، تواريخ الاتحاد، الاتحاد مع المتوفى، حالات الدخول، الرضاعة البنيوية)، ثم عند `true` يستدعي البوابة لكل اتحاد (مرتبًا بالمعرّف) ويرفض المحرم/الجمع/العدد/العدة/الزمن والمجهول. `forbiddenUnionIssues(...)` يصبح غلافًا حول نفس البوابة (مرشح واحد) بلا أي تخطي، ويعيد `GraphIssue(code: forbiddenUnion, reason: ...)`.
- **كل المسارات:** `FamilyTree.tryAdd*`/`tryUpdate*`/`tryRemove*`/`tryMerge*` و`_split` (إعادة التحقق الصارم من الشجرة السابقة قبل القبول؛ وسجل الدمج المخزن في نسخة يحمل شجرة سابقة)، `AddPersonPlanner`, `AddRelativeSession`, `PersonProfileSession`, `ForbiddenUnionGate`, `LocalFamilyRepository.loadTree` (قديم + تدقيق)، `RestoreBackup` (بوابة دفاع ثانية قبل أي كتابة على الأشجار المختارة قبل النسخ القبلية/الوسائط).
- **الاستعادة والدمج:`ForbiddenUnionGate.validateTree` يفحص كل الاتحادات وكل `mergeRecords[].previousTree` تعاوديًا (مع منع الدوران) بلا تخطي متوفى/كبير. `BackupSerializer` يمرر `mergeRecords` كاملة. أي اتحاد محرم في الأعماق ⇒ `BackupValidationException(forbiddenUnion)` قبل الكتابة.
- **الأداء:** الفحص على 10 آلاف شخص و5 آلاف اتحاد يجب أن يبقى ضمن حدود زمنية معقولة عبر الفهرس والأسلاف المخزنة مؤقتًا؛ يُضاف اختبار أداء (101/1000/10000) مع رفض محرّم فوق 100 وقبول شجرة سليمة، دون تخفيف اختبارات الأداء القائمة. لا سقف زمني يتخطى الفحص.

## 7. التخزين والترحيل والنسخ الاحتياطي

- **المخطط v3 (`MigrationRegistry.currentVersion = 3`):** `ALTER TABLE unions ADD COLUMN consummation TEXT NOT NULL DEFAULT 'unknown';` و`ADD COLUMN acknowledged_claim_ids TEXT NOT NULL DEFAULT '[]';` و`ALTER TABLE breastfeeding_links ADD COLUMN wet_nurse_husband_id TEXT;`. الترحيل `v2→v3` مسجل في `MigrationRegistry`، وتُولَّد `app_database.g.dart` بأداة drift القائمة (`dart run build_runner build --delete-conflicting-outputs`) دون تغيير `pubspec.*`. تُحدَّث fixtures قواعد البيانات والاختبارات (v1→v2→v3).
- **`LocalFamilyRepository`:** يقرأ ويكتب `consummation`, `acknowledged_claim_ids`, `breastfeeding_links` (بما فيها `wet_nurse_husband_id`) في `loadTree`/`_insertTree`/`_deleteTreeRows`/`deleteTree`/`saveTreesAtomically`؛ يحمّل بـ`fromLegacyParts` لتدقيق القديم؛ الملفات المشتقة لا تُعدّل يدويًا.
- **النسخ الاحتياطي v3:** `BackupManifest.currentFormatVersion = 3` مع حقل `breastfeedingLinkCount` (اختياري قديم الافتراضي 0؛ يُتحقق منه في v3). القارئ يقبل 1 و2 و3؛ v2 يبقى موقّعًا بchecksum ومقروءًا (حقول الاتحاد الجديدة تغيب ⇒ `unknown`/`[]`/روابط رضاعة فارغة)، وv3 يكتب checksum ويشمل كل الحقول. `BackupSerializer` يسلسل/يعيد: `consummation`, `acknowledgedClaimIds`, `breastfeedingLinks`، ويعيد `mergeRecords` كاملة. `ArchiveStore`/`ArchiveReader` يحسبان العد الجديد ويتحققان منه. تُعدَّل اختبارات T01 المقصودة (رقم الإصدار 2→3 واختبار الإصدار الأحدث 3→4) وتُضاف اختبارات توافق v2 القديم ورفض v3 غير المدعوم 4. 0038 لا تُعدّل؛ هذا القرار يوسّع صيغتها إلى v3.
- **الاستعادة:** `RestoreBackup` يمرر `breastfeedingLinks` عند بناء `FamilyTree.fromParts` (صارم) ويشغّل `ForbiddenUnionGate` على الأشجار المختارة قبل أي كتابة (دفاع ثانٍ حتى مع قارئ محقون).

## 8. الواجهة والنصوص (الحد الأدنى)

### 8.1 الدخول بالزوجة
- عند اختيار صلة زوج/زوجة في شاشة العلاقات (`RelationshipsScreen`): بطاقة `CheckboxListTile` بمفتاح `add-person-spouse-consummated` عنوانها `addSpouseConsummatedLabel` («تم الدخول بالزوجة» / «Consummated») افتراضيًا **مفعّل** للحفاظ على السلوك القائم؛ إلغاؤه ينشئ اتحادًا `contracted` + `notConsummated`، وتفعيله ينشئ `current` + `consummated`. يظهر أسفل اختيار الصلة وقبل الملخص. الحقول في `AddPersonDraft`: `spouseConsummated` (افتراضي true) و`acknowledgeClaimWarnings` (افتراضي false) ضمن `==`/`hashCode`/`copyWith` وتُصفَّر عند تغيير الصلة/الوضع/الهدف/الحفظ/الإغلاق ولا تمسح التحذير عند الرفض. المسارات الأخرى `linkParentsAsCurrentSpouse` و`other_parent_section` تُنشئ `current` + `consummated` (والدان لطفل مشترك).
- **تعديل الدخول لاتحاد قائم:** قسم «الزيجات» في ملف الفرد (`person-profile-unions-section`) يعرض كل اتحاد للشخص (الشريك + حالة الاتحاد) مع `CheckboxListTile` `person-union-consummated-<unionId>`؛ التبديل يستدعي `FamilyTree.tryUpdateUnion`: عند التفعيل `consummated` (وإن كانت الحالة `contracted` تصبح `current`)، وعند الإلغاء `notConsummated` (وإن كانت `current` تصبح `contracted`). تظهر رسالة عربية عند الرفض (`person-union-error`). هذا أدنى تعديل للدخول ولا يفتح إدارة الحالات/التواريخ الكاملة (F11/F12).
- `AddRelativeDraft` القديم يحصل على `spouseConsummated` افتراضي true وتُبنى الاتحادات بنفس القاعدة.

### 8.2 إدخال الرضاعة المحرّمة
- قسم في ملف الفرد `person-breastfeeding-section` بعنوان `addBreastfeedingTitle` («الرضاعة المحرمة» / «Breastfeeding (mahram)»): يسرد الروابط التي يكون فيها الشخص رضيعًا أو مرضعة بصيغة `addBreastfeedingStatement(nurse, child)` ومع زر حذف `person-breastfeeding-remove-<childId>-<nurseId>` وزر إضافة `person-breastfeeding-add`.
- زر الإضافة يفتح حوار `person-breastfeeding-dialog` بحقول: الرضيع `person-breastfeeding-child-<id>` (افتراضي صاحب الملف)، المرضعة `person-breastfeeding-nurse-<id>` (الإناث فقط عدا الرضيع)، وأبو الرضاعة اختياري `person-breastfeeding-husband-<id>` من أزواج المرضعة الذكور أو `person-breastfeeding-husband-none`، وزر تأكيد `person-breastfeeding-confirm` وإلغاء `person-breastfeeding-cancel`. عند الحفظ يُنشئ `BreastfeedingLink` عبر `tryAddBreastfeedingLink` ويُبلّغ `onTreeChanged` ثم يحدّث الواجهة؛ الأخطاء تظهر بالعربية في `Semantics(liveRegion: true)` (`person-breastfeeding-error`) بأسبابها (ذاتي/جنس/تكرار/مجهول).
- جميع عناصر اللمس ≥48dp، تعمل 320×640 وتكبير 200% بالعربية والإنجليزية RTL/LTR فاتح/داكن بلا تجاوز، ومفاتيحها ثابتة للاختبارات.

### 8.3 العرض والتحقق من الأسطح
- `RelationshipsScreen` يعرض رسالة السبب العربية من `reason` في `add-relative-problems` (liveRegion) لكل سبب من الأسباب أعلاه؛ بطاقة تحذير الإفادة `add-relative-claim-warning` مع `CheckboxListTile` `add-claim-warning-ack` والنص `addWarningClaimContradictsUnion`؛ زر الحفظ معطل حتى الإقرار عند وجود تحذير، والملخص يذكر حالة الدخول.
- `PersonProfileScreen` يعرض `person-union-error` و`person-breastfeeding-error` كـliveRegion؛ لا تغيير في مفاتيح الملف القائمة.
- `l10n_test` يتحقق من كل المفاتيح الجديدة حرفيًا بالعربية والإنجليزية، ويضيف حارسًا يرفض `??`/`؟؟` وU+FFFD في قيم ARB.

## 9. تعديلات الاختبارات القائمة المقصودة (دون إضعاف)

تُستبدل بيانات غير صالحة ببيانات صالحة أو بالمسار التوضيحي/القديم حيث يقتضي الاختبار ذلك، مع إبقاء كل تأكيدات السلوك حرفية:

- `test/support/qa_domain_tree.dart` و`layout_fixtures.dart` وتوابعها: التحويل إلى `fromIllustrativeParts` حيث تمثل العائلة التوضيحية (بما فيها `affinity` المحمية بلا تعديل، و`multiMarriageTree`). لا استخدام لهذا المسار في اختبارات البوابة الصارمة.
- `test/domain/layout/tree_layout_test.dart` (زواج خال بابنة أخته في حالة عبر الأجيال) و`test/features/relationships/relationship_explanation_panel_test.dart` (زوجة وعمتها معًا): إعادة بناء الحالة بعلاقات غير محرمة تحفظ غرض التخطيط/المسارين.
- `test/application/family/add_person_other_parent_test.dart` و`test/features/relationships/other_parent_sheet_test.dart`: فصل بيانات الشخص متعدد الحالات إلى أشخاص/سيناريوهات قانونية تحفظ ترتيب الشرائح والوسوم والمعطّلات.
- `test/domain/kinship/affinity_rules_test.dart` وبقيتها: إما بيانات صالحة أو استخدام اختبار القاعدة عبر الشجرة التوضيحية مع إبقاء التوقعات.
- `test/data/backup/backup_v2_test.dart` و`backup_selection_restore_test.dart`: بناء الأرشيفات المحرمة عبر JSON خام (`writeLegacyV1Archive`/مكافئات) بدل `FamilyTree.fromParts` المحرم؛ تحديث توقع الإصدار 3 ورفض 4 وإضافة توافق v2.
- `test/data/database/migration_*` و`database_fixtures.dart`: `currentVersion = 3` وترحيل 2→3 وبيانات v1/v2/v3.
- `test/domain/validation/graph_validator_test.dart`: إضافة أجناس صريحة عند الحاجة أو إبقاء المجهول حيث لا تعارض؛ إضافة اختبارات البوابة الجديدة.
- `test/application/family/add_person_shared_parent_test.dart` («pinned parent link ... mismatched recorded sex»): يُقبل نسخ والد مجهول الجنس كما هو، وأما الأب المسجّل أنثى فيُرفض الآن بـ`sexRoleConflict` ضمن تحديث T03 لتعارض الجنس والدور (تثبيت سلوك أشد لا إضعاف).
- `test/domain/family/family_tree_test.dart` (إعادة زواج/تعدد): جنس صريح للأطراف بدل مجهول الجنس لتفادي iddah المحتمل، مع بقاء كل تأكيدات إعادة الزواج والاتحادات المتعددة؛ واختبار K07 يكتفي بدورة النسب لأن البوابة تتوقف عند وجود دورة بنيوية.
- `test/application/perspective/large_tree_perspective_test.dart` و`f7_composed_path_performance_test.dart` و`tree_virtualization_test.dart`: مولّد الأداء يبقى إحصائيًا كما هو عبر المسار التوضيحي (فيه 10 أزواج أخوة كامنة في بياناته المولّدة) ولا يُستخدم لإثبات البوابة.
- `test/domain/layout/tree_layout_test.dart` (`_reversedTree`) و`test/features/relationships/relationship_explanation_panel_test.dart` و`backup_v2_test` و`backup_selection_restore_test`: استخدام `fromIllustrativeParts` في إعادة بناء Fixtures/أرشيفات اختبار المحرمات مع بقاء تأكيدات التخطيط والتسمية والرفض حرفية.
- أي اختبار إضافي يفشل بسبب صرامة البوابة يُصلح ببيانات صالحة أو توضيحية مع تسجيله هنا/في سجل المحاولة؛ لا يُستخدم `skip` ولا يُخفف تأكيد سلوكي.

## 10. الملفات المسموح بها والمحمية

- **مسموح:** `lib/domain/family/` (union_period, breastfeeding_link, family_tree)، `lib/domain/validation/` (graph_validator, date_validator, mahram_gate جديد)، `lib/domain/backup/forbidden_union_gate.dart`، `lib/domain/kinship/kinship_engine.dart` (حجب التدقيق فقط)، `lib/application/family/` (add_person, add_relative, person_profile, shared_parent_sibling عند اللزوم)، `lib/application/backup/restore_backup.dart`، `lib/application/export/redact_tree.dart` عند اللزوم، `lib/data/database/` (tables, migrations, app_database.dart/g.dart المولد)، `lib/data/repositories/local_family_repository.dart`، `lib/data/backup/` (manifest, serializer, archive_store, archive_reader)، `lib/features/relationships/`، `lib/features/person/`، `lib/features/backup/` عند الحاجة لتصنيف الخطأ، `lib/l10n/app_ar.arb` و`app_en.arb` والمولدة عبر `flutter gen-l10n --format` فقط، الاختبارات و`test/support/`، `docs/decisions/0040-full-mahram-gate.md`، `docs/FileMap.md`، `Plan.md`.
- **محمي:** `pubspec.yaml`, `pubspec.lock`, `android/`, `qa/*` (بما فيه `qa/family.json` و`qa/checks.md`), `assets/*`, `docs/Nasab*.md`, `docs/Nasab-Audit.md`, `docs/decisions/0001..0039`, `analysis_options.yaml`, `test/architecture/*`, `AGENTS.md`, `README.md`, `.gitattributes`, إعدادات/توقيع/بناء/SDK/Gradle/JDK. لا اعتماديات جديدة ولا بيانات عائلية حقيقية.

## 11. خطة الاختبار الأحمر ثم الأخضر

- **أحمر أولًا قبل أي كود إنتاج:** تُضاف اختبارات فاشلة (سلوكيًا حيث أمكن عبر API القائم، وتصريفًا للمفاهيم الجديدة حيث يلزم) لكل صف في المصفوفة × الجنسين × العمق (3 أجيال فأكثر حيث يلزم)، والرضاعة مع/بلا فحل، والربيبة بدخول/بلا دخول، والربيبة بعد الطلاق قبل الدخول، وأم الزوجة بمجرد العقد وبعد الطلاق/الوفاة، وحلائل الأبناء وزوجة الأب، والجمع بين الأختين/العمة في التزامن والعدة والانفصال بمجهول/بتاريخين، والخامسة، والمرأة ذات الاتحاد الثاني، والعدة، والزمن قبل الميلاد/بعد الوفاة/المتوفى/التقويمين،>100 شخص، `parentSexMismatch`، تعارض العقد/الدخول، حتمية الأسباب، الأداء 101/1000/10000، الدمج/الانقسام، النسخ/الاستعادة v1/v2/v3 والرفض قبل الكتابة، الترحيل v2→v3، الحفظ/إعادة الفتح/الحذف، وواجهة الدخول والرضاعة ورسائل الأسباب العربية وl10n.
- يُسجَّل الأمر والخرج الأحمر الفعلي (وحُفظ الملخص في سجل المحاولة) ثم يُلتزم الاختبار الأحمر ويُدفع قبل كود الإنتاج. لا تُعدّل التوقعات بعد الأخضر إلا لتصحيح خطأ واضح في الاختبار أو لفّ تنسيق، مع توثيق.

## 12. التحقق والدفع

- `flutter pub get --enforce-lockfile`، `flutter gen-l10n --format` عند تغيير ARB، `dart format --output=none --set-exit-if-changed lib test`، `flutter analyze --no-pub` ← «No issues found!»، `flutter test --no-pub --concurrency=1` الكامل ← الكل أخضر، `flutter build apk --debug --no-pub`، `git diff --check`، فحص بصمتي `assets/icon.jpg` و`qa/family.json` والملفات المحمية، اختبار نسخة نظيفة من `origin/main` (W03)، ثم تحديث `Plan.md` ودفعه والتحقق من `HEAD == refs/heads/main`. فحوص الهاتف الحقيقي وTalkBack وP01/P02 تبقى BLOCKED ما لم يتوفر جهاز.
