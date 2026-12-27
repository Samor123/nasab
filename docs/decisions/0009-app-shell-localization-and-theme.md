# 0009 • هيكل التطبيق وتعدد اللغات والمظهر والخط

- التاريخ: 2026-12-27 (ضمن N14)
- الحالة: معتمد

## السياق

كان المشروع حتى N13 يملك طبقة مجال وقرابة وقاموس عرض عربي/إنجليزي في `lib/l10n/` و`lib/shared/formatters/`، بينما بقي `lib/main.dart` واختبار `test/widget_test.dart` على قالب العداد الافتراضي. يتطلب N14 هيكل واجهة عربيًا وإنجليزيًا ووضعًا ليليًا، واختبارات لاتجاه النص والتنقل والخط على شاشة ضيقة. تنص قرارات `docs/Nasab-Audit.md` على أربعة أقسام مقترحة هي الشجرة والأفراد وأشجاري والإعدادات، وعدم إظهار تبويب ذكريات فارغ، وأن تكون الهوية زمردية ذهبية عاجية مع خط عربي وإنجليزي وتكبير خط.

## القرار

1. **نقطة تشغيل ونطاق طبقات**:
   - `lib/main.dart` يستدعي `bootstrap()` فقط. `lib/app/bootstrap.dart` يشغّل `NasabApp`.
   - `lib/app/nasab_app.dart` يملك `MaterialApp`: مفوّضا الترجمة من `AppLocalizations`، واللغتان `ar` و`en`، والموضوعان `AppTheme.light` و`AppTheme.dark`، و`themeMode`، و`locale` (قيمة `null` تعني اتباع لغة الجهاز)، و`onGenerateTitle` مترجم.
   - لغة الجهاز غير المدعومة تسقط إلى أول لغة مدعومة وهي العربية وفق `supportedLocales` المولدة. لا تُضاف حزمة توجيه أو إدارة حالة في N14.

2. **تفضيلات الجلسة** في `lib/app/app_preferences.dart`:
   - `AppPreferences` قيمة ثابتة (`AppLanguage.system/arabic/english` و`ThemeMode.system/light/dark`) و`AppPreferencesController` يرث `ChangeNotifier` ويخطر مرة واحدة فقط عند التغيير الفعلي.
   - تغيير اللغة أو المظهر من شاشة الإعدادات يُطبَّق فورًا على `MaterialApp` فينعكس اتجاه النص وتُحدَّث كل المسميات دون إعادة إنشاء هيكل الأقسام.
   - الحفظ الدائم خارج نطاق N14؛ تُثبَّت التفضيلات في بنود التخزين المحلي (N24–N28) دون تغيير واجهة `AppPreferencesController`.

3. **التنقل** في `lib/app/app_destination.dart` و`lib/app/routing/app_router.dart` و`lib/app/app_shell.dart`:
   - `AppDestination` بأربع قيم مرتبة: `tree` ثم `people` ثم `trees` ثم `settings`؛ لا يوجد قسم ذكريات.
   - `AppRouter.buildPage` يعيد `SectionPlaceholder` للأقسام الثلاثة الأولى و`SettingsPage` للإعدادات. تستبدل البنود اللاحقة (N15–N23) الصفحات البديلة دون تغيير عقد التنقل.
   - `AppShell` يحتفظ بقسمه المحدد في حالته ويعرض الأقسام داخل `IndexedStack` للحفاظ على حالة كل قسم، مع `AppBar` يحمل اسم التطبيق و`NavigationBar` بأربعة أهداف لكل منها أيقونتان (عادية ومحددة) ونص محلي.

4. **المظهر والخط** في `lib/app/theme/app_colors.dart` و`lib/app/theme/app_theme.dart` و`pubspec.yaml`:
   - ألوان الهوية مشتقة من أيقونة المالك: الزمردي الداكن `#014242`، الزمردي `#187A4D`، النعناعي `#A6E2B2`، الذهبي `#F2C230`، الحبري `#102625`، والعاجي `#FDF3DC` مع سطوح نهارية عاجية وليلية داكنة.
   - الموضوعان Material 3 من `ColorScheme.fromSeed` مع تجاوز أدوار رئيسية لضمان تباين WCAG AA (٤٫٥:١ على الأقل) في أزواج النص الأساسية، واختبار آلي يحسب نسبة التباين لكل موضوع.
   - خط Tajawal (Regular 400 وMedium 500 وBold 700) من مستودع Google Fonts الرسمي بترخيص SIL Open Font License 1.1. الملفات الثلاثة و`OFL.txt` في `assets/fonts/`، وأُدرجت ملفات الخط فقط في `pubspec.yaml` دون إدراج مجلد `assets` كاملًا ودون لمس `assets/icon.png` أو استبداله.
   - أُضيفت 21 مفتاحًا جديدًا إلى `lib/l10n/app_en.arb` و`lib/l10n/app_ar.arb` (المجموع 182 مفتاحًا لكل لغة) ثم وُلّدت `app_localizations*.dart` بـ`flutter gen-l10n --format`. اختبار `test/app/l10n_test.dart` يتحقق من تطابق المفاتيح وعدم فراغ النصوص.

