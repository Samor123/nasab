# 0037 • F18: استنتاج مسارات القرابة من إفادات الأخوة المسجلة

- التاريخ: 2026-12-31 (بعد مراجعة عدائية ثلاثية مستقلة وإغلاق ثغراتها قبل التنفيذ).
- الحالة: **معتمد للتنفيذ** — يُنفَّذ في محادثة جديدة بعد أمر المالك «نفّذ الخطة PLAN.md وحدّثها بعد الانتهاء.»، ويكون F18 هو الصف القابل للتنفيذ التالي بعد F17 مع بقاء F11/F12/F16 مؤجلة.
- يستند إلى: طلب المالك 2026-12-31 (عدم ظهور صلة على بطاقة الأم وبطاقة صاحب الشجرة عند تمركز ابن أخي والد الأم بعد إضافة أخ الأخوة كإفادة)، `Plan.md` F18، و`docs/decisions/0021-claims-specification.md` و`0030-f7-composed-path-labels.md` و`0033-sibling-add-shared-parent.md` و`0035-f15-mixed-collateral-labels-and-sibling-constraints.md`.
- لا تُعدَّل الوثائق المحمية `0021` و`0033` و`0035` ولا `0004`/`0006`/`0022`; تُسجَّل مقترحات تعديلها في §12 فقط.

## 1. المشكلة والسبب الجذري

- عائلة اصطناعية: `me` ابن `mom`، و`mom` ابنة `mgf`، و`uncle` أخو `mgf` مسجَّل بإفادة أخوة معلنة فقط (مثل `brotherUnspecified` من `confirmSibling` أو `fullBrother`) بلا أب مشترك مربوط ولا `ParentLink` بينهما، ولـ`uncle` ابن `son` برابط أبوي بيولوجي مؤكد.
- حاليًا `LineagePathRules` و`SiblingRules` و`ComposedPathRules` و`AffinityRules` تتبع روابط `ParentLink.establishesBiologicalLineage` المؤكدة فقط. إفادة الأخوة تظهر فقط للزوج المباشر عبر `claimsBetween`، ولا تُستخدم كحافة أو والد رمزي؛ لذلك عند تمركز `son` تعطي البطاقات `undetermined` رغم أن الإفادة صريحة من المستخدم وتقتضي منطقيًا وجود والد مشترك ولو كان اسمه مجهولًا.
- المطلوب: استنتاج القرابة في **الذاكرة فقط** من إفادات الأخوة المصرَّح بها، دون إنشاء أو حفظ `Person` أو `ParentLink` أو `Claim` جديد، ودون تغيير الشجرة أو حالات الإفادات أو التخطيط أو التخزين.

## 2. القرار المركزي: طبقة نقية منفصلة واستدعاء محصور

1. تُنفَّذ قاعدة/فهرس نقية جديدة تحت `lib/domain/kinship/rules/` (مثل `claim_lineage_path_rules.dart` و`claim_sibling_bridge_index.dart`) **لا تُعدَّل `LineagePathRules` ولا `LineageRules` ولا `ClaimRules` ولا `SiblingRules` ولا `SiblingConstraintIndex` ولا `FamilyTree.fromParts` ولا `GraphValidator` ولا `AffinityRules` ولا `ComposedPathRules` ولا `relation_code.dart` ولا `search_limits.dart`**.
2. تُستدعى القاعدة من `KinshipEngine.resolve` فقط بعد تشغيل خط الأنابيب القائم كاملًا (النسب، الأخوة، المسارات الحقيقية، المصاهرة، الإفادات المباشرة، ومسار F7 الاحتياطي)، وبعد استبعاد كل زوج لا يكون أساسه مكتملًا و`undetermined` بلا `pendingClaims`.
3. السبب: `ClaimRules.assess` يستدعي `LineagePathRules.evaluateAll` لإفادات العمومة/الخؤولة، و`FamilyTree.fromParts` يعيد `ClaimRules.reconcile`؛ أي استنتاج داخل `LineagePathRules` سيجعل الإفادة تثبت نفسها وتتحول من `declared` إلى `verified`. تبقى `ClaimRules` و`SiblingRules` و`LineagePathRules` بمعزل تام عن الإفادات كما في 0035 §هـ، ولا يتغير أي `ClaimStatus`.

## 3. نموذج الجسر (Bridge) وحدوده المقصودة

1. **لا تُنشأ عقدة والد رمزية ولا `PersonId` اصطناعي ولا `ParentLink` وهمي ولا `Person` جديد**، ولا يُسمح لأي معرّف رمزي أن يظهر في `tree.people` أو `TreeLayout` أو `PeopleScreen` أو `RelationPathHighlight` أو أي واجهة/تسلسل/تخزين.
2. لكل زوج إفادة أخوة مؤهل زوج غير مرتب `{A, B}` (مفتاحه `PersonId` مرتب نصيًا) **جسر واحد** يحمل:
   - النوع البنيوي الموحّد: `full` أو `paternal` أو `maternal` أو `unspecified`.
   - قائمة `ClaimId` المصدرية مرتبة فريدة.
   - لا يدخل `ClaimId` ولا الاتجاه في مفتاح الجسر (حتى لا تتكرر الجسور مع الإفادتين المتوافقتين).
