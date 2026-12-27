# 0006 • الإفادات الناقصة والتعارض وسحب الدليل

- التاريخ: 2026-12-27 (ضمن N11)
- الحالة: معتمد

## السياق

يحتاج N11 إلى إدارة الإفادات الناقصة والتعارض وسحب الدليل في `lib/domain/` بـDart خالص دون إنشاء أشخاص وهميين أو آباء مجهولين مشتركين، ومع استمرار عزل الأشجار وعدم استنتاج الجنس أو الزواج من الاسم أو الوالدية. حالات القبول المرتبطة هي K05 (خال يُذكر قبل تسجيل الأم ثم يكتمل دليله ثم يُفصل الدليل مع الاحتفاظ بالإفادة وسحبها والتراجع)، وK06 (أخ شقيق يُصرَّح به مع اختلاف الأمين المؤكد ثم يُرفع اشتباه تكرارهما ثم يُدمجان فيصبح شقيقًا، دون نشوء عم من ادعاء متنازع عليه وحده)، وK09 (فصل أحد الوالدين عن طفل مشترك وتكرار ذلك مع الكفالة، مع إظهار عدم اكتمال البحث لا نفي القرابة). توجيهات المراجعة في `docs/Nasab-Audit.md` و`docs/Nasab-Review.md` تحدد الحقول الدلالية: صاحب المنظور والقريب ونوع الصلة والمصدر وحالة التحقق، وعدم إنشاء أم وهمية، ودمج العرض عند اكتمال الدليل مع بقاء مصادره، وسؤال المستخدم عند فك الدليل، وعدم اشتقاق فروع من الجزء المتنازع عليه.

## القرار

1. **نموذج الإفادة** في `lib/domain/family/claim.dart`: أُضيف `ClaimId` (معرّف قيمي غير فارغ ومقصوص) و`RelationClaim` غير القابل للتعديل بحقول: `id` و`subjectId` (صاحب المنظور) و`relativeId` (القريب) و`relation` من `ClaimRelation` (‏18 نوعًا: إخوة شقيق/لأب/لأم/غير محدد بجنس الهدف أو بلا جنس، وأعمام/عمات/أخوال/خالات للجانبين) و`source` من `ClaimSource` (`userEntered` أو `imported`) و`status` من `ClaimStatus` (`declared` و`verified` و`underReview` و`needsConfirmation`). الإفادة محلية داخل شجرتها، ولا تُنشئ أبدًا شخصًا أو والدًا وهميًا أو رابطًا ضمنيًا. أُضيفت `FamilyTree.claims` و`claimById` و`claimsBetween` و`tryAddClaim` و`tryWithdrawClaim` و`tryConfirmClaim`.

2. **اشتباه التكرار** في `lib/domain/family/duplicate_suspicion.dart`: أُضيف `SuspicionId` و`DuplicateSuspicion` (`id` و`firstPersonId` و`secondPersonId` و`source`) و`FamilyTree.duplicateSuspicions` و`suspicionsOf` و`tryRaiseDuplicateSuspicion`. رفع الاشتباه لا يدمج الشخصين ولا يغيّر النسب؛ يبقى سجل مراجعة حتى يقع دمج صحيح. عند `tryMergePeople` تُعاد كتابة المراجع إلى المعرّف الباقي، وتُسقط الإفادة التي تصبح بين الشخص نفسه، وتُطوى الإفادات المكررة إلى أصغر معرّف، ويسقط الاشتباه الذي صار بين الطرفين المدموجين (لأن الدمج حسمه) وتُطوى أزواج الاشتباه المكررة.

