# 0003 • محرك القرابة: النسب المباشر والإخوة والاتجاه العكسي

- التاريخ: 2026-12-27 (ضمن N08)
- الحالة: معتمد

## السياق

يحتاج N08 إلى أول طبقة استنتاج قرابة في `lib/domain/kinship/` وفق `docs/Architecture.md`: Dart خالص بلا Flutter أو إضافات أو تخزين، يقرأ شجرة `FamilyTree` محلية المعرّفات ويعيد معنى ثابتًا مع دليل الروابط التي أثبتته. المطلوب تغطية القرابة المباشرة (أب/أم وابن/ابنة) والإخوة والاتجاه العكسي عند تغيير المركز، مع K01 (ثبات النتيجة عند تبديل ترتيب الإدخال وعدم استنتاج زواج من الوالدية) وK03 (عدم تخمين جنس مجهول أو نوع أخوّة، وعدم تأثير إضافة أم واحدة على الطرف الآخر)، والتمييز بين الشقيق والأخوّة العامة والحالات النصفية عندما تثبتها الروابط.

## القرار

1. **عقد محرك صريح** في `lib/domain/kinship/kinship_engine.dart`: `KinshipEngine(tree)` يحل زوجًا محليًا `resolve(centerId:, targetId:)` إلى `KinshipResolution` غير قابلة للتعديل، تحمل المركز والهدف وقائمة `meanings` غير فارغة. في هذه المرحلة تحمل القائمة معنى واحدًا مثبتًا أو `RelationCode.undetermined` وحده. `RelationMeaning.proven` يشترط دليلًا ويرفض `undetermined`، و`RelationMeaning.undetermined()` بلا دليل. المعرّف غير الموجود في الشجرة يُرفض بـ`ArgumentError`، والمركز مع نفسه يعيد `undetermined`. هذا يترك N09–N12 توسّع القائمة بعدة معانٍ مرتبة دون كسر العقد.
2. **رموز معانٍ ثابتة** في `lib/domain/kinship/relation_code.dart`: القيمة النصية `code` هي معرّف العقد (مثل `full_brother` و`brother_unspecified` و`undetermined`) مستقلة عن أي صياغة عربية أو إنجليزية. يضم التعداد رموز `qa/contract.json` الثمانية عشر كلها إضافة إلى `child_unspecified` و`paternal_brother`/`paternal_sister` و`maternal_brother`/`maternal_sister` و`full_sibling_unspecified`/`paternal_sibling_unspecified`/`maternal_sibling_unspecified` و`sister_unspecified`؛ التعداد المغلق يمنع انزياح المفردات بين الطبقات، واختبار `relation_code_test.dart` يتحقق من تغطية رموز العقد.
3. **دليل قابل للفحص** في `lib/domain/kinship/relation_evidence.dart`: `DirectLineageEvidence` يحمل رابط `ParentLink` المؤكد واتجاهه من المركز، و`SiblingEvidence` يحمل نوع الإخوّة (`full`/`paternal`/`maternal`/`unspecified`) وقائمة الآباء المشتركين وكل روابط الوالدية البيولوجية المؤكدة للطرفين مرتبة بالدور (الأب ثم الأم) ثم بمعرّف الوالد. ترتيب الأدلة يجعل النتيجة متساوية مهما اختلف ترتيب إدخال الأشخاص أو الروابط. لا يُخزَّن أي لقب عربي داخل المجال.
4. **النسب المباشر** في `lib/domain/kinship/rules/lineage_rules.dart`: لا يُستخدم إلا الرابط الذي يحقق `establishesBiologicalLineage` (بيولوجي ومؤكد). دور الرابط يحدد `father`/`mother`، وجنس الهدف الصريح يحدد `son`/`daughter`، وغيابه يعطي `child_unspecified` بلا استنتاج من الاسم. روابط التبني والكفالة والمؤقتة وقيد المراجعة لا تنشئ نسبًا ولا أبوة/بنوة.
5. **الإخوة** في `lib/domain/kinship/rules/sibling_rules.dart`: يكفي والد بيولوجي مؤكد مشترك لإثبات أخوّة عامة. تكون الأخوّة `full` فقط عند اشتراك الأب والأم المؤكدين، و`paternal` عند اشتراك الأب مع أمين مؤكدين مختلفين، و`maternal` عند اشتراك الأم مع أبوين مؤكدين مختلفين. إذا غاب الوالد الآخر عند أحد الطرفين أو لم يكفِ الدليل لنفي الشقيق أو تحديد النصفية بقيت الحالة `unspecified`. لا تُستنتج الأخوّة تعديًا، ولا يحدد جنس المركز النتيجة؛ جنس الهدف الصريح وحده يختار `full_brother`/`full_sister` أو `paternal_brother`/`paternal_sister` أو `maternal_brother`/`maternal_sister` أو `brother_unspecified`/`sister_unspecified`. عند غياب جنس الهدف يبقى نوع الأخوّة محفوظًا في الرمز: `full_sibling_unspecified` أو `paternal_sibling_unspecified` أو `maternal_sibling_unspecified`، ويكون `sibling_unspecified` وحده عندما يكون نوع الأخوّة نفسه غير محدد بعد.
6. **الاتجاه العكسي والعزلة**: المحرك يُستدعى من منظور المركز في كل مرة، فينتج الأب/الأم عند مركز الطفل والابن/الابنة/الطفل عند مركز الوالد، والإخوة بالرمز الموافق لجنس الهدف. لا يقرأ المحرك إلا شجرة البناء نفسها؛ تكرار `p1` بين الأشجار لا ينقل نتيجة أو رابطًا. لا تُشتق زيجة من اشتراك الوالدين في الأبناء؛ الأزواج والمصاهرة في N10.