3. **شكل المسار القانوني المسموح:** صعود حقيقي مؤكد (`ParentLink` بيولوجي مؤكد) من المركز إلى الطرف `A`، ثم الجسر `A⇄B`، ثم هبوط حقيقي مؤكد من `B` إلى الهدف. **جسر واحد على الأكثر في المسار**، ويكون نقطة التحول بين الصعود والهبوط. المسار بسيط بلا تكرار أي شخص (لا يتكرر أي `PersonId` عبر الصعود والجسر والهبوط)، والصعود خطوات `toParent` فقط والهبوط خطوات `toChild` فقط. لا سلسلة جسور، ولا ربط الجسر بأب/أم حقيقي مؤكد لأحد الطرفين، ولا استنتاج أب/أم مباشر أو أخوة مباشرة من الجسر. التوجيه صريح: `{first}=A` هي نهاية الصعود وبداية الجسر و`{second}=B` هي بداية الهبوط، ويُخزَّن الاتجاه المرتب `A/B` في الدليل (`bridgeFromPersonId`/`bridgeToPersonId`) إلى جانب مفتاح الجسر غير المرتب `{first, second}`.
4. **سياسة عدم الربط بالوالد المؤكد (Policy B):** يبقى الجسر مجردًا حتى لو كان لأحد الطرفين أب/أم مؤكدة؛ لا تُنسب علاقة الأب المؤكد للطرف الآخر في F18 (قيد مقصود موثق يُختبر: لا تُصدر رموز `father`/`mother`/`son`/`daughter`/`childUnspecified` ولا أخوة مباشرة من مسار الجسر). هذا يمنع اختلاق نسب ويمنع انفجار القيود/التعديات.
5. **الحساب التوليدي والتصنيف:** يُحسب الجسر كخطوتي صعود وهبوط في التصنيف (مثل أخوين حقيقيين يشتركان في والد)، أي `ascent = realAscent + 1` و`descent = realDescent + 1`؛ لذلك:
   - المسار المباشر بين طرفي الجسر فقط (`realAscent=0` و`realDescent=0`) يعطي شكل `(1,1)` ولا يُصدر رمز أخوة بنيوي (يبقى سلوك الإفادة المباشرة الاتجاهي كما هو). هذا الشكل غير قابل للوصول عبر `KinshipEngine` لأن حصر الإفادة المباشرة في §5.2 يعيد نتيجة الأساس لأي زوج بينهما إفادة مباشرة؛ لذلك يُختبر الشكل `(1,1)` مباشرة على القاعدة/الفهرس النقيين لا عبر المحرك.
   - يجب أن تُصدر نفس رموز `LineagePathRules` الحالية للعلاقات المقابلة (`paternalUncle`, `paternalUncleSon/Daughter`, `paternalDistantCousin*`, `maternalGreatUncle`, `brothersSon/Daughter`, `siblingsDescendant*` ...) دون أي `RelationCode` جديد.
6. **الجهة والجنس:** لا يُستنتج دور/جنس الوالد المشترك من الإفادة؛ جانب «عم/خال» يأتي من دور أول خطوة صعود حقيقية ومن جنس فرع/هدف حقيقي من `Person.sex` فقط. النوع البنيوي للجسر يُستعمل للتعارض وللشرح فقط، لا لتحديد جنس أو جهة. لا يُستعار جنس من نص الإفادة (`brotherUnspecified` لا يملأ `Person.sex == null`)؛ عند جهل الجنس تُستعمل صيغ `Person.sex` الحالية (المباشرة أو الموزعة وفق F15 حيث ينطبق ذلك، لا تعميم على كل الألقاب).
7. **سياسة التسمية:** لا تُغيَّر نصوص القاموس ولا `labelForCode`؛ تُركَّب الألقاب من المسار عبر منسّق مشترك يفهم الجسر. لفظ `ابن ابنة عمي` هو المعتمد وفق القاموس/F15 (وليس «ابن بنت عمي» العامية)؛ لا يُعدّل القاموس في F18. عند `tree == null` يُستخدم `labelForCode` احتياطيًا للرموز البعيدة كما في F15، ويجب أن تمرر الواجهات الشجرة.

## 4. أهلية الإفادات والتعارض والتوحيد

1. **إفادات الأخوة فقط:** `fullBrother`/`fullSister`/`fullSiblingUnspecified`، `paternalBrother`/`paternalSister`/`paternalSiblingUnspecified`، `maternalBrother`/`maternalSister`/`maternalSiblingUnspecified`، `brotherUnspecified`/`sisterUnspecified`/`siblingUnspecified`. **إفادات العمومة/الخؤولة وحدها مؤجلة خارج F18** (لا تُشتق منها أخوة أو أبناء عم؛ إن احتاج المالك ذلك فهو بند مستقل بمراجعة مستقلة).
2. **الحالات:** تُقبل `declared` و`verified` و`needsConfirmation` (اتساقًا مع F13/F15)؛ تُستبعد `underReview` قبل أي دمج (وإلا ألغت إفادة قيد المراجعة إفادة صحيحة). لا تُغيَّر حالة أي إفادة. في شجرة صالحة بعد `ClaimRules.reconcile` لا تبقى إفادة أخوة `verified` إلا بوالد بيولوجي مشترك مؤكد يُستبعد بالبند §4.5؛ لذلك تُختبر مصفوفة الحالات الاثنتي عشرة × الحالات × المصدرين × الاتجاهين على دالة الدمج النقية `mergedBridge` في الفهرس، وتُختبر `declared` و`needsConfirmation` و`underReview` أيضًا عبر المحرك (تصل `needsConfirmation` بإضافة إفادة مدعومة ثم سحب الدليل).
3. **توحيد الزوج:** يُجمع لكل زوج غير مرتب بعد استبعاد `underReview`:
   - إذا كانت الأنواع المحددة المختلفة أكثر من واحد (`full` مع `paternal` أو `maternal`، أو `paternal` مع `maternal`) ⇒ **لا جسر**؛ لا يُخمَّن.
   - `full` أو `paternal` أو `maternal` مع أي عدد من `unspecified` ⇒ النوع المحدد (الأقوى) هو النوع البنيوي، وتُجمع كل `ClaimId` كمصادر.
   - `unspecified` فقط (بما فيه `brother`/`sister`/`sibling` غير المحددة) ⇒ جسر `unspecified` واحد.
   - اختلاف صياغة الجنس (`brother`/`sister`) لا يغيّر النوع البنيوي؛ جنس الهدف من `Person.sex` فقط، والاتجاه لا يغيّر الزوج.
4. **مصفوفة التعارض مع الوقائع المؤكدة** (تطابق `ClaimRules._siblingKindContradictsParents` للأنواع المحددة وتشدّد عليها في `unspecified` كما يلي، وتُطبَّق في فهرس F18 نفسه للدفاع):
   - `full`: يُستبعد إذا اختلف الأبوان المؤكدان **أو** اختلفت الأمهات المؤكدتان.
   - `paternal`: يُستبعد إذا اختلف الأبوان المؤكدان **أو** اتحدت الأمهات المؤكدتان (نفس الأم المؤكدة للطرفين).
   - `maternal`: يُستبعد إذا اختلفت الأمهات المؤكدتان **أو** اتحد الأبوان المؤكدان.
   - `unspecified`: يُستبعد فقط إذا اختلف الأبوان المؤكدان **معًا** واختلفت الأمهات المؤكدتان **معًا** (إذا كان أحد الدورين غير معروف على طرف فلا يُعتبر تعارضًا).
   - المقصود «مؤكد» هو `ParentLink.establishesBiologicalLineage` فقط، لا الروابط المؤقتة/قيد المراجعة/التبني/الكفالة.