3. **قواعد تقييم الإفادة** في `lib/domain/kinship/rules/claim_rules.dart`: `ClaimRules.codeFor` يربط كل `ClaimRelation` برمز `RelationCode` مستقر واحد، و`supportingCodeFor` يطابق الإفادة مع المعاني المستنتجة. عند التحقق يستخدم `SiblingRules` لإفادات الإخوة و`LineagePathRules` لإفادات الأعمام والأخوال، ويُقبل المعنى الأعم للإخوة إذا وفره معنى مؤكد أخص من الجنس نفسه (مثل `brother_unspecified` مع `full_brother`)، بينما لا يكفي المعنى الأعم لإثبات إفادة أخص. التعارض يقع عند:
   - مخالفة جنس الهدف الصريح المسجل للجنس الذي تقوله الإفادة (مثل «أخ» مع أنثى مسجلة)؛
   - إفادة إخوة محددة النوع (شقيق/لأب/لأم) تناقض والديها البيولوجيين المؤكدين: فالشقيق ينتاقض مع اختلاف الأب أو الأم المؤكد، ولأب ينتاقض مع اختلاف الأب أو اتحاد الأم المؤكد، ولأم ينتاقض مع اختلاف الأم أو اتحاد الأب المؤكد، وكذلك مع نوع أخوّة مؤكد مختلف؛
   - غياب الدليل ليس تعارضًا: تبقى الإفادة تصريحًا `declared` ولا يُستنتج جنس أو نوع.
   `reconcile` يعيد حساب الحالة بعد كل تعديل مقبول في الشجرة: التعارض ← `underReview`، والدليل المطابق ← `verified`، وزوال دليل كان يدعم إفادة ← `needsConfirmation` مع الاحتفاظ بالإفادة، والتأكيد يعيدها `declared` إن لم يعد لها دليل. الإفادة قيد المراجعة لا تساهم بأي معنى ولا تُشتق منها فروع.

4. **المعنى والمصدر والدليل** في `lib/domain/kinship/relation_meaning.dart` و`relation_evidence.dart` و`kinship_engine.dart`: أُضيف `ClaimEvidence` يحمل الإفادة وحدها بلا مسار مُختلق، وأُضيف إلى `RelationMeaning` حقل `claims` غير قابل للتعديل ومرتب بمعرّف الإفادة. إذا لم يوجد دليل مؤكد يظهر المعنى برمز الإفادة ودليل `ClaimEvidence`؛ وإذا اكتمل الدليل يبقى `evidence` هو الدليل المشتق (`LineagePathEvidence` أو `SiblingEvidence` أو غيره) وتُضاف الإفادة إلى `claims`، فلا يتكرر الرمز ولا اللقب وتبقى المصادر. لا تُشتق علاقات إضافية من الإفادة نفسها (لا عم من ادعاء أخوّة، ولا أخ من ادعاء خال)؛ الإفادة تعمل في اتجاه صاحب المنظور إلى القريب كما أُدخلت. `KinshipResolution.pendingClaims` يعيد الإفادات المتعارضة بين الشخصين أنفسهما مرتبة بمعرّفها، وقد تكون النتيجة `undetermined` مع وجود إفادة قيد المراجعة.

5. **سحب الدليل** في `lib/domain/family/family_tree.dart`: أُضيف `tryRemoveParentLink` (يطابق الرابط بقيمته الكاملة ويرفض غير الموجود بـ`unknownParentLink`) و`tryRemoveUnion` (يرفض غير الموجود بـ`unknownUnion`). إزالة الدليل لا تحذف الإفادة ولا تغيّر الأشخاص الآخرين؛ إن كانت الإفادة مدعومة سابقًا انتقلت إلى `needsConfirmation` لتظهر تصريحًا ويُسأل المستخدم، ثم يُثبت اختياره بـ`tryConfirmClaim` أو `tryWithdrawClaim`. تُربط الروابط الكافلة (`foster`) والتبنية (`adoptive`) والروابط غير المؤكدة كما في N07: لا تتحول إلى نسب بعد إضافة رابط كفالة أو إزالته. التراجع لكل اختيار متاح لأن كل تعديل يعيد شجرة جديدة ولا يغيّر الأشجار السابقة.