5. **صفحة الإعدادات والنماذج المؤقتة**:
   - `lib/app/settings_page.dart` تعرض اختيار المظهر (حسب النظام/فاتح/داكن) واختيار اللغة (لغة الجهاز/العربية/الإنجليزية) داخل بطاقات، مع ملاحظة أن التغييرات تُطبَّق فورًا.
   - `lib/app/section_placeholder.dart` صفحة بديلة قابلة للتمرير ومحدودة العرض بعنصر زخرفي واسم القسم ونصه المحلي؛ لا تدّعي وجود وظائف إضافة أو رسم لم تُنفَّذ بعد.

6. **الاختبارات** في `test/app/`:
   - `app_preferences_test.dart` (6): القيمة الافتراضية، تعيين اللغات، المساواة و`copyWith`، الإخطار مرة واحدة وتجاهل القيمة المكررة.
   - `app_theme_test.dart` (4): ألوان الموضوعين، تطبيق Tajawal على النصوص والشريط والتنقل، وتباين WCAG AA.
   - `l10n_test.dart` (2): تطابق مفاتيح ARB وعدم فراغها، وتوفر نصوص الهيكل في اللغتين.
   - `app_router_test.dart` (3): ترتيب الأقسام الأربعة، النصوص المحلية، ونوع الصفحة لكل قسم.
   - `nasab_app_test.dart` (10): الإقلاع العربي RTL، اتباع لغة الجهاز الإنجليزية، السقوط إلى العربية، التنقل بين الأقسام الأربعة، انعكاس الترتيب بين RTL وLTR، تبديل اللغة الفوري، تبديل المظهر واتباع سطوع النظام، تحميل خط Tajawal وتطبيقه، عرض كل الأقسام باللغتين على شاشة ‎320×640‎ مع تكبير خط ٢٠٠٪ دون تجاوز، واختبار نقطة التشغيل.
   - استُبدل `test/widget_test.dart` (اختبار عداد القالب) لأن `MyApp` أُزيل؛ لم يُضعف أي اختبار قائم.

## البدائل المرفوضة

- **إضافة حزمة توجيه أو إدارة حالة**: لا يحتاج هيكل N14 أكثر من حالة محلية ومتحكم `ChangeNotifier`، وإضافة اعتمادية تخالف قاعدة فحص التوافق قبل الإضافة.
- **حفظ اللغة والمظهر في التخزين الآن**: التخزين المشفر والمخطط والترحيل في N24–N28؛ حفظ تفضيلات غير مشفرة الآن يخلق مسار ترحيل لاحقًا بلا حاجة.
- **الاعتماد على خطوط النظام وحدها**: يختلف توفر الخط العربي وشكله بين الأجهزة، والخط المضمن يضمن اتساق العربية واللاتينية وأحجام الأوزان.
- **إدراج `assets/` كاملة أو تعديل `assets/icon.png`**: يخالف تعليمات الأصول وN05؛ الأيقونة أصل المالك ويُدرج فقط ما يحتاجه التشغيل.
- **إظهار تبويب ذكريات فارغ أو أزرار إضافة وهمية**: يخالف `docs/Nasab-Audit.md`؛ الصفحات البديلة صريحة وتُستبدل في بنودها.

## الأثر

- ملفات جديدة: `lib/app/{bootstrap,nasab_app,app_preferences,app_destination,app_shell,section_placeholder,settings_page}.dart` و`lib/app/routing/app_router.dart` و`lib/app/theme/{app_colors,app_theme}.dart` و`assets/fonts/{Tajawal-Regular,Tajawal-Medium,Tajawal-Bold}.ttf` و`assets/fonts/OFL.txt` و`docs/decisions/0009-app-shell-localization-and-theme.md` واختبارات `test/app/`.
- ملفات معدلة: `lib/main.dart` (استبدال قالب العداد)، `lib/l10n/app_{ar,en}.arb` والملفات المولدة `lib/l10n/app_localizations*.dart`، و`pubspec.yaml` (قسم `fonts` فقط؛ لا تغيير في الاعتماديات أو `pubspec.lock`).
- ملفات محذوفة: `test/widget_test.dart` (اختبار قالب العداد) و`assets/fonts/.gitkeep` و`lib/app/routing/.gitkeep` و`lib/app/theme/.gitkeep` بعد أول ملف متتبع.
- لم تُمس `lib/domain/` ولا `lib/shared/` ولا `android/` ولا `qa/` ولا الوثائق المرجعية. حالات `qa/checklist.json` تبقى `not_run` لأن التحقق الكامل على التطبيق والجهاز مؤجل إلى البنود اللاحقة.

## التراجع

إزالة ملفات `lib/app/` الجديدة واختبارات `test/app/`، وإعادة `lib/main.dart` و`test/widget_test.dart` إلى قالب العداد، وإزالة قسم `fonts` من `pubspec.yaml` وملفات `assets/fonts/` وإعادة `.gitkeep`، وحذف المفاتيح الـ21 من ملفي ARB وإعادة توليد `app_localizations*.dart`، ثم حذف هذا السجل وتحديث صف N14 في `Plan.md`. لا توجد تغييرات في البيانات أو المجال أو الحزم.