5. **استبعادات إضافية:** `A == B`؛ وجود `ParentLink` بيولوجي مؤكد مباشر بينهما في أي اتجاه؛ وجود علاقة سلف/نسل مؤكدة بينهما في أي اتجاه (وليس المباشر فقط)؛ كونهما والدين مشاركين لطفل مؤكد واحد (co-parents)؛ وجود والد بيولوجي مؤكد مشترك بالفعل (تحسمه `SiblingRules`) فلا حاجة لجسر مكرر.
6. **الاتجاه المباشر:** يبقى سلوك الإفادة المباشرة اتجاهيًا حرفيًا كما في F13. إذا كانت إفادة أحادية `A→B` فقط يظل `B→A` `undetermined` كما اليوم؛ لا يُشتق أخ/أخت عكسي من الجسر. الإفادة الثنائية المتوافقة تظهر على الزوج المباشر كما اليوم.

## 5. قاعدة الحفاظ والأسبقية (Baseline-first)

1. يُشغَّل خط الأنابيب القائم أولًا دون أي تعديل في قواعده. إذا كانت نتيجة الأساس لأي زوج **ليست** `isComplete == true` و`undetermined` وحيدة مع `pendingClaims` فارغة، تُعاد النتيجة كما هي حرفيًا (بما فيها الأدلة الأساسية، الترتيب، العدّاد، `isComplete`، `searchIncomplete`، `composedPath`، الإفادة المباشرة).
2. كذلك إذا وُجدت أي إفادة مباشرة بين `centerId` و`targetId` في **أي اتجاه** (`claimsBetween(center,target)` أو العكس غير فارغة) تُعاد نتيجة الأساس كما هي دون استبدال أو إضافة دليل/معنى للزوج؛ يحفظ ذلك `ClaimEvidence` و`isClaimOnly` و`relationDeclaredOnlyNotice` وسلوك F13.
3. فقط إذا كانت نتيجة الأساس `undetermined` مكتملة بلا `pendingClaims` وبلا إفادة مباشرة على الزوج، تُشغَّل قاعدة F18:
   - إن وجدت معنى صحيحًا أُعيدت مع `isComplete` الخاص بحدود F18 (وإن كان البحث غير مكتمل مع وجود معنى فلا يُخفى المعنى).
   - إن لم تجد معنى وكان البحث مكتملًا تبقى `undetermined`؛ وإن بلغت حدًّا بلا معنى تُعاد `searchIncomplete`.
   - لا يُضاف أي معنى مشتق من F18 إلى زوج له معنى مثبت سابق من أي قاعدة قائمة (نسب/أخوة/مصاهرة/F7/إفادة مباشرة).
4. **المسار السريع** في `KinshipEngine.resolve` لا يُعدّل إلا إذا أثبت اختبار انحدار فاشل أولًا أن زوجًا يستحق مسار F18 يُختصر خطأً إلى `undetermined`؛ إن عُدّل فيجب ألا يمسح كل الإفادات لكل زوج في المسار الحار، ويُختبر تكافؤه مع التقييم الكامل. يُغطى حاليًا باختبار حالة حدودية.
5. **F7/Affinity:** يبقى `ComposedPathRules` حرفيًا على روابطه الحقيقية والزيجات الحالية؛ لا تُستعمل الجسور في F7 ولا في `AffinityRules` ولا يُستنتج زوج/زوجة العم من الإفادة في F18 (قيد مقصود موثق).

## 6. الدليل والترتيب والتفسير والإتاحة

1. **نوع دليل جديد** (مثل `ClaimDerivedLineageEvidence`) يحوي:
   - خطوات الصعود الحقيقية `LineageStep` من المركز إلى الطرف `A`.
   - جسر الإفادة بين شخصين حقيقيين `A⇄B` (نوع بنيوي `SiblingKind`/`full|paternal|maternal|unspecified`، معرّفات الإفادات مرتبة فريدة، بلا أسماء/عبارات).
   - خطوات الهبوط الحقيقية من `B` إلى الهدف.
   - لا `PersonId` رمزي ولا `ParentLink` مزيف ولا `toString` يحتوي أسماء/عبارات/معرفات اصطناعية.