6. **حدود البحث وعدم الاكتمال** في `lib/domain/kinship/search_limits.dart` و`lineage_path_rules.dart` و`kinship_engine.dart`: أُضيف `KinshipSearchLimits` (`maxGenerations` و`maxVisitedNodes` و`maxCandidatePaths` بقيم افتراضية 32 و20000 و2048) و`LineagePathRules.evaluateWithLimits` التي تعيد `LineagePathEvaluation(meanings, isComplete)`. عند بلوغ حد الأجيال أو عدد العقد أو عدد المسارات يُعلَّم البحث غير مكتمل حتميًا بحسب ترتيب الروابط المرتب، وتُحفظ المعاني المؤكدة التي وُجدت قبل الحد. أُضيف إلى `RelationCode` الرمز `search_incomplete` قبل `undetermined`، وإلى `RelationMeaning` المُنشئ `searchIncomplete`، وإلى `KinshipResolution` الحقل `isComplete` (افتراضيًا `true`) و`isSearchIncomplete`. إذا لم يُثبت أي معنى ولم يكتمل البحث فالنتيجة الوحيدة هي `search_incomplete` وليست `undetermined`، و`isUndetermined` يتطلب اكتمال البحث؛ وإذا ثبت معنى مع عدم الاكتمال تبقى المعاني المثبتة مع `isComplete=false`. القواعد المباشرة والإخوة والزيجات الصريحة محلية وتبقى كاملة.

7. **سلوك حالات القبول**:
   - K05: إفادة «سعيد خال» قبل تسجيل الأم تعطي `maternal_uncle` بدليل `ClaimEvidence` دون إنشاء أم أو شخص وهمي؛ تسجيل الأم وربط أخيها المؤكد يدمج الإفادة في معنى `maternal_uncle` واحد بدليل مسار نسب مع بقاء الإفادة في `claims`؛ فصل رابط الأم يعيد الإفادة `needsConfirmation` بوصفها تصريحًا واحدًا؛ التأكيد يبقيها `declared`، والسحب يزيلها فقط، وإعادة الربط تعيد `verified`، وكل شجرة سابقة سليمة.
   - K06: إفادة «أخ شقيق» مع اختلاف الأمين المؤكد تدخل `underReview` فيبقى `paternal_brother` المشتق من الروابط الفعلية دون أن تصير الإفادة معنى، وترفع `mother1`/`mother2` اشتباه تكرار يبقي المراجعة دون دمج؛ الدمج الخاطئ يُرفض (مثل `parentRoleAmbiguous`) والدمج الصحيح للأم يجعل الأخوّة شقيقة مؤكدة فتصبح الإفادة `verified` ومعنى `full_brother` واحدًا بدليل `SiblingEvidence` ومصدر الإفادة، ويبقى الادعاء المتنازع عليه وحده بلا عم للابن.
   - K09: فصل رابط الأب البيولوجي يزيل الأب والعم لأبي من جهة الطفل مع بقاء الأم والخال، وإضافة رابط كفالة للأب أو إزالته لا تعيد أي نسب؛ وعلى سلسلة أجيال يتجاوز طولها الحد يعرض المحرك `search_incomplete` مع `isComplete=false` بدل نفي القرابة.

## البدائل المرفوضة