## البدائل المرفوضة

- **جمع كل روابط الوالدية كنسب**: يخلط التبني والكفالة والروابط المؤقتة وقيد المراجعة بالنسب البيولوجي ويكسر K03/K09؛ استُبعد بـ`establishesBiologicalLineage`.
- **استنتاج الجنس أو نوع الأخوّة من الاسم أو من والد واحد مشترك**: يخالف K03 ومراجعة التصميم؛ يبقى الرمز عامًا والدليل يوضح سبب عدم الجزم.
- **اعتبار الأخوّة علاقة متعدية أو استنتاج زواج من الأبناء**: يخالف B01 وK01؛ لا يوجد انتقال عبر الأشقاء ولا أي مسار زيجة في هذه المرحلة.
- **إعادة استخدام `RelationMeaning(code, evidence?)` بحرية**: يسمح بمعنى مثبت بلا دليل أو `undetermined` بدليل؛ استُبدل بالبانيين `proven` و`undetermined`.
- **تخزين عبارة عربية أو نتيجة نهائية في النموذج**: يخلط المجال بالعرض ويجعل النتيجة تابعة للغة؛ الرموز والأدلة فقط، والعرض في N13.

## الأثر

- طبقة `domain` تبقى Dart خالصة ويمر فحص حدود الاستيراد؛ الملفات الجديدة تحت `lib/domain/kinship/` و`lib/domain/kinship/rules/` فقط.
- اختبارات N08 في `test/domain/kinship/`: `kinship_engine_test.dart` (K01 وK03 والعزلة والحدود)، و`lineage_rules_test.dart`، و`sibling_rules_test.dart` (التصنيف الكامل وB01 وروابط غير النسب)، و`relation_code_test.dart`.
- حُذف `.gitkeep` من `lib/domain/kinship/rules/` و`test/domain/kinship/` بعد أول ملف متتبع، وبقي `lib/domain/kinship/resolution/.gitkeep` لأن مجلد التسوية لم يُملأ بعد.
- لا تغيير في `pubspec.yaml` أو `pubspec.lock` أو `qa/` أو الوثائق المرجعية أو `android/` أو `lib/main.dart`.
- K01 في `qa/checklist.json` يمتد إلى N12؛ يثبت N08 توقعات `base` الخاصة بالنسب المباشر والإخوة الستة وثبات كل الأزواج الـ64 عند إعادة الترتيب، وتبقى توقعات العمومة والجد والزواج لبنودها اللاحقة.

## التراجع

إزالة `lib/domain/kinship/kinship_engine.dart` و`relation_code.dart` و`relation_evidence.dart` و`relation_meaning.dart` و`rules/lineage_rules.dart` و`rules/sibling_rules.dart`، واختبارات `test/domain/kinship/` الأربعة، وهذا السجل، ثم إعادة `.gitkeep` إلى `lib/domain/kinship/rules/` و`test/domain/kinship/` وتحديث صف N08 في `Plan.md`. لا توجد آثار على بيانات أو حزم.