2. **الدمج والترتيب:** يضاف النوع الجديد إلى `compareRelationEvidence` وإلى `_evidenceTypeOrder` بعد `LineagePathEvidence` وقبل أدلة المصاهرة/الإفادة المباشرة/`composedPath` حتى يبقى الدليل الحقيقي أساسيًا عند أي دمج دفاعي؛ `RelationRanker` يعطي الدليل الجديد `RelationTier.blood` (لا `declared`) ومسافة = `realAscent + 2 + realDescent` (الجسر خطوتان). `EvidenceMerger` يعامل الدليل الجديد كدليل مثبت؛ `meaning.claims` يبقى محجوزًا للإفادات المباشرة بين المركز والهدف (وفارغ هنا)، بينما `meaning.supportingClaimIds` يساوي اتحاد معرفات إفادات الجسر مرتبة فريدة. `isClaimOnly` يبقى `false`، ولا يُستخدم `relationDeclaredOnlyNotice` لهذا الدليل.
3. **الشرح:** يضيف `RelationExplainer` خطوات حقيقية للمسار وخطوة جسر واحدة بين الشخصين الحقيقيين `A` و`B` (بلا شخص رمزي). تُضاف مفاتيح ARB عربية/إنجليزية وتُولَّد بـ`flutter gen-l10n --format` فقط:
   - `relationClaimDerivedNotice`: «جزء من هذه الصلة مبني على إفادة أخوة مسجلة لم تُثبت برابط والدية.» / `Part of this relation is based on a recorded sibling declaration not confirmed by a parent link.`
   - `claimSiblingStepUnspecified`: «إفادة أخوة مسجلة بين {first} و{second} (نوع الأخوة غير محدد)» / `Recorded sibling declaration between {first} and {second} (sibling type unspecified)`
   - `claimSiblingStepFull`: «إفادة أخوة شقيقة مسجلة بين {first} و{second}» / `Recorded full-sibling declaration between {first} and {second}`
   - `claimSiblingStepPaternal`: «إفادة أخوة لأب مسجلة بين {first} و{second}» / `Recorded paternal half-sibling declaration between {first} and {second}`
   - `claimSiblingStepMaternal`: «إفادة أخوة لأم مسجلة بين {first} و{second}» / `Recorded maternal half-sibling declaration between {first} and {second}`
   - تُعرض الخطوة بصيغة إفادة مسجلة لا واقعة مثبتة، بلا `ClaimId`/`PersonId` ولا أسماء مخترعة؛ إن غاب اسم العرض يُستخدم نص محايد بلا معرّف خام. تُضاف جملة `relationClaimDerivedNotice` في `RelationshipExplanationPanel` بمفتاح ثابت `relation-explanation-claim-notice` وتُعلن في `Semantics`.
   - يجب أن ينتج `KinshipExplanationFormatter.describe` و`KinshipPathLabelFormatter` جملًا عربية/إنجليزية صحيحة للسيناريو وتُثبَّت حرفيًا في oracle؛ بعد مواءمة قالب `claimSiblingStepUnspecified` أعلاه تكون الصيغ المجمّدة:
     - `son→me` عربيًا: «أبي خالد، إفادة أخوة مسجلة بين خالد ومحمد (نوع الأخوة غير محدد)، ابنته سارة، ابنها أنا. إذن أنا ابن ابنة عمي.»
     - `son→me` إنجليزيًا: `My father خالد, Recorded sibling declaration between خالد and محمد (sibling type unspecified), his daughter سارة, her son أنا. So أنا is son of daughter of my paternal uncle.`
     - `me→son` عربيًا: «أمي سارة، أبوها محمد، إفادة أخوة مسجلة بين محمد وخالد (نوع الأخوة غير محدد)، ابنه عمر. إذن عمر ابن عم أمي.»
     - `me→son` إنجليزيًا: `My mother سارة, her father محمد, Recorded sibling declaration between محمد and خالد (sibling type unspecified), his son عمر. So عمر is son of paternal uncle of my mother.`
     - إذا غاب اسم عرض أحد طرفي الجسر أو كان فارغًا يُعاد النص المحايد `relationUndetermined` («لم تتحدد القرابة من البيانات المتاحة» / `Kinship could not be determined from the available data`) كما في الخطوات الحقيقية، دون طباعة `PersonId` أو `ClaimId` خام. لا تُغيَّر قوالب F7/F15 القائمة.
4. **المسمّى والبطاقة:** `KinshipLabelFormatter.labelForProven` يجب أن يركّب ألقاب الدليل الجديد بنفس منطق F15/F6 تمامًا (`ابن عم أمي`، `عم أمي`، `ابن ابنة عمي`...)، و`usesComposedLayout` يكون `true` للألقاب المركّبة الجديدة (سطران/32px/قصّ/Tooltip/Semantics كما F7/F15) و`false` للألقاب القصيرة. لا تُعدّل بطاقة الشجرة `148×88` ولا مفاتيحها ولا `tree_panel.dart`؛ لا شارة/إشعار جديد على وجه البطاقة (الإفصاح عبر لوحة الشرح وSemantics)، ولا تغيير في `PeopleScreen` والمنتقي والشرح.
5. **`RelationPathHighlight`:** خطوة الجسر بين شخصين حقيقيين فقط؛ لا معرّفات رمزية في `personIds` ولا حواف وهمية في `edgeIds`؛ تُضاء روابط `ParentLink` الحقيقية فقط، والاختبار يثبت عدم وجود أي معرّف غير موجود في `tree.people`.
6. **الإتاحة:** اختبارات عربية/إنجليزية RTL/LTR 320×640 وتكبير 200% وثيمين فاتح/داكن للبطاقة والمنتقي والشرح وقائمة الأفراد مع `takeException == null`؛ نصوص عربية UTF-8 حرفية؛ `Semantics` للبطاقة والشرح والإشعار؛ أسماء عربية/لاتينية/فارسية طويلة مختلطة بلا تجاوز.

## 7. الـ Oracle الملزم لسيناريو المالك (يُجمَّد قبل أي كود)

العائلة: `me`=أنا ذكر، `mom`=سارة أنثى، `mgf`=محمد ذكر، `uncle`=خالد ذكر، `son`=عمر ذكر؛ الروابط: `mom→me` أمومة، `mgf→mom` أبوة، `uncle→son` أبوة؛ الإفادة: **أحادية** `mgf→uncle` من نوع `brotherUnspecified` (بلا رابط والدية بينهما) في اختبار المالك، مع اختبارات منفصلة لثنائية الاتجاه ولأنواع `fullBrother`/`paternalBrother`/`maternalBrother`/`fullSister`/`siblingUnspecified` وغيرها.

| المركز | الهدف | الرمز المتوقع | اللفظ العربي الحرفي | اللفظ الإنجليزي الحرفي | composed layout |
|---|---|---|---|---|---|
| `son` | `uncle` | `father` | `أبي` | `My father` | لا |
| `son` | `mgf` | `paternalUncle` | `عمي` | `My paternal uncle` | لا |
| `son` | `mom` | `paternalUncleDaughter` | `ابنة عمي` | `My paternal uncle's daughter` | لا |
| `son` | `me` | `paternalDistantCousinMale` | `ابن ابنة عمي` | `son of daughter of my paternal uncle` | نعم |
| `mom` | `mgf` | `father` | `أبي` | `My father` | لا |
| `mom` | `me` | `son` | `ابني` | `My son` | لا |
| `mom` | `uncle` | `paternalUncle` | `عمي` | `My paternal uncle` | لا |
| `mom` | `son` | `paternalUncleSon` | `ابن عمي` | `My paternal uncle's son` | لا |
| `me` | `mom` | `mother` | `أمي` | `My mother` | لا |
| `me` | `mgf` | `maternalGrandfather` | `جدي لأمي` | `My maternal grandfather` | لا |
| `me` | `uncle` | `maternalGreatUncle` | `عم أمي` | `paternal uncle of my mother` | نعم |
| `me` | `son` | `maternalDistantCousinMale` | `ابن عم أمي` | `son of paternal uncle of my mother` | نعم |
| `mgf` | `mom` | `daughter` | `ابنتي` | `My daughter` | لا |
| `mgf` | `me` | `daughtersSon` | `حفيدي من ابنتي` | `My daughter's son` | لا |
| `mgf` | `uncle` | `brotherUnspecified` | `أخي` | `My brother` | لا (إفادة مباشرة `ClaimEvidence` فقط) |
| `mgf` | `son` | `brothersSon` | `ابن أخي` | `My brother's son` | لا |
| `uncle` | `son` | `son` | `ابني` | `My son` | لا |
| `uncle` | `mgf` | `undetermined` | `لم تتحدد القرابة من البيانات المتاحة` | `Kinship could not be determined from the available data` | لا (إفادة أحادية؛ يبقى الاتجاه العكسي غير محدد) |
| `uncle` | `mom` | `brothersDaughter` | `ابنة أخي` | `My brother's daughter` | لا |
| `uncle` | `me` | `siblingsDescendantMale` | `حفيد أحد إخوتي` | `My sibling's grandson` | لا |