- **إنشاء أم أو والد مجهول مشترك أو شخص بديل للإفادة**: يخالف K05 وB04 وعقد «دون أشخاص مجهولين مشتركين»، ويخلق نسبًا وهمية؛ استُبدل بتخزين الإفادة بجوار الشخصين الحقيقيين فقط.
- **اشتقاق فروع كاملة من الإفادة (عم لأولاد صاحب الإفادة مثلًا)**: يخالف «لا تُشتق فروع من الجزء المتنازع عليه» ويحوّل التصريح إلى نسب مؤكد؛ اقتُصر على المعنى المباشر في اتجاهه، ولا يُشتق شيء من الإفادة قيد المراجعة.
- **اعتبار الأخوّة المعلنة متعدية أو جامعة لوالد مجهول**: يخالف B01 وK06 وعزل التصريح عن الدليل؛ الأخوّة غير المتعدية تبقى من الروابط البيولوجية المؤكدة فقط.
- **إسقاط الإفادة تلقائيًا عند فك الدليل أو عند التعارض**: يخالف K05 («الاحتفاظ بالإفادة») وK06 («الاحتفاظ بالمصدرين مع طلب مراجعة»)؛ استُبدل بحالتي `needsConfirmation` و`underReview` مع إبقاء المصدر.
- **دمج الشخصين تلقائيًا عند رفع اشتباه التكرار**: يخالف K07 و«لا يُدمج شخصان لمجرد تشابه»؛ الاشتباه سجل مراجعة فقط والدمج عملية صريحة مُتحقق منها.
- **إظهار معنى مكرر للإفادة مع المعنى المشتق أو إخفاء المصدر عند الدمج**: يخالف «لا لقب مكرر» و«يبقى مصدره»؛ دُمجت في معنى واحد مع `claims`.
- **إرجاع `undetermined` عند بلوغ حدود البحث أو اعتبار غياب الدليل نفيًا للقرابة**: يخالف K09 وتوجيه المراجعة؛ أُضيف `search_incomplete` و`isComplete=false` وبقي `undetermined` للاكتمال المثبت فقط.
- **تطبيق حدود البحث على النسب المباشر أو الإخوة أو الزيجات الصريحة**: يخلط المحلي بالبحث عبر الأجيال؛ بقيت الحدود لمسارات النسب فقط.

## الأثر

- طبقة `domain` تبقى Dart خالصة ويمر فحص حدود الاستيراد؛ الملفات المضافة `lib/domain/family/claim.dart` و`duplicate_suspicion.dart` و`lib/domain/kinship/search_limits.dart` و`lib/domain/kinship/rules/claim_rules.dart`، والمعدلة `family_tree.dart` و`graph_validator.dart` و`relation_code.dart` و`relation_evidence.dart` و`relation_meaning.dart` و`kinship_engine.dart` و`rules/lineage_path_rules.dart`، وسجل القرار هذا.
- الاختبارات المضافة: `test/domain/family/claim_test.dart` و`duplicate_suspicion_test.dart`، وتوسيع `test/domain/family/family_tree_test.dart` و`test/domain/validation/graph_validator_test.dart` و`test/domain/kinship/kinship_engine_test.dart` (مجموعة K09)، والجديدة `test/domain/kinship/claim_rules_test.dart` و`claim_kinship_test.dart` و`search_limits_test.dart`، مع مساعدات `test/support/kinship_builders.dart`.
- لا تغيير في `pubspec.yaml` أو `pubspec.lock` أو `qa/` أو الوثائق المرجعية أو `android/` أو `lib/main.dart`؛ حالات `qa/checklist.json` تبقى `not_run` لأن K05 تمتد إلى N21 وN23، وK06 إلى N12، وK09 إلى N12 (مع تغطية مجال K09 الآلية ضمن N07 وN11).

## التراجع

إزالة الملفات الأربعة المضافة أعلاه والاختبارات الخمسة الجديدة `claim_rules_test.dart` و`claim_kinship_test.dart` و`search_limits_test.dart` و`claim_test.dart` و`duplicate_suspicion_test.dart` وهذا السجل، وإرجاع `family_tree.dart` و`graph_validator.dart` و`relation_code.dart` و`relation_evidence.dart` و`relation_meaning.dart` و`kinship_engine.dart` و`lineage_path_rules.dart` و`test/support/kinship_builders.dart` والاختبارات الموسعة إلى حالة N10 (إزالة `search_incomplete` و`isComplete` و`pendingClaims` و`claims` والأدلة والإفادات والاشتباهات والحدود)، ثم تحديث صف N11 في `Plan.md`. لا توجد آثار على بيانات أو حزم.
