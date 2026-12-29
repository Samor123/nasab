# 0029 • F6: تسمية الأحفاد حسب عمق الجيل

- التاريخ: 2026-12-29
- الحالة: معتمد (يكمل القرار 0022 المعتمد)

## السياق

أبلغ المالك أن المركز إذا كان الجد الأكبر ظهر هو وابنه وابن ابنه باللقب نفسه «حفيدي من الجيل الثالث». السبب أن `_classifyDescendant` في `lib/domain/kinship/rules/lineage_path_rules.dart` يصنّف كل من يبعد ثلاثة أجيال أو أكثر بالرمز `greatGrandson` أو `greatGranddaughter` أو `greatGrandchildUnspecified`، ثم يعرض القاموس لفظًا واحدًا لهذا الرمز. وينطبق الأمر نفسه على الأسلاف الذين يبعدون أكثر من ثلاثة أجيال في `_classifyAncestor`.

## القرار

1. **لا تتغير رموز القرابة ولا عدّادات الصلات**: يبقى `greatGrandson` وأخواه رمزًا جامعًا لبعد ثلاثة أجيال فأكثر، وكذلك رموز الجد الأكبر للأسلاف الأبعد، حفاظًا على عقد المحرك وترتيب الرتب والاختبارات القائمة.
2. **العمق من الدليل**: يقرأ `KinshipLabelFormatter.labelForProven` عمق المسار من `LineagePathEvidence.descentLength` أو `ascentLength`، ويعيد تسمية دقيقة على البطاقة والشرح:
   - الدرجة الثالثة (بعد ثلاثة أجيال) وفق القرار 0022 المعتمد: «ابن حفيدي» و«ابنة حفيدي» و«ابن حفيدي أو ابنة حفيدي».
   - الدرجات الرابعة فأكثر تُركَّب بإضافة طبقة ابن/ابنة لكل جيل إضافي، مثل «ابن ابن حفيدي» أو «ابن ابنة حفيدي» أو «ابنة ابن ابنة حفيدي»، والاتجاه العربي يستعمل الصيغ النحوية الموجودة (`pathFatherOf`/`pathFatherGenitiveOf`/`pathMotherOf`/`pathSonOf`/`pathDaughterOf`/`pathChildOfUnspecified`) لتجنب أخطاء الإضافة.
   - الأسلاف فوق الدرجة الثالثة تُركَّب بالمثل: «أبو جدي الأكبر لأبي» ثم «أبو أبي جدي الأكبر لأبي»، وتُستعمل صيغة المجرور عند تركيب «أبو» داخل «أبو».
3. **جنس الروابط من الشجرة**: تمرر الشاشات الشجرة إلى المنسّق (`formatResolution(..., tree: tree)` و`labelForMeaning(..., tree: ...)`) ليُقرأ جنس الأشخاص الوسيطين، فيظهر «ابن ابنة حفيدي» بدل «ابن ابن حفيدي» عند المرور عبر أنثى. عند غياب الشجرة يبقى تمييز العمق صحيحًا بالصيغة العامة للفرع، وعند جهل الجنس تظهر الصيغة الصريحة «ابن أو ابنة».
4. **تطابق البطاقة والشرح**: يستعمل `KinshipExplanationFormatter.describe` الدالة نفسها (`labelForProven` مع الشجرة) في جملة «إذن ...»، فلا تختلف تسمية الشرح عن تسمية البطاقة.
5. **تحديث اللفظ القديم**: استُبدل «حفيدي من الجيل الثالث» في `app_ar.arb` بالألفاظ الثلاثة المعتمدة في 0022، وأُعيد توليد ملفات `app_localizations*.dart` بـ`flutter gen-l10n --format`.

## البدائل المرفوضة

- **إضافة رمز جديد لكل جيل**: يضخّم عقد `RelationCode` بلا حد أعلى ويغيّر ترتيب الرتب.
- **إبقاء «حفيدي من الجيل الثالث» للجميع**: يخالف الوقائع ويعارض القرار 0022 المعتمد.
- **إظهار رقم الجيل فقط**: يبقي الالتباس في عدّ الأجيال ولا يفي بوصف القرار 0022 بالصياغة التركيبية.
- **تركيب الألقاب دون جنس الروابط**: قد يقول «ابن ابن حفيدي» عن فرع أنثوي؛ لذلك تمرر الشاشات الشجرة.

## الأثر

- `lib/shared/formatters/kinship_label.dart`: `labelForProven` وتوليد تسمية العمق للمهبط والمصعد، وإضافة `tree` الاختيارية إلى `labelForMeaning` و`formatResolution`.
- `lib/shared/formatters/kinship_explanation_formatter.dart`: استخدام التسمية نفسها في جملة الشرح.
- `lib/features/tree/view/tree_screen.dart` و`lib/features/people/view/people_screen.dart` و`lib/features/relationships/widgets/relationship_explanation_panel.dart`: تمرير الشجرة إلى المنسّق.
- `lib/l10n/app_ar.arb` والملفات المولدة: لفظ «ابن حفيدي/ابنة حفيدي» بدل «حفيدي من الجيل الثالث».
- `test/shared/formatters/kinship_generation_depth_test.dart`: اختبار انحدار F6 والحالات المشابهة؛ وتحديث توقع `greatGrandson` في `test/shared/formatters/kinship_label_test.dart` وفق 0022.
- لا تغيير في `lib/domain/kinship/relation_code.dart` ولا نتائج القرابة ولا `pubspec.yaml` أو `pubspec.lock` أو `android/` أو `qa/` أو الوثائق المرجعية أو `assets/icon.png` أو `qa/family.json`.