- جميع أزواج الذات مع نفسها تبقى `undetermined`، ولا تتغير عناصر `TreeLayout` أو `FamilyTree`.
- **بيعية الاتجاهين** (اختبار منفصل): مع إفادتين متوافقتين `mgf→uncle` و`uncle→mgf` يظهر `أخي`/`أخي الشقيق` على الزوج المباشر حسب النوع، وتبقى بقية الأزواج أعلاه كما هي دون عدّاد أو معنى مكرر.
- **إفادة `fullBrother`** تعطي نفس ألقاب/رموز الأزواج غير المباشرة أعلاه، وتختلف فقط صياغة الشرح/النوع (`claimSiblingStepFull`) والزوج المباشر («أخي الشقيق»).
- **أمثلة جنس مجهول ملزمة** (عند `uncle.sex == null`): `mom→uncle` = `fatherSiblingUnspecified`، عربيًا «عمي أو عمتي»، إنجليزيًا `My father's brother or sister`، composed layout لا؛ `me→uncle` = `maternalGreatSiblingUnspecified`، عربيًا «عم أمي أو عمة أمي»، إنجليزيًا `paternal uncle of my mother or paternal aunt of my mother`، composed layout نعم؛ `me→son` = `maternalDistantCousinMale`، عربيًا «ابن عم أمي أو ابن عمة أمي»، إنجليزيًا `son of paternal uncle of my mother or son of paternal aunt of my mother`، composed layout نعم؛ `mom→son` = `paternalCousinMale`، عربيًا «ابن أحد إخوة أبي»، إنجليزيًا `My father's sibling's son`، composed layout لا. ولا يُستعار جنس من نص الإفادة (`fullSister` مع `uncle.sex == null` لا تجعل الهدف أنثى في الألقاب الثالثة).
- **أمثلة جنس وسيط/هدف مجهول**: `son→me` مع `me.sex == null` = `paternalDistantCousinUnspecified`، عربيًا «ابن ابنة عمي أو ابنة ابنة عمي»، إنجليزيًا `son of daughter of my paternal uncle or daughter of daughter of my paternal uncle`، composed layout نعم.
- **الإفادة المباشرة**: تبقى `mgf→uncle` بإفادة `brotherUnspecified` = `brotherUnspecified`/«أخي»/`My brother` بدليل `ClaimEvidence`، وبإفادة `fullBrother` = `fullBrother`/«أخي الشقيق»/`My full brother`؛ ولا تتغير ألقاب الأزواج غير المباشرة بتغيّر النوع.
- يُنشأ `test/support/f18_claim_lineage_oracle.dart` بهذه الصفوف **قبل الكود** ولا يُعدَّل بعد النجاح إلا بتغيير مواصفة موثق ومراجع.

## 8. النطاق والملفات

**مسموح بالتعديل/الإضافة:**
- `lib/domain/kinship/kinship_engine.dart` (استدعاء طبقة F18 بعد الأساس وقبل/مع F7 وفق §5).
- `lib/domain/kinship/relation_evidence.dart` (نوع الدليل الجديد والمقارن والترتيب).
- `lib/domain/kinship/relation_meaning.dart` فقط إن لزم توثيق `supportingClaimIds`/الحرس.
- ملف/ملفات جديدة نقية تحت `lib/domain/kinship/rules/` (فهرس الجسور وقاعدة المسار؛ دون تعديل أي ملف قائم في `rules/`).
- `lib/domain/kinship/resolution/relation_ranker.dart` و`relation_explainer.dart` (و`evidence_merger.dart` فقط إن لزم).
- `lib/shared/formatters/kinship_label.dart` و`kinship_lineage_phrase.dart` و`kinship_path_label.dart` و`kinship_explanation_formatter.dart` (دعم الدليل/الجسر مع الحفاظ على F15/F6/F7 حرفيًا).
- `lib/features/relationships/widgets/relationship_explanation_panel.dart` (إشعار الإفادة المشتقة/خطوة الجسر فقط).
- `lib/l10n/app_ar.arb` و`app_en.arb` والمولدتان عبر `flutter gen-l10n --format` فقط، مع تحديث نص المفتاح القائم `addSharedParentUnknownGuidance` في الملفين (بلا تعديل `shared_parent_section.dart`) ليطابق استنتاج F18 في الذاكرة بلا والد/رابط: عربيًا «لن يُضاف والد الآن. ستُسجَّل الإفادة في الاتجاهين، وقد تُستنتج بعض علاقات الأقارب في الذاكرة من الإفادة دون إنشاء والد أو رابط والدية. لإظهار بقية الصلات أضف الوالد الناقص لـ{subject} وللطرف الآخر لاحقًا أو أعد إضافة الأخوة نفسها.» وإنجليزيًا `No parent will be added now. A declaration will be recorded in both directions, and some relations may be inferred in memory from the declaration without creating a parent or a parent link. To show the remaining relations, add the missing parent for {subject} and for the other party later, or re-add the same sibling relation.` ويُحدَّث تأكيده في `test/app/l10n_test.dart`.
- اختبارات جديدة/محدثة بقصد، `test/support/f18_claim_lineage_oracle.dart`، `docs/decisions/0037-claim-derived-sibling-lineage-inference.md` (إضافة قسم التنفيذ لاحقًا)، `docs/FileMap.md` عند إضافة ملفات، `Plan.md`.

**محمي (يُفحص بـ`git diff --name-only`):** `pubspec.yaml`، `pubspec.lock`، `android/`، `qa/`، `docs/Nasab*.md`، `assets/`، `lib/data/`، `lib/application/` (بما فيه `relation_explanation.dart`؛ لا حاجة لتعديله بنموذج الجسر)، `lib/core/`، `lib/platform/`، `lib/app/`، `lib/domain/family/`، `lib/domain/validation/`، `lib/domain/layout/`، `lib/domain/kinship/relation_code.dart`، `search_limits.dart`، `lineage_rules.dart`، `lineage_path_rules.dart`، `affinity_rules.dart`، `composed_path_rules.dart`، `rules/claim_rules.dart`، `rules/sibling_rules.dart`، `rules/sibling_constraint_index.dart`، بقية `lib/features/` (عدا `relationship_explanation_panel.dart`)، `lib/shared/` عدا `lib/shared/formatters/` المذكورة، `test/architecture/`، `test/support/qa_*.dart`، `qa/`، `docs/decisions/0001…0036`، `AGENTS.md`، `README.md`، `.gitattributes`، و`test/support/f15_mixed_collateral_oracle.dart` وكل oracle قائم. لا اعتماديات جديدة ولا سجلات/تحليلات/بيانات حقيقية/تغيير مخطط أو تخزين أو نسخ احتياطي.

## 9. الكاش والحدود والأداء

1. يُبنى فهرس الجسور مرة واحدة لكل **هوية كائن `FamilyTree`** عبر `Expando` ثابت (لا بـ`treeId` ولا على القرص ولا لكل محرك)؛ يُختبر `identical` عبر محركين لنفس الشجرة و`isNot(identical)` لشجرة جديدة ولو بنفس `treeId`، وإبطاله بعد كل تعديل/سحب/دمج/استرجاع/استبدال.
2. تُطبق `KinshipSearchLimits` نفسها على بحث F18: الجسر يستهلك خطوتي صعود/هبوط في `maxGenerations`، والعقد/الجسور ضمن `maxVisitedNodes`، والمسارات ضمن `maxCandidatePaths`؛ عند بلوغ أي حد: `searchIncomplete` عند غياب معنى مثبت، و`isComplete=false` إن وجد معنى؛ لا يُحوَّل زوج أساسه محسوم إلى غير مكتمل.
3. ترتيب الجسور والخطوات والمسارات حتمي كليًا لا يتأثر بترتيب `people`/`parentLinks`/`unions`/`claims`؛ اختبار عكس كل القوائم.
4. اختبار أداء: 2000 شخص و3000 إفادة (بما فيها أزواج متوافقة/مكررة وأبناء وأحفاد وفروع) مع إثبات بناء الفهرس مرة واحدة وزمن بناء <20 ثانية واستدعاء كامل <5 ثوانٍ على بيئة التطوير (قياس مسجل)، واختبار نجم إفادات كثيف تحت حدود مخفضة يعيد غير مكتمل بلا انفجار؛ لا يُدّعى أداء جهاز (P01/P02 تبقى BLOCKED).

## 10. الاختبارات وتغيير الاختبارات القائمة

1. **قبل الإنتاج:** يلتزم oracle F18 واختبارات الانحدار الفاشلة أولًا (تُسجَّل أوامر/مخرجات/أسماء الاختبارات/Expected-Value وSHA الالتزام الأحمر)، ثم يُنفَّذ الكود. لا تُعدَّل صفوف oracle بعد الأخضر.
2. اختبارات نواة جديدة تشمل:
   - سيناريو المالك أعلاه (أحادي الاتجاه) بكل الأزواج العشرين، ثم ثنائي الاتجاه و`fullBrother` وأنواع الإفادات الاثني عشر (`full/paternal/maternal × Brother/Sister/SiblingUnspecified` + `brother/sister/siblingUnspecified`) × الحالات `declared`/`verified`/`needsConfirmation` (مؤثرة) و`underReview` (مستبعدة) × المصدرين `userEntered`/`imported`.
   - التعارض: `full` مع اختلاف أب/أم مؤكدين، `paternal` مع اختلاف الأب أو اتحاد الأم، `maternal` مع اختلاف الأم أو اتحاد الأب، `unspecified` مع اختلاف الأبوين والأمهات المؤكدين معًا (رغم أن `ClaimRules` لا يرفعها `underReview`)، التعارض بين الأنواع المحددة، توافق `full/paternal/maternal` مع `unspecified`، والزواج/الاتجاهات.
   - الاستبعادات: الذات، الأصل-الفرع المباشر وغير المباشر، الوالدان المشاركان لطفل، الأخوة المؤكدة بنيويًا (لا دليل مكرر)، الإفادة المباشرة في أي اتجاه، `underReview`، الإفادة الأحادية العكسية.
   - عدم الأثر: مساواة كامل حقول `FamilyTree` قبل/بعد (`id/name/ownerId/people/parentLinks/unions/claims` بمعرّفاتها ومصادرها وحالاتها/duplicateSuspicions/mergeRecords)، `TreeLayout.compute` و`PerspectiveComputer` قبل/بعد، غياب أي معرّف رمزي من الأشجار/التخطيط/الواجهة، وعدم تغير `additionalRelationCount`/`evidenceCount` للأزواج القائمة.
   - الحتمية والعزل والكاش والحدود (بما فيها بلوغ `maxGenerations`/`maxVisitedNodes`/`maxCandidatePaths` وحدود دقيقة قبل/عند/بعد، والمسار السريع، و`searchIncomplete` لا `undetermined`).
   - اختبار تكامل عبر `AddPersonSession`/`AddRelativeSession.confirmSibling` لإنشاء إفادة أحادية فعلية ثم الاستنتاج من طرف ثالث دون تغيير الشجرة/الحالة.
   - اختبارات مصرّحة للشكل `(1,1)` المباشر على القاعدة/الفهرس النقيين (لا عبر المحرك؛ §3.5)، ولدقة تصنيف/تسمية تطابق مسارات حقيقية مكافئة لكل الأشكال (صعود/هبوط 1..4، جنس معروف/مجهول، `tree == null`). وتُختبر مصفوفة حالات الإفادة الاثنتي عشرة × `declared`/`verified`/`needsConfirmation`/`underReview` × المصدرين × الاتجاهين/الثنائي عبر دالة الدمج النقية `mergedBridge`، إضافة إلى اختبارات المحرك لـ`declared`/`needsConfirmation`/`underReview` (سحب الدليل بعد التصديق يعطي `needsConfirmation`).
3. اختبارات المنسّقات/الواجهة: `test/support/f18_claim_lineage_oracle.dart` literal ar/en لكل الصفوف والأجناس المجهولة وجملتي الشرح المجمّدتين، `usesComposedLayout` لكل صف، بطاقة الشجرة والمنتقي والشرح وقائمة الأفراد، `RelationExplanationPanel` والإشعار في `Semantics`، `RelationPathHighlight` لشخصيات حقيقية فقط، 320×640/200% عربي/إنجليزي RTL/LTR ثيمين، وأسماء مختلطة؛ `l10n_test.dart` يؤكد النصوص الخمسة الجديدة حرفيًا ونص `addSharedParentUnknownGuidance` المحدّث حرفيًا، ويرفض أي قيمة ARB (غير مفاتيح `@`) مؤلفة من `?`/`؟` ومسافات فقط أو الحاوية على U+FFFD (تلافي عيب F17).
4. **تحديث مقصود إلزامي:** `test/application/family/shared_parent_claims_test.dart:743-771` («claims alone never derive third-party relations (K05/K06/B01)») يجب قلبه/تحديثه ليثبت الآن ظهور `maternalAunt` («خالتي») و`sistersSon` («ابن أختي») من إفادة أخت لأم معلنة بلا أم مشتركة، **مع إبقاء تأكيدات عدم اختلاق أي `ParentLink`/`Person`/`Union` أو تغيير حالة الإفادة حرفيًا**، وإضافة حالة سلبية `underReview`/متعارضة لا تشتق طرفًا ثالثًا. تُسجَّل «قائمة تغييرات الاختبارات» (ملف/تأكيد قديم/جديد/سبب) ويراجعها مراجع مستقل؛ يمنع `skip` أو حذف/تليين التأكيدات أو استبدال الألقاب الحرفية بـ`isNotEmpty`.
   - **تبقى حرفية دون تغيير:** `sibling_constraint_index_test.dart:562-599` (إفادة `fullSister` متعارضة مع أبين مختلفين تبقى `underReview`/بلا أخوة)، `claim_kinship_test.dart:442-494` (الأخوة غير متعدية ولا جسر بين أطراف إفادتين مختلفتين)، `claim_kinship_test.dart:61-248`، `f13_owner_scenario_test.dart:606-664` (إفادة مباشرة تبقى `ClaimEvidence`)، `sibling_claim_refinement_test.dart`، `f7_composed_path_test.dart`، `tree_layout_claims_test.dart`، `f15_mixed_collateral_oracle.dart` واختبارات F15/F6/F7/F14/F17.
5. **التحقق النهائي (Windows 11، Flutter 3.50.2/Dart 3.14.2 بعد التحقق الفعلي قبل البدء):** `git status --short --branch`، `git rev-parse HEAD == git ls-remote origin refs/heads/main`، `gh repo view Samor123/nasab --json url,visibility,defaultBranchRef`، `flutter --version`، `dart --version`، ثم `flutter pub get --enforce-lockfile`، `flutter gen-l10n --format`، `dart format --output=none --set-exit-if-changed lib test`، `flutter analyze --no-pub`، `flutter test --no-pub test/architecture/import_boundaries_test.dart test/app/l10n_test.dart`، الاختبارات الموجهة، `flutter test --no-pub --concurrency=1` الكامل، `flutter build apk --debug --no-pub`، `git diff --check`، فحص `git diff --name-only` للمحمي وبصمتي `assets/icon.jpg` = `1853C92602794A77205A0CA88E0BEC182160DE6A92631958165B80DB0E2A942F` و`qa/family.json` = `7CCC331ECC6A181B37761A9305093A16E75DB99888AE1F10BAB7F25FC1EE7064`، والتحقق من نسخة نظيفة مستنسخة من `origin/main` (W03: pub get enforce-lockfile، تنسيق، تحليل، اختبارات كاملة، APK debug، حالة Git نظيفة). **P01/P02/TalkBack فقط تبقى BLOCKED لغياب جهاز؛ W03 ليست مرتبطة بجهاز.**
6. **GitHub:** كل تغيير منطقي محفوظ يُلتزم برسالة تبدأ `F18:` ويُدفع فورًا إلى `origin/main` مع التحقق من `HEAD == git ls-remote origin refs/heads/main`؛ لا `git add .`/`-A`؛ فشل الدفع يوقف البند. يُحدَّث `Plan.md` وسجل المحاولة و`0037` (قسم التنفيذ) في النهاية.

## 10.1 سجل جولة تأكيد ما قبل الكود (2026-12-31)

- الالتزام المراجع: `6c5bc532646e03d3d5bad2d6d2959349305ad103` (`F18: start claim-derived sibling lineage inference`) على `main` المطابق لـ`origin/main`، ومساحة العمل نظيفة. المراجعون الثلاثة قراءة فقط ولم يعدّلوا أي ملف ولم يشغّلوا اختبارات أو مولّدات.
- المراجعة (أ) مجال/قرابة/إفادات/أدلة/تصنيف: الحكم `BLOCKED` بملاحظة MAJOR واحدة (تعارض قالب `claimSiblingStepUnspecified` الحرفي مع مثال جملة الشرح في §6.3) وست ملاحظات ثانوية؛ أكدت اتساق نموذج الجسر وPolicy B والتصنيف وBaseline-first وعروض oracle وتحديث اختبار F13.
- المراجعة (ب) معمارية/نطاق/كاش/أداء/حدود استيراد/خصوصية/GitHub: الحكم `PASS` بلا موانع؛ أكدت كفاية النطاق وعدم الحاجة لتعديل `relation_explanation.dart` المحمي وضرورة حصر الخطوة الجسر بلا معرّفات/حواف وهمية وتوليد الملفات الثلاثة عبر المولّد.
- المراجعة (ج) منتج/تسميات عربية/إتاحة/اختبارات/عملية: الحكم `BLOCKED` بمانع واحد (BLOCKER: تعارض القالب مع المثال) وملاحظتان MAJOR (نقص النصوص الإنجليزية الحرفية لحالات الجنس المجهول وجملتي الشرح؛ ونص `addSharedParentUnknownGuidance` القائم صار مضللًا بعد F18).
- قرارات الإغلاق قبل أي كود: (١) أُبقي قالب `claimSiblingStepUnspecified` الحرفي في §6.3 كما هو وأُضيفت «(نوع الأخوة غير محدد)» / `(sibling type unspecified)` إلى جملتي الشرح المجمّدتين في §6.3 و§7. (٢) أُضيفت النصوص الإنجليزية الحرفية لحالات الجنس المجهول الخمس وجملتي الشرح في §6.3/§7. (٣) أُلزم تحديث `addSharedParentUnknownGuidance` في ARB باللغتين بالنصوص المثبتة في §8 دون مسّ `shared_parent_section.dart` واختبارها في `l10n_test.dart`. (٤) حُدِّد النص المحايد عند غياب اسم عرض طرف الجسر (`relationUndetermined` بلا `PersonId`/`ClaimId` خام). (٥) صُرِّح أن اختبار الشكل `(1,1)` يكون على القاعدة/الفهرس النقيين لا عبر المحرك. (٦) أُضيفت مصفوفة `verified` كاختبار دالة دمج نقية (`mergedBridge`) مع توضيح استبعاد `verified` البنيوي عبر §4.5. (٧) أُضيف شرط المسار البسيط بلا تكرار وتوجيه `A/B` الصريح في §3.3. (٨) عُدِّلت صياغة تطابق مصفوفة التعارض لتبين التشديد في `unspecified`. أُغلقت بذلك كل الملاحظات، والبوابة مغلقة لصالح بدء الكود.

## 11. بوابة المراجعة العدائية المستقلة

1. **مراجعة ما قبل الكود (أُنجزت لهذا البند بتاريخ 2026-12-31):** ثلاثة مراجعين مستقلين قراءة فقط: (أ) مجال/قرابة/إفادات/أدلة وتصنيف، (ب) معمارية/نطاق/كاش/أداء/حدود استيراد/خصوصية/GitHub، (ج) منتج/تسميات عربية/إتاحة/اختبارات/عملية. راجعوا مسودة البند وثبتوا الثغرات وأُدمجت في هذا السجل: فصل طبقة F18 عن `LineagePathRules`/`ClaimRules`، جسر شخصين بلا `PersonId` رمزي ولا ربط بوالد مؤكد، Baseline-first وحصر الإفادة المباشرة، مصفوفة التعارض/التوحيد الكاملة، oracle العشرين صفًا ونصوص ARB، تحديث اختبار F13 المقصود، نطاق الأدلة/المنسّقات/الشرح/التمييز، تصحيح W03، وإصلاح قاعدة اختيار الصف المؤجل.
2. **قبل أي كود في محادثة F18:** يُراجع نص `Plan.md`/`0037` الملتزم والمدفوع (أو نسخة العمل النهائية قبل الالتزام) بواسطة جولة تأكيد مستقلة قراءة فقط بنفس التخصصات الثلاثة للتأكد من إغلاق كل BLOCKER/MAJOR، وتُسجَّل أسماء الأدوار والتواريخ وبصمة الالتزام والملاحظات وقرارات الإغلاق في `0037` و`Plan.md`. لا يبدأ الكود قبل إغلاق البوابة.
3. **بعد التنفيذ وقبل إعلان الاكتمال:** مراجعة عدائية ثانية مستقلة للفرق الكامل (`git diff` + قائمة تغييرات الاختبارات + الأدلة الحمراء/الخضراء + فحص المحمي)؛ تُصلح كل الملاحظات وتُعاد المراجعة بعد الإصلاح؛ لا يملك المنفّذ اعتماد إكماله بنفسه. المراجعون لا يعدّلون أي ملف (كاتب واحد)، وكل الوكلاء والمراجعات ضمن محادثة F18 الواحدة ولا تفتح أي صف آخر.

## 12. البدائل المرفوضة، التراجع، ومقترحات تعديل المحمي

- **رفض استنتاج داخل `LineagePathRules`/`ClaimRules`/`SiblingRules`:** يسبب تثبيتًا ذاتيًا للإفادة وتغيير حالاتها ويكسر F13/F15.
- **رفض عقدة والد رمزية أو `PersonId` اصطناعي/`Person` وهمي:** يلوث الشجرة والتخطيط/التظليل ويخالف عدم اختلاق الأشخاص.
- **رفض نموذج خانات الأب/الأم DSU المفتوح في F18:** يوسّع النطاق إلى هويات والدين رمزية وربط بوالد مؤكد وتعدية/types وتعدد أدلة، ويكفي جسر الزوج الواحد لسيناريو المالك وأهداف F18 مع قيود موثقة؛ يبقى تطويره لبند مستقل إن طُلب.
- **رفض إفادات العمومة/الخؤولة وحدها في F18:** مؤجلة لبند مستقل؛ لا تُختلق أخوة بلا إفادة أخوة صريحة.
- **رفض تغيير القاموس إلى «ابن بنت عمي»:** يخالف اتساق `ابنة`/F15؛ إن أراد المالك لهجة مختلفة فهي مراجعة قاموس مستقلة.
- **التراجع:** إزالة استدعاء قاعدة F18 من `KinshipEngine` ونوع الدليل والإشعار والمفاتيح يعيد السلوك السابق دون أي ترحيل أو تغيير مخزن/مخطط؛ الفهرس الرمزي في الذاكرة فقط.
- **مقترحات تعديل محمية (لا تُطبَّق هنا):** `0021` §٤ توضيح أن الإفادة لا تخلق أشخاصًا/روابط لكنها قد تُستعمل كقيد استنتاج مؤقت في الذاكرة وفق 0037؛ `0033` §٢.٤ و`0035` §ج.5/§هـ توضيح الاستثناء المحصور (استنتاج مسار لطرف ثالث من إفادة أخوة معلنة في `KinshipEngine` فقط، بلا روابط/إفادات/حالات مخزنة)؛ `0006`/`0021` إبقاء حالات الإفادات دون تغيير.

## التنفيذ والتحقق (يُستكمل في محادثة F18)

- لم يبدأ التنفيذ بعد؛ هذا السجل مواصفة ملزمة فقط.
