# 0036 • F17: ثيم Vocas وألوان البطاقات القابلة للتبديل

- التاريخ: 2026-12-31 (بعد مراجعة عدائية رباعية مستقلة وتصحيح حسابات التباين)
- الحالة: **مواصفة ملزمة لـF17**؛ التنفيذ يبدأ بعد قراءتها وقراءة `Plan.md` F17.
- يستند إلى: طلب المالك 2026-12-31، `Plan.md` F17، `docs/GitHub.md`، `docs/Architecture.md`، `docs/FileMap.md`، `docs/Delivery.md`، `qa/checks.md`، `docs/decisions/0034-light-theme-and-clean-card-design.md` (مرجع F14 البصري السابق)، وقيم Vocas المقروءة من `C:\Users\PNN\Downloads\vocas` دون أي تعديل عليه.
- أولوية الطلب: طلب المالك الصريح يجعل **F17 يلغي القيم البصرية لـF14 ويحافظ على كل ضمانات F14 الوظيفية والإتاحية حرفيًا**. لا تُعدَّل `0034` ولا أي وثيقة مرجعية محمية. المصدر الوحيد الملزم للقيم البصرية الجديدة هو هذا السجل.

## 1. مرجع Vocas وحدود القراءة فقط

- مرجع التنفيذ للقراءة فقط: `C:\Users\PNN\Downloads\vocas` عند الالتزام `7422b6395a5255d1e5f5d7890ba2f8bbafa264f4`، وحالته المتوقعة قبل التنفيذ وبعده: ` M lib/l10n/app_localizations.dart` فقط.
- **ممنوع منعًا مطلقًا** أي أمر يكتب أو يعدّل أو يحذف أو يولّد أو ينسّق داخل مجلد Vocas، وممنوع إضافة `flutter_riverpod` أو `hive_ce` أو Vocas كحزمة أو أي اعتمادية/ترقية SDK/Gradle/JDK جديدة. تُنقل القيم البصرية فقط وتُعاد كتابتها بأسلوب Nasab مع إبقاء خط `Tajawal` الحالي وملفات `pubspec.yaml` و`android/` دون تغيير.
- بصمات SHA-256 المرجعية (تُفحص قبل التنفيذ وبعد الانتهاء ويجب ألا تتغير):

| ملف Vocas | SHA-256 |
|---|---|
| `lib/core/design/app_design.dart` | `F747BDED5B39E3D222DD86AEB46840DD6B9A6A90DB7D1A8F32EEAFCFB0165C64` |
| `lib/core/design/app_theme.dart` | `57E8F144573B9B2ACA0228AEE36DC32174F0878E7B644659A8C1F17D7929E4A1` |
| `lib/features/main/presentation/screens/main_screen.dart` | `326E208F49300915280E1F2B37CD53C2FA4E5EFC785F0AFC3A7FC01EEAAF6B4A` |
| `lib/features/main/presentation/widgets/settings_hub_sheet.dart` | `F0066F2FF0A941175B988014B1A97173AC9A8CC1642B6E517FE0A157080664E0` |
| `lib/features/main/presentation/widgets/learning_hub/hub_card.dart` | `1CA06378608A965B86AE081384D375CDB2DFA4E1320EC73546A62C6DFB07EC7C` |
| `lib/features/reading/presentation/widgets/article_card.dart` | `8322129425880379BFEFE32D7D407594E1E4F3941DE85CF66EBEAF0BFA99E0FF` |
| `lib/core/theme/theme_mode_selector.dart` | `3888D16486465BBAE163BCC6B25A58D62907DAA800CD8DA3BF9C53A5E6807301` |
| `lib/core/theme/theme_settings_store.dart` | `0ED48F0E38A10882CBD135F365ED6ECE135A2B05EC555430D7555E9A1683B247` |
| `lib/features/main/presentation/widgets/learning_hub/review_hub_card.dart` | `DD5FB10B9D9BEEAB30C498C8D19DD3F1FFBBAB676A2AA53DFEAF9FF716850501` |
| `lib/features/main/presentation/widgets/learning_hub/nato_banner_card.dart` | `C99A78E29DCB2488AC91D86B4D32BA8BD02CB7F271F55C27EADA29D554D23C7B` |

- بصمات Nasab المحمية التي يجب أن تبقى دون تغيير: `assets/icon.jpg` = `1853C92602794A77205A0CA88E0BEC182160DE6A92631958165B80DB0E2A942F`، و`qa/family.json` = `7CCC331ECC6A181B37761A9305093A16E75DB99888AE1F10BAB7F25FC1EE7064`.
- أدوات التحقق المستعملة: Windows 11، PowerShell، Flutter `3.50.2`، Dart `3.14.2` (مسجّلة عند الإعداد؛ يُعاد التحقق الفعلي قبل التنفيذ ولا تُرقّى الأدوات).
- **حدود الاعتماديات**: `test/architecture/import_boundaries.dart` واختباره يبقيان دون تعديل؛ طبقة `features` لا تستورد `app`، لذلك تُوضع الرموز والودجات المشتركة الجديدة في `lib/shared/design/` (تصنيف `shared` قائم يسمح للميزات بالاستيراد منه)، ولا تُستورد `lib/app/theme/` من الميزات إطلاقًا.

## 2. القرارات التي أغلقت فجوات المراجعة

1. **تعارض نطاق النسخ/الاستعادة/التصدير:** تُستثنى ثلاثة ملفات عرض فقط استثناءً بصريًا صريحًا: `lib/features/backup/view/backup_screen.dart` و`lib/features/backup/view/restore_screen.dart` و`lib/features/export/view/export_screen.dart`، ويُسمح فيها حصرًا بغلاف `AppPageShell`/`AppSheetSurface` والخلفية والألوان والبطاقات وأنماط الحقول والأزرار. كل ما عداها في `lib/features/backup/**` و`lib/features/export/**` محمي (خصوصًا `state/` و`widgets/` و`application/backup/` و`data/backup/`)، ولا تتغير مفاتيح هذه الشاشات ولا نصوصها ولا منطقها. `lib/app/restore_flow.dart` يُسمح فيه فقط بجعل خلفية الورقة شفافة ولفّها بـ`AppSheetSurface` دون تغيير التدفق.
2. **طبقة التصميم المشتركة:** يُضاف مجلد جديد `lib/shared/design/` معفى وحده من حماية `lib/shared/`، وكل ملفات `lib/shared/` القائمة (ومنها `person_avatar.dart` و`lib/shared/formatters/`) تبقى محمية. `AppTheme` في `lib/app/theme/app_theme.dart` يستهلك رموز `lib/shared/design/` ويبني `ThemeData`؛ الميزات تقرأ `AppDesignColors.of(context)` و`CardPaletteResolver` من الطبقة المشتركة.
3. **الحوارات والأوراق لا تتبع لوحة ألوان البطاقات:** الغلاف الخارجي للحوارات يبقى وفق `AppDialogShell` (تدرج سطح Vocas)، والغلاف الخارجي للأوراق وفق `AppSheetSurface` (سطح Vocas)، ولا يتغير لونهما باختيار لوحة البطاقات. أما البطاقات المحتوى العادية داخل الشاشات والأوراق فتُلوَّن باللوحة المختارة.
4. **بطاقة الشجرة مستثناة من قياسات بطاقات Vocas العامة:** لا تُطبَّق عليها حشوة 16 ولا `AppIconChip` ولا `AppDecoCircle` ولا خطوط Vocas ولا نصف قطر 26 ولا ظل 45؛ تبقى `148×88` ونصف القطر 14 وقصّ F7 والتخطيط والتسميات ومفاتيح U05/U06 حرفيًا، وتُخفَّف ظلالها لأداء P01/P02 وفق §5.3.
5. **`auto` حتمي:** يُحسب فهرس لون الشخص بـFNV-1a 32-bit على بايتات UTF-8 لـ`PersonId.value` ثم `% 10`، بلا `String.hashCode` وبلا اعتماد على ترتيب الرسم أو المركز أو ترتيب الإدخال. البطاقات غير الشخصية تأخذ فهرسًا محليًا صريحًا من مناديها أو `0`.
6. **ربط الثيم والإعدادات:** `AppTheme.light` و`AppTheme.dark` ثابتان للوضع الافتراضي `auto`، ويُضاف `AppTheme.buildTheme(Brightness, CardColorPalette)`. `AppPreferences` يحمل `cardPalette` مع `copyWith`/`==`/`hashCode`/`toJson`/`fromJson` متسامح. `bootstrap.dart` يفصل فشل المستودع عن فشل التفضيلات. شاشة التحميل في `NasabApp` تستعمل الثيم والترجمة والخلفية نفسها.
7. **حواف الشجرة:** `tree_panel.dart` يمرر رموز الحواف الصريحة من §5.5 إلى `TreeEdgePainter` المحمي، ولا يعتمد على `colors.outline` (`#E2E8F0` شبه غير مرئي).
8. **الاتجاه RTL/LTR:** الديكور والخلفية والزوايا والمسافات تُبنى بـ`PositionedDirectional`/`start`/`end` فتنعكس في RTL؛ تباعد الأحرف السالب (`-0.5`) يُستعمل في LTR فقط ويُصفَّر في RTL حفاظًا على العربية. النصوص والحركات والاتجاهات تختبر في العربية والإنجليزية.

## 3. رموز التصميم الملزمة

### 3.1 لوحة الأسطح والنصوص والثيم

- **ColorScheme** (من `ColorScheme.fromSeed(seedColor: #4F46E5, brightness)` ثم `copyWith`):

| الدور | نهاري | داكن |
|---|---|---|
| `surface` | `#FFFFFF` | `#111827` |
| `onSurface` | `#082F49` | `#F1F5F9` |
| `surfaceContainerLowest` | `#FFFFFF` | `#0B1220` |
| `surfaceContainerLow` | `#F8FAFC` | `#0B1220` |
| `surfaceContainer` | `#F1F5F9` | `#111827` |
| `surfaceContainerHigh` | `#E2E8F0` | `#1E293B` |
| `surfaceContainerHighest` | `#F1F5F9` | `#1E293B` |
| `onSurfaceVariant` | `#475569` | `#A9B7C9` |
| `outline` | `#64748B` | `#94A3B8` |
| `outlineVariant` | `#CBD5E1` | `#475569` |
| `primary` | `#4F46E5` | `#A5B4FC` |
| `onPrimary` | `#FFFFFF` | `#0B1220` |
| `secondary` | `#06B6D4` | `#67E8F9` |
| `onSecondary` | `#082F49` | `#0B1220` |
| `secondaryContainer` | `#FFE08A` | `#FFE08A` |
| `onSecondaryContainer` | `#102625` | `#102625` |
| `tertiary` | `#0E7490` | `#2DD4BF` |
| `onTertiary` | `#FFFFFF` | `#0B1220` |
| `primaryContainer` | `#EEF2FF` | `#1E1B4B` |
| `onPrimaryContainer` | `#3730A3` | `#E0E7FF` |
| `tertiaryContainer` | `#CCFBF1` | `#0D2E2A` |
| `onTertiaryContainer` | `#115E59` | `#5EEAD4` |
| `error` | `#B3261E` | `#FFB4AB` |
| `onError` | `#FFFFFF` | `#690005` |

ملاحظة اتساق: `#64748B` (slate Vocas) لا يحقق 4.5 على التدرجات والبطاقات الملونة (أدنى قيمة 3.86 على التعبئات و4.31 على وقفة التدرج الوردية)، لذلك يُستعمل `#475569` للنصوص الثانوية المقروءة في النهاري، و`#64748B` للتلميحات/المعطل فقط. في الداكن `#8B9AB0` مقروء على `surface` (`#111827`: 6.21) و`topSurface` (`#0B1220`: 6.55) فقط، ولا يُستعمل كنص على البطاقات (`#334155`: 3.62)؛ النص الثانوي على البطاقات هو `#A9B7C9` (أدنى 6.45 على التعبئات الداكنة). أدوار الحاويات الدلالية محسوبة أيضًا: `primaryContainer/onPrimaryContainer` 8.88 نهاري و12.98 داكن، `secondaryContainer/onSecondaryContainer` 12.28 في الثيمين (وهو مصدر شارة «نفس الشخص»)، `tertiaryContainer/onTertiaryContainer` 6.73 نهاري و9.85 داكن، و`secondary/onSecondary` 5.72/12.92 و`tertiary/onTertiary` 5.36/10.06.

- **رموز الأسطح والخلفية**:
  - `topSurface`: `#EEFAFF` نهاري / `#0B1220` داكن؛ `scaffoldBackgroundColor = topSurface`؛ `canvasColor = surface`.
  - `fieldFill`: `#F8FAFC` نهاري / `#0B1220` داكن؛ `slateTint`: `#F1F5F9` / `#1E293B`؛ `selectedTint`: `#EEF2FF` / `#1E1B4B`.
  - `border`: `#E2E8F0` / `#334155`؛ `borderStrong`: `#CBD5E1` / `#475569`؛ `cardBorder`: `#FFFFFF` / `#334155` (حد زخرفي للبطاقات العادية لا يُشترط له 3:1).
  - `cardShadowStrong`: `#21325E91` / `#66000000`؛ `cardShadowSoft`: `#1722577C` / `#40000000`.
  - `iconChipSurface`: `#FFFFFF` / `#1E293B`؛ `iconChipShadow`: `#1A1B405C` / `#66000000`.
  - `pageGradient`: `[#EEFAFF, #FFFAF0, #FFF0F5]` / `[#070B14, #0B1220, #111827]`.
  - `glowWarm`: `#6BFFDD5C` / `#2EFFDD5C`؛ `glowCool`: `#5963E1D6` / `#2463E1D6`؛ `cloudColor`: `#A8FFFFFF` / `#0DFFFFFF`؛ `decoColor`: `#73FFFFFF` / `#14FFFFFF`.
  - `dialogGradient`: `[#FFFFFF, #F1F5F9]` / `[#1B2436, #0F172A]`؛ `dialogBorder`: `#475569` / `#A5B4FC` (الحد الأبيض النهاري و`#475569` الداكن في Vocas لا يحققان 3:1 على تدرج الحوار؛ استُبدلا بحدين محسوبين: 7.58/6.92 نهاري و7.79/8.96 داكن).
  - `readerActiveTint`: `#BBDEFB` / `#1E3A5F`؛ `expressionTint`: `#FCE7F3` / `#3A1529`؛ `expressionText`: `#9D174D` / `#F9A8D4` (تباين 6.71 نهاري و8.78 داكن).
  - `keyTermChip`: `#144F46E5` (شفاف فوق خلفية الصفحة) / `#262A5C`؛ `brandNavy`: `#1E3A8A` نهاري / `#93C5FD` داكن (نص/رمز، تباين 9.84 على السطح الداكن)؛ `brandNavyFill`: `#1E3A8A` في الثيمين للتعبئات مع نص أبيض (10.36)؛ `translationGreen`: `#166534` / `#86EFAC` (6.81 على بطاقة Mint نهاري و10.89 داكن).

- **ألوان لوحة البطاقات العشرة** (فهرس نهاري↔داكن واحد؛ `fill` و`vocasAccent` قيم Vocas الحرفية، و`content` رمز آمن للمعلومات):

| # | المفتاح | عربي / English | نهاري fill | نهاري accent حرفي | نهاري content | داكن fill | داكن accent حرفي | داكن content |
|---|---|---|---|---|---|---|---|---|
| 0 | green | أخضر / Green | `#DCFCE7` | `#16A34A` | `#166534` | `#0F2E22` | `#4ADE80` | `#4ADE80` |
| 1 | purple | بنفسجي / Purple | `#EDE9FE` | `#7C3AED` | `#5B21B6` | `#251A45` | `#A78BFA` | `#A78BFA` |
| 2 | orange | برتقالي / Orange | `#FFEDD5` | `#EA580C` | `#9A3412` | `#3A2413` | `#FB923C` | `#FB923C` |
| 3 | pink | وردي / Pink | `#FCE7F3` | `#DB2777` | `#9D174D` | `#3A1529` | `#F472B6` | `#F472B6` |
| 4 | cyan | سماوي / Cyan | `#CFFAFE` | `#0891B2` | `#155E75` | `#0D2F36` | `#22D3EE` | `#22D3EE` |
| 5 | blue | أزرق / Blue | `#E0F2FE` | `#0369A1` | `#075985` | `#10243D` | `#38BDF8` | `#38BDF8` |
| 6 | indigo | نيلي / Indigo | `#E0E7FF` | `#4F46E5` | `#3730A3` | `#1E1B4B` | `#818CF8` | `#A5B4FC` |
| 7 | amber | كهرماني / Amber | `#FEF3C7` | `#D97706` | `#92400E` | `#3A2C10` | `#FBBF24` | `#FBBF24` |
| 8 | teal | فيروزي / Teal | `#CCFBF1` | `#0D9488` | `#115E59` | `#0D2E2A` | `#2DD4BF` | `#2DD4BF` |
| 9 | lime | ليموني / Lime | `#ECFCCB` | `#65A30D` | `#3F6212` | `#2A3412` | `#A3E635` | `#A3E635` |

- **قاعدة الاستعمال والتباين المحسوبة**:
  - `fill` يطابق Vocas حرفيًا في الثيمين، و`vocasAccent` محفوظ للهوية والاختبارات المرجعية فقط. كل نص/أيقونة/شارة معلوماتية على بطاقة عادية تستعمل `content` (وليس `vocasAccent`)؛ `ink` للعنوان و`slate` (`#475569` نهاري / `#A9B7C9` داكن) للثانوي.
  - `vocasAccent` النهاري يفشل 3:1 على عدة تعبئات (أدنى 2.85 لليموني، 2.86 للكهرماني، 3.00 للأخضر، 3.11 للبرتقالي، 3.29 للسماوي، 3.32 للفيروزي، 3.91 للوردي) فلا يُستعمل للأيقونات/النصوص/الحدود المعلوماتية. `content` النهاري يحقق على تعبئته: `6.49, 7.57, 6.38, 6.71, 6.49, 6.59, 8.06, 6.37, 6.73, 6.52` (أدنى 6.37)، وعلى كل التعبئات العشرة ≥5.74، وعلى شريحة الأيقونة البيضاء ≥7.08.
  - الداكن: `vocasAccent` `#818CF8` يحقق 5.36 على تعبئته لكنه يفشل عبر التعبئات على `#2A3412` (4.40)، لذلك `content` النيلي `#A5B4FC` (أدنى 6.59 عبر كل التعبئات الداكنة). محتوى الداكن على تعبئته: `8.40, 5.88, 6.44, 6.01, 7.87, 7.31, 8.02, 8.13, 7.83, 8.71` (أدنى 5.88)، وعلى `#1E293B` ≥5.38.
  - `ink` على كل التعبئات: 11.26 نهاري و11.99 داكن؛ `slate` الثانوي: 6.15 نهاري و6.45 داكن.
  - لا تُختبر ولا تُدّعى نسبة ≥1.20 بين البطاقة العادية وخلفية الصفحة (قد تقترب من 1.00 نهاريًا و1.11 داكنًا)؛ التمييز الدلالي للحالات يعتمد التعبئة والحد والظل والنص و`Semantics` كما في §5.3.

### 3.2 بطاقات المحتوى الدلالية (لا تتبع لوحة البطاقات المختارة)

| الدلالة | نهاري fill | نهاري border | داكن fill | داكن border |
|---|---|---|---|---|
| Neutral | `#B3FFFFFF` (70% أبيض فوق التدرج) | `#475569` | `#1E293B` | `#94A3B8` |
| Green | `#ECFDF5` | `#047857` | `#0F2A21` | `#2E7D57` |
| Red | `#FEF2F2` | `#B91C1C` | `#2C1416` | `#F87171` |
| Blue | `#EFF6FF` | `#1D4ED8` | `#101F36` | `#60A5FA` |
| Amber | `#FFFFFBEB` | `#B45309` | `#2A2111` | `#F59E0B` |
| Indigo | `#124F46E5` (شفاف فوق التدرج) | `#4338CA` | `#1C1B3A` | `#818CF8` |
| Mint | `#F0FDF4` | `#15803D` | `#0F2A21` | `#2E7D57` |

- النص الأساسي: `#082F49` نهاري و`#F1F5F9` داكن؛ الثانوي: `#475569` نهاري و`#A9B7C9` داكن.
- حدود Vocas الشفافة الأصلية (`#2E059669` وغيرها) لا تحقق 3:1؛ استُبدلت بحدود الجدول المحسوبة: أدنى تباين حد نهاري 4.79 (Mint) وأدنى نص 6.21 (Indigo الثانوي)؛ أدنى حد داكن 3.05 (Green/Mint) وأدنى نص 7.18 (Neutral الثانوي). Neutral وIndigo النهاريان يحسبان فوق وقفات التدرج الثلاث في الاختبار.
- `AppIconChip` للأيقونات الدلالية: السطح `#FFFFFF`/`#1E293B`، والرمز بلون `content` الآمن أو لون دلالي محقق ≥3؛ لا يُستعمل `#06B6D4` كنص (2.28 على الصفحة النهارية)؛ النص السماوي الآمن `#0E7490` (5.36 على الأبيض و4.86 على الصفحة) و`#075985` (6.59).

### 3.3 مكوّنات الثيم (كلها في `AppTheme.buildTheme`)

- **الخط والوزن:** `fontFamily = 'Tajawal'` في الثيمين وكل الأنماط؛ تبقى ملفات Tajawal كما هي (400/500/700) بلا تعديل `pubspec.yaml`. تُكتب أوزان Vocas `w800/w900` في الأنماط، ويعرض Flutter أقرب وزن متاح (700)؛ هذا قيد مقصود موثق لا يُعالج بإضافة خطوط.
- **AppBarTheme:** `backgroundColor = surface`، `foregroundColor = ink`، `surfaceTintColor = transparent`، `elevation = 0`، `scrolledUnderElevation = 0`، `centerTitle = true`، `titleTextStyle`: عنوان `titleLarge` بوزن `w700` ولون `ink`. الصفحات فوق `AppBackground` تمرر `AppBar(backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent)` أسوة بشاشات Vocas.
- **CardThemeData:** `color` = تعبئة الفهرس 0 للوحة النشطة (`auto`: تعبئة 0؛ المختارة: تعبئتها)، `elevation = 0`، `shadowColor = transparent`، `surfaceTintColor = transparent`، `margin = EdgeInsets.zero`، `shape = RoundedRectangleBorder(radius: 26, side: BorderSide(color: cardBorder, width: 2))`.
- **AppDialogShell + DialogThemeData:** كل الحوارات (`new_tree_dialog.dart`، حوار حذف الشجرة في `app_shell.dart`، حوار تجاهل التعديلات في `relationships_screen.dart`) تُبنى بـ`AppDialogShell` الذي يعيد `Dialog(backgroundColor: Colors.transparent, elevation: 0, insetPadding: EdgeInsets.symmetric(horizontal: 24, vertical: 24))`، وداخله `ConstrainedBox(maxWidth: 420)` ثم `DecoratedBox(appDialogShellDecoration)` ثم `Material(color: Colors.transparent)` بحشوة 20 وعنوان ومحتوى وإجراءات. تُستبدل `AlertDialog` في هذه المواضع الثلاثة مع الحفاظ على المفاتيح والنصوص والإجراءات و`showDialog` والسلوك. الغلاف: تدرج `dialogGradient` قطري `topLeft→bottomRight`، حد 2 `dialogBorder`، حافة 26، ظلان `#261B405C` (0,8)/24 و`#0F1B405C` (0,1)/3 نهاري، و`cardShadowStrong` (0,8)/24 و`cardShadowSoft` (0,1)/3 داكن. العنوان 20 `w900` بلون `ink` وتباعد `-0.5` في LTR و`0` في RTL؛ الوصف 13 `w600` بلون `slate`. `DialogThemeData.backgroundColor = transparent` و`surfaceTintColor = transparent` و`elevation = 0`.
- **الأزرار والمدخلات:** `minimumSize` 48 لجميع أزرار الإجراءات. `FilledButtonThemeData`: خلفية `primary` (`#4F46E5`/`#A5B4FC`)، نص `onPrimary` (`#FFFFFF`/`#0B1220`)، حافة 14. زر الخطر `FilledButton` بخلفية `#991B1B` ونص أبيض (8.31). `OutlinedButtonThemeData`: حافة 14، لون نص/أيقونة `primary`، حد 1.5 `#64748B` نهاري / `#94A3B8` داكن. `TextButtonThemeData`: لون `primary`، حافة 14. `InputDecorationTheme`: `filled = true`، `fillColor = fieldFill`، حافة 14، `enabledBorder` 1 بلون `#64748B`/`#94A3B8`، `focusedBorder` 2 بلون `primary`، نص الإدخال `ink`، `labelStyle`/`hintStyle` بلون `#475569`/`#A9B7C9` (التلميح `#64748B`/`#8B9AB0`)، `errorStyle` بلون `error`.
- **BottomSheetThemeData:** `backgroundColor = surface`، `modalBackgroundColor = surface`، `surfaceTintColor = transparent`، `elevation = 0`، حافة علوية 28. الأوراق المذكورة في §4.3 تُفتح بـ`backgroundColor: Colors.transparent` وتُلفّ بـ`AppSheetSurface` الذي يرسم `AppBackground` وحافة علوية 28 وحد 2 `cardBorder` وظل `cardShadowSoft` (0,-4)/16؛ الحوارات لا تستعمل هذا الغلاف.
- **SnackBarThemeData:** `behavior = floating`، خلفية `#1E293B` نهاري / `#F1F5F9` داكن، نص `#FFFFFF` / `#111827` (14.63/16.19)، `actionTextColor = #67E8F9` نهاري / `#3730A3` داكن (كلاهما ≥5.7 على خلفيته).
- **PopupMenuThemeData:** `color = surface`، `surfaceTintColor = transparent`، نص `bodyMedium` بلون `ink`، حافة 14. **ProgressIndicatorThemeData:** `color = primary`، `linearTrackColor`/`circularTrackColor = border`. **DividerThemeData:** `#CBD5E1` نهاري / `#475569` داكن، سماكة 1، مسافة 1. **IconThemeData:** `color = ink`. **RadioThemeData:** المحدد `primary`، غير المحدد `#475569`/`#A9B7C9`. **CheckboxThemeData:** مثل Radio.
- **شريط التنقل السفلي (Vocas `main_screen.dart`):** يبقى `NavigationBar` نفسه بمفتاح `app-navigation` والوجهات الأربع ومفاتيح `nav-<destination>` وتسمياتها وترتيب RTL/LTR وأهداف 48dp و`SafeArea`. الغلاف الخارجي: تدرج `surface→slateTint` أعلى→أسفل، حافة علوية 28، حد علوي 2 `cardBorder`، ظلان `cardShadowStrong` (0,-8)/24 و`cardShadowSoft` (0,-1)/4. `NavigationBarThemeData`: خلفية/مؤشر شفافان، `elevation 0`، `surfaceTintColor transparent`. أيقونة العنصر المحدد داخل حبة `SizedBox(52×32)` (مفتاح `nav-pill-<destination>`) بتدرج `#4F46E5→#0E7490` (أبيض 6.29/5.36)، حد أبيض 1.5، حافة 16، ظل `#404F46E5` (0,6)/14 + `cardShadowSoft` (0,2)/5، وأيقونة بيضاء 24. أيقونة غير المحدد 22 بلون `#475569` نهاري / `#A9B7C9` داكن. نص المحدد `#3730A3` نهاري / `#A5B4FC` داكن بوزن `w800` وحجم 12.5 (9.93/9.07 نهاري و8.90/7.34 داكن على الطرفين)؛ نص غير المحدد `#475569`/`#A9B7C9` بوزن `w600` وحجم 12 (7.58–6.92 نهاري و8.70–7.18 داكن). لا يُستعمل `#06B6D4` خلفيةً لنص أبيض ولا لونًا لنص المحدد.
- **شريط أدوات الشجرة السفلي (`tree-toolbar`):** يبقى `StadiumBorder` ومفاتيحه (`tree-explain`، `tree-back`، `tree-zoom-*`، `tree-accessible-list-toggle`، `tree-return-to-me`، `tree-add-relative`، `tree-open-profile`) وأهدافه 48×48 وسلوكه. التصميم في الثيمين: تدرج `surface→slateTint` أعلى→أسفل، حد 2 `cardBorder`، ظل واحد `cardShadowSoft` (0,6)/16 (خفيف لأداء P01/P02)، العناصر المفعّلة `#082F49` نهاري / `#F1F5F9` داكن (13.88/12.67 و16.19/13.35)، المعطّلة `#475569`/`#A9B7C9` (6.92/7.18).
- **ثوابت الواجهة العامة:** `AppTheme.light` و`AppTheme.dark` ثابتان (getter يعيدان `buildTheme` بـ`CardColorPalette.auto`)، و`buildTheme(Brightness, CardColorPalette)` يبني `extensions: [AppDesignColors.light/dark(palette)]`.

## 4. الخلفية والطبقات والأسطح

### 4.1 `AppBackground`

- `DecoratedBox` بتدرج `LinearGradient(begin: topLeft, end: bottomRight, stops: [0.0, 0.52, 1.0], colors: pageGradient)`.
- `LayoutBuilder` يحسب `w` و`h`؛ نصف قطر التوهج = `300` إذا `w < 700` و`400` وإلا. توهج دافئ دائري نصف قطره `radius` في `start: w*0.08 - radius/2` و`top: h*0.08 - radius/2` بتدرج شعاعي من `glowWarm` إلى `glowWarm.withValues(alpha: 0)`. توهج بارد في `end: -radius*0.45` و`top: h*0.28 - radius/2` من `glowCool` إلى شفاف. تُستعمل `PositionedDirectional` للموضعين فتنعكس الجهة في RTL.
- `IgnorePointer` حول السحابتين؛ `s = (w / 430).clamp(0.8, 1.4)`؛ السحابة الأولى `start: -40*s`، `top: 112*s`، `width: 176*s`، `height: 56*s`؛ الثانية `end: -55*s`، `top: 240*s`، `width: 160*s`، `height: 48*s`. شكل السحابة: قاعدة سفلية بحافة كبسولة بارتفاع `0.68h`، دائرة عند `start: 0.15w` بعرض `0.44w` وارتفاع `0.72h`، ودائرة عند `end: 0.16w` بعرض `0.35w` وارتفاع `0.58h`. اللون `cloudColor`.
- بلا `AnimationController`/`Animated*`/`BackdropFilter`/نجوم/لؤلؤ؛ الطبقات كلها `Positioned.fill` خلف المحتوى.

### 4.2 طبقات الصفحات

- يُنشأ `AppPageShell({appBar, body, bottomNavigationBar, paintBackground = true})` في `lib/shared/design/`:
  - عندما `paintBackground = true`: `Stack(children: [Positioned.fill(child: AppBackground()), Positioned.fill(child: Scaffold(backgroundColor: Colors.transparent, appBar: appBar, body: body, bottomNavigationBar: bottomNavigationBar))])`.
  - عندما `paintBackground = false`: `Scaffold(backgroundColor: Colors.transparent, ...)` فقط (الأب يرسم الخلفية مرة واحدة).
  - `Scaffold` الشفاف شرط لازم لكل صفحة فوق `AppBackground`؛ لا يكفي `MaterialApp.builder` خلف `Scaffold` معتم.
- `AppShell` يستعمل `AppPageShell(paintBackground: true)` مرة واحدة للشريط العلوي والجسم وشريط التنقل، ويمرر للصفحات الأربع `paintBackground: false` عبر `AppRouter`. الصفحات المستقلة (`StartScreen`، `TreeScreen`، `PeopleScreen`، `TreesScreen`، `SettingsPage`) تستعمل `AppPageShell(paintBackground: true)` افتراضيًا عند تركيبها منفردة في الاختبارات.
- `AppSheetSurface`: يلف محتوى الأوراق المنبثقة التي تعرض شاشة/تدفقًا؛ `ClipRRect` بحافة علوية 28، `DecoratedBox` بحد 2 `cardBorder` وظل `cardShadowSoft` (0,-4)/16، وداخله `Stack` فيه `Positioned.fill(child: AppBackground())` ثم المحتوى على `Material(color: Colors.transparent)`. كل استدعاءات `showModalBottomSheet` للشاشات المذكورة في §4.3 تستعمل `backgroundColor: Colors.transparent` و`isScrollControlled` و`useSafeArea` كما هو مع إبقاء مفاتيحها.

### 4.3 مصفوفة تغطية الشاشات والأسطح

| السطح | الخلفية والطبقات | البطاقات والألوان | ما لا يتغير |
|---|---|---|---|
| `AppShell` + التبويبات الأربعة | `AppPageShell` مع `AppBackground` مرة واحدة؛ `AppBar` شفاف؛ شريط التنقل وفق §3.3 | خلفية الصفحات والبشرة فقط | المفاتيح `app-navigation`/`nav-*` والوجهات والـ`IndexedStack` وحفظ الحالة |
| `StartScreen` | `AppPageShell` + `AppBackground` + `AppBar` شفاف | شعار/أيقونة الثيم، بطاقة `TreeNameForm` بـ`AppCard`، حقول وأزرار §3.3 | مفاتيح `page-start`/`start-*` ومنطق الإنشاء والاستعادة |
| `TreeScreen` | `AppPageShell` + `AppBackground`؛ لوحة الشرح وشريط الأدوات فوقها | بطاقات الشجرة §5.3، حواف §5.5، شريط الأدوات §3.3، ورق/بطاقات الشرح | `148×88`، قصّ F7، لمس البطاقة، U05 (`tree-explain`/المنتقي/الشرح)، U06 (الطي/المؤشر)، `tree-accessible-*`، بصمة `tree-panel` |
| `PeopleScreen`/`PeoplePanel` | `PaintBackground` من الصفحة + `AppBackground` | صفوف الأشخاص بطاقات عادية بفهرس FNV لهوية الشخص في `auto` أو تعبئة اللوحة المختارة؛ حقول البحث وفق §3.3؛ الحالة النشطة/المركز بإطار `primary` 2 | البحث، الترتيب، مفاتيح الصفوف، `PersonAvatar` القائمة، النقر لفتح الشخص |
| `TreesScreen` | `AppBackground` | بطاقات الأشجار بتعبئة اللوحة بفهرس محلي 0..؛ الشجرة النشطة بإطار `primary` 2 و`selectedTint`؛ حوار `NewTreeDialog` بـ`AppDialogShell` | مفاتيح `page-trees`/`tree-item-*`، الحذف/الإنشاء/الفتح، `TreeController` |
| `PersonProfileScreen` (ورقة) | `AppSheetSurface` + `AppBackground` | بطاقات الملف والمشاكل/النجاح بتعبئة اللوحة بفهرس محلي؛ حقول وأزرار §3.3 | `PersonAvatar`، `photoRef` الاصطناعي، مفاتيح `person-*` والتحرير/الحفظ |
| `RelationshipsScreen` والمنتقيات والأوراق | `AppSheetSurface` + `AppBackground`؛ أوراق المنتقي والأنواع `AppSheetSurface` | بطاقات الإضافة والاقتراحات بتعبئة اللوحة بفهرس محلي؛ `RelationshipExplanationPanel` وبطاقات الشرح تستعمل الدلالية §3.2 حيث تلزم؛ حوار تجاهل التعديلات `AppDialogShell` | كل مفاتيح `add-*`/`relationship-*`/`explain-*` والتحقق والقرابة والوصف |
| `BackupScreen`/`RestoreScreen`/`ExportScreen` (استثناء العرض) | `AppSheetSurface` + `AppBackground`؛ `Scaffold` شفاف؛ `AppBar` شفاف | الحقول/الأزرار/المؤشرات وفق §3.3؛ بطاقة معاينة التصدير بتعبئة اللوحة | كل المنطق والمفاتيح والنصوص الحالية و`state/` المحمي |
| `SettingsPage` | `AppBackground` (أو `paintBackground: false` داخل الشل) | أقسام `_SettingsSection` بطاقات عادية بفهرس محلي 0/1/2؛ خيارات الثيم واللغة كبطاقات اختيار؛ مبدّل ألوان §6 | مفاتيح `page-settings`/`theme-*`/`language-*` والترتيب والحفظ الفوري |
| الحوارات الثلاثة | `AppDialogShell` فوق خلفية الحوار المعتمة الافتراضية | تدرج §3.3 وحدود وحشوة 20 | مفاتيحها ونصوصها وإجراءاتها ومنطق التأكيد |
| أوراق المنتقي والشرح والأنواع | `AppSheetSurface` + `AppBackground` | بطاقات داخلية عادية بالتعبئة المختارة/المحلية؛ لا تتلون البشرة نفسها | المفاتيح والترتيب والاختيار والإلغاء |
| شاشة تحميل `NasabApp` | `MaterialApp` بالثيم/الثيم الداكن/اللغة/المندوبين، ثم `Scaffold` شفاف و`AppBackground` و`CircularProgressIndicator` بلون `primary` | تباين 5.91 نهاري و9.39 داكن | الاستمرار إلى الشل بعد `LocalTreesController.load` |

## 5. نظام البطاقات

### 5.1 البطاقة العادية `AppCard`

- `AppCard({child, index = 0, personIdValue, padding = EdgeInsets.all(16), radius = 26, showDeco = true, ...})`؛ في `CardColorPalette.auto` يُحسب الفهرس من `personIdValue` بـFNV-1a عند وجوده وإلا `index` المحلي؛ وفي اللوحة المختارة يُستعمل فهرس اللوحة المختارة لكل البطاقات.
- `appCardDecoration(tint, colors, radius: 26)`: `color: tint`، `borderRadius: 26`، `border: Border.all(color: colors.cardBorder, width: 2)` (حد زخرفي)، `boxShadow: [cardShadowStrong offset(0,18) blur45, cardShadowSoft offset(0,5) blur0]`.
- المحتوى: `Clip.antiAlias` ثم `Stack` فيه `AppDecoCircle` (افتراضي 96؛ يُسمح 72/80/110/120/130 حسب كثافة البطاقة) أعلى جهة النهاية `PositionedDirectional(top: -32, end: -28)` بلون `decoColor` وبلا لمس، ثم الحشوة 16.
- `AppIconChip({icon, color, size = 56, iconSize = 29})`: `Container` بلون `iconChipSurface`، حافة 14، ظل `iconChipShadow` (0,5)/0، `Icon` بلون `content` الآمن (أو اللون الدلالي المحقق)؛ المقاس 64/32 للبطاقات الأفقية مثل بطاقة المقال. لا تُستعمل أيقونات `LevelBadge` غير المستخدمة في Nasab.
- النصوص: العنوان `w900` بلون `ink` (15–17، ارتفاع 1.25، تباعد `-0.3` في LTR و`0` في RTL)، الثانوي `w700/w600` بلون `slate` (13–15). لا نص فوق `fill` بغير `content`/`ink`/`slate`.
- لا ظل 45 ولا `BackdropFilter` على بطاقات الشجرة؛ البطاقات العادية العامة وحدها تحمل ظل Vocas الكامل §5.1، وبطاقات الشجرة تستعمل الظلال المخففة §5.3 حفاظًا على P01/P02.

### 5.2 لوحة البطاقات و`auto`

- `enum CardColorPalette { auto, green, purple, orange, pink, cyan, blue, indigo, amber, teal, lime }` في `lib/shared/design/card_palette.dart`. القيمة الافتراضية `auto`، وتخزينها `name` (`auto`…`lime`)، ومفتاح JSON هو `cardPalette`.
- `CardPaletteResolver.fnv1a32(String value)`: `hash = 0x811C9DC5`؛ لكل بايت UTF-8: `hash ^= byte; hash = (hash * 0x01000193) & 0xFFFFFFFF`؛ يعيد `hash`. الفهرس `fnv1a32(personIdValue) % 10`. متجهات إلزامية في الاختبار: `p1 → 4`، `p2 → 5`، `p3 → 6`، `p4 → 7`، `p5 → 8`، `p10 → 0`، `person-1 → 4`، `nour → 3`، `سارة → 3`.
- `auto`: كل بطاقة شخص تأخذ `fill[index]` و`content[index]` بفهرس FNV لهويتها؛ البطاقات المتكررة لنفس الشخص تتطابق؛ تغيير المركز أو ترتيب الإدخال أو حذف شخص آخر لا يغيّر لون شخص. البطاقات غير الشخصية تستعمل الفهرس المحلي الصريح أو `0`.
- اللوحة المختارة `k`: كل البطاقات العادية تستعمل `fill[k]` و`content[k]` في الثيمين، مع بقاء حالات الشجرة الدلالية (المضيئة/المركز) والبطاقات الدلالية §3.2 ثابتة لا تتأثر. حذف كل الأشجار لا يعيد تعيين التفضيل، والنسخ/الاستعادة لا يحملان التفضيلات (ملف التفضيلات مستقل ومحمي).
- لا `String.hashCode` ولا `Object.hash` لحساب فهرس بطاقة شخص؛ يُختبر تثبيت المتجهات عبر عمليات إعادة التشغيل وترتيب القوائم.

### 5.3 بطاقات الشجرة (`TreePersonCard`)

- تبقى الهندسة `148×88` ونصف القطر 14 وحشوة F7 (`6/4/6/4` مع بداية 28 عند وجود زر الطي) وقصّ F7 (`didExceedMaxLines` وسطران للقرابة المركّبة و`Tooltip`/`Semantics`) و`tap-to-center` و`InkWell` الوحيد للبطاقة، والواجهة بلا `PersonAvatar` وبلا أيقونة/علامة استفهام. أيقونات الطي/الفتح ومؤشر الفرع المطوي وحدها مسموحة كما في جدول §5.4. استثناء صريح: لا `AppIconChip` ولا `AppDecoCircle` ولا حشوة 16 ولا نصف قطر 26 ولا ظل 45 على بطاقة الشجرة.
- **الألوان حسب الحالة** (الأولوية: المركز > المضيء > العادي؛ `isHighlighted` مع `isCenter` يعرض حالة المركز):

| الحالة | نهاري | داكن | النصوص | الظل |
|---|---|---|---|---|
| عادية | تعبئة `fill` من `auto`/المختارة؛ حد 2 `cardBorder` `#FFFFFF` | تعبئة `fill`؛ حد 2 `#334155` | الاسم `ink` (`#082F49`/`#F1F5F9`، تباين ≥11.26/11.99)؛ القرابة والحياة `slate` (`#475569`/`#A9B7C9`، ≥6.15/6.45) | `#1A325E91` (0,4)/12 نهاري؛ `#40000000` (0,4)/12 داكن |
| مضيئة | تعبئة `#CBD5E1`؛ حد 2.4 `#4F46E5` (4.23 على التعبئة و5.70 على الصفحة) | تعبئة `#334155`؛ حد 2.4 `#A5B4FC` (5.19 و8.90) | الاسم `#082F49`/`#F1F5F9` (9.35/9.45)؛ الثانوي `#475569`/`#A9B7C9` (5.10/5.08) | `#1A325E91` (0,4)/12؛ `#40000000` (0,4)/12 |
| المركز | تعبئة `#1E3A8A`؛ حد 2.4 `#B5840A` (3.09 على التعبئة و3.04 على الصفحة) | تعبئة `#4F46E5`؛ حد 2.4 `#FDE68A` (5.05 و14.24) | الاسم والقرابة `#FFFFFF` (10.36/6.29)؛ الحياة `#D8ECF5` (8.50/5.16) | `#26325E91` (0,5)/14 نهاري؛ `#66000000` (0,5)/14 داكن |

- شارة «نفس الشخص» (`same-person-<personId>`) في الحالات الثلاث والثيمين: خلفية `#FFE08A` ونص `#102625` (12.28). تبقى شارة «المركز الحالي» النصية و`Semantics(selected: isCenter)`؛ التمييز غير اللوني للحالات: وجود الحد وسماكته ولونه، الظل، شارة المركز/النص، `Semantics`، والقائمة البديلة.
- **التباين بين الحالات:** العادية↔المضيئة أدنى 1.21 نهاري و1.27 داكن (تعبئات مختلفة)؛ لا يُدّعى تباين ≥1.20 بين العادية والصفحة. حالات المركز والمضيئة حدودها ≥3 على الصفحة والتعبئة كما بالجدول. اختبارات الحالات تفحص كل تعبئات `auto` العشرة واللوحات المختارة العشر، والنصوص والشارة والحدود.

### 5.4 ألوان أيقونات الفروع (تبقى من 0034 بعد التحقق على الحالات الجديدة)

| السياق | أيقونة الطي `unfold_less_rounded` | أيقونة الفتح `unfold_more_rounded` | دائرة المؤشر | رمز المؤشر `account_tree_rounded` |
|---|---|---|---|---|
| نهاري عادية/مضيئة | `#0B5E73` | `#7A5200` | خلفية `#7A5200` | `#FFE08A` |
| نهاري مركز | `#A6E2B2` | `#FFE08A` | خلفية `#FFE08A` | `#102625` |
| داكن عادية/مضيئة | `#F2C230` | `#FFE08A` | خلفية `#F2C230` | `#102625` |
| داكن مركز | `#A6E2B2` | `#FFFFFF` | خلفية `#F2C230` | `#102625` |

- التباين على الخلفيات الجديدة: نهاري عادية عبر كل التعبئات ≥5.62 للطي/الفتح؛ نهاري مضيئة `#CBD5E1`: 4.94/4.66؛ نهاري مركز `#1E3A8A`: 6.98/8.03؛ داكن عادية عبر كل التعبئات ≥7.84/10.19؛ داكن مضيئة `#334155`: 6.18/8.03؛ داكن مركز `#4F46E5`: 4.23/6.29. رمز المؤشر مقابل دائرته: 5.37 نهاري و9.45 داكن؛ لون الأيقونة يختلف عن لون النص. تبقى المفاتيح `tree-card-collapse-<occurrenceId>` و`tree-collapsed-indicator-<occurrenceId>` و48×48 وSemantics والمواضع `PositionedDirectional`.

### 5.5 حواف الشجرة (تُمرر صريحة من `tree_panel.dart` إلى `TreeEdgePainter` المحمي)

| الرمز | نهاري | داكن |
|---|---|---|
| `parentColor` (حالية/بيولوجية) | `#014242` (9.17) | `#A6E2B2` (8.85) |
| `unionColor` (الزواج) | `#4F3B00` (8.70 معتم؛ 3.20 بعد شفافية 0.6) | `#FFE08A` (10.19 معتم؛ 4.73 بعد 0.6) |
| `nonLineageColor` (متقطع) | `#475569` (6.15) | `#A9C3BC` (7.02) |
| `highlightColor` (المسار المضاء) | `#3730A3` (8.06) | `#FDE68A` (10.55) |

- `edge_painter.dart` يطبّق `unionColor.withValues(alpha: 0.6)` على الزيجات المنتهية فقط؛ لذلك `#7A5A00` النهاري القديم يفشل بعد الشفافية (أدنى 2.48 على `#E0E7FF`) ورُفض. كل القيم أعلاه محسوبة فوق وقفات التدرج الثلاث والتعبئات العشر لكل ثيم، وتُختبر القيم الفعلية بعد الشفافية لا القيمة الخام. يُمنع تمرير `colors.outline` (`#E2E8F0`) أو `colors.secondary` (`#06B6D4`) لحافة غير مرئية.

## 6. التبديل السهل بين ألوان البطاقات

### 6.1 النموذج والتخزين

- `AppPreferences` تضيف `cardPalette` (افتراضي `CardColorPalette.auto`) ضمن `lib/app/app_preferences.dart`؛ `copyWith` و`==` و`hashCode` و`toString` تشملها.
- `toJson()` يعيد `Map<String, String>` بالمفاتيح `language` و`themeMode` و`cardPalette` (قيم `enum.name`)؛ يبقى `PreferencesStore` الحالي محميًا بلا تغيير مخطط أو `lib/data/`.
- `fromJson(Map<String, dynamic>)` متسامح تمامًا: يتحقق `is String` لكل حقل على حدة؛ المفقود/`null`/الرقم/القائمة/الخريطة/القيمة غير المعروفة يعيد ذلك الحقل إلى افتراضيه (`system` للغة، `system` للثيم، `auto` للوحة) مع الحفاظ على الحقول الأخرى الصالحة. أمثلة إلزامية: `{language: 'english', themeMode: 'light', cardPalette: 42}` → الإنجليزية/النهاري/auto؛ `{language: [], themeMode: {'x': 1}, cardPalette: null}` → system/system/auto؛ `{language: 'english', themeMode: 'dark', cardPalette: 'teal'}` → القيم الثلاث كما هي؛ `cardPalette: 'unknown'` → auto.
- `AppPreferencesController`: getter `cardPalette` و`setCardPalette(CardColorPalette)`؛ لا إشعار ولا كتابة عند القيمة نفسها، وإشعار واحد وكتابة `PreferencesStore` عند التغيير. `load` يحفظ التفضيلات الصالحة. `bootstrap.dart` يفصل `try` المستودع عن `try` التفضيلات عبر دالة قابلة للاختبار؛ فشل أحدهما لا يلغي الآخر؛ في debug يبقى `runApp(const NasabApp())` بالافتراضي auto.
- `NasabApp`: يبني `theme`/`darkTheme` من `AppTheme.buildTheme(brightness, _preferences.cardPalette)` داخل `ListenableBuilder`؛ تغيير اللوحة يعيد بناء `MaterialApp` فورًا مع الحفاظ على حالة `AppShell`/`IndexedStack`/الشجرة لأن شجرة الودجات لا تُستبدل. شاشة التحميل `MaterialApp` تحمل الثيم واللغة والخلفية §4.3.

### 6.2 صفحة الإعدادات

- تُضاف بعد قسم المظهر (`theme-*`) وقبل قسم اللغة (`language-*`) `_SettingsSection` جديدة بمفتاح/عنوان `settingsCardPaletteSection` وأيقونة `Icons.palette_rounded`، بطاقة عادية بفهرس محلي 1 (المظهر 0، ألوان البطاقات 1، اللغة 2).
- داخل القسم: نص وصفي `settingsCardPaletteDescription`، ثم `Wrap(spacing: 8, runSpacing: 8)` فيه 11 عنصرًا بهذا الترتيب: «تلقائي» ثم الفهارس 0..9. ترتيب `Wrap` يتبع اتجاه القراءة RTL/LTR تلقائيًا.
- كل عنصر:
  - `Semantics(button: true, selected: isSelected, label: paletteLabel, excludeSemantics: true, onTap: ...)` و`Material(color: transparent)` + `InkWell(key: ValueKey('card-palette-auto')` أو `ValueKey('card-palette-$index')`، `borderRadius: 14`، `onTap` يستدعي `preferences.setCardPalette(...)` بلمسة واحدة).
  - `ConstrainedBox(minWidth: 76, minHeight: 72)` بحشوة 8، داخله معاينة 40×28 بحافة 8 (تلقائي: ثلاث شرائط أفقية بألوان 0/1/7 النهارية أو الداكنة مع نقطة `content`؛ لوحة k: خلفية `fill[k]` وحد 2 `cardBorder` ونقطة دائرية 12 بلون `content[k]`)، ثم تسمية محلية بخط `labelSmall` بلون `ink`، `maxLines: 2`، `softWrap: true`، بلا عرض ثابت يمنع الالتفاف.
  - حد العنصر: 2 `primary` عند التحديد و1 `#64748B` نهاري / `#94A3B8` داكن عند عدمه، حافة 14، خلفية `selectedTint` عند التحديد و`surface` عند عدمه؛ أيقونة تحقق 16 `primary` تظهر عند التحديد. التباين: `#4F46E5` على `#EEF2FF` 5.62، `#64748B` على `#FFFFFF` 4.76، `#A5B4FC` على `#1E1B4B` 8.02، `#94A3B8` على `#111827` 6.92.
  - الهدف ≥48×48، ويعمل على `320×640` مع `textScaleFactor = 2.0` بالعربية والإنجليزية دون تجاوز أفقي أو رأسي؛ يلتف النص ويكبر العنصر رأسياً.
- عند اللمس: تتحدث البطاقات العادية فورًا في كل الشاشات (الشجرة، الأفراد، أشجاري، الملف، العلاقات، الإعدادات، النسخ/الاستعادة/التصدير) مع بقاء المركز/المضيء/الدلالي وحوارات/أوراق الأسطح الخارجية كما هي؛ تُحفظ القيمة في ملف التفضيلات وتظل بعد إعادة التشغيل.

### 6.3 نصوص ARB الجديدة (تُولد بـ`flutter gen-l10n --format` فقط)

| المفتاح | العربية | English |
|---|---|---|
| `settingsCardPaletteSection` | ألوان البطاقات | Card colors |
| `settingsCardPaletteDescription` | اختر لونًا موحدًا للبطاقات العادية أو اتركه تلقائيًا لتنويعها. | Pick one color for normal cards or keep Auto to vary them. |
| `settingsCardPaletteAuto` | تلقائي | Auto |
| `settingsCardPaletteGreen` | أخضر | Green |
| `settingsCardPalettePurple` | بنفسجي | Purple |
| `settingsCardPaletteOrange` | برتقالي | Orange |
| `settingsCardPalettePink` | وردي | Pink |
| `settingsCardPaletteCyan` | سماوي | Cyan |
| `settingsCardPaletteBlue` | أزرق | Blue |
| `settingsCardPaletteIndigo` | نيلي | Indigo |
| `settingsCardPaletteAmber` | كهرماني | Amber |
| `settingsCardPaletteTeal` | فيروزي | Teal |
| `settingsCardPaletteLime` | ليموني | Lime |

## 7. النطاق والملفات

### 7.1 ملفات جديدة في `lib/shared/design/` (المجلد الوحيد المعفى من حماية `lib/shared/`)

- `app_design_tokens.dart`: كل ثوابت §3 و§5 (أسطح، لوحات، دلالية، حواف، ظلال، أنصاف أقطار، `AppDesignTokens`).
- `card_palette.dart`: `CardColorPalette` و`CardPaletteResolver` (FNV-1a والدلالات).
- `app_design_colors.dart`: `AppDesignColors extends ThemeExtension<AppDesignColors>` مع `of(context)` و`copyWith`/`lerp` و`light(palette)`/`dark(palette)`.
- `app_background.dart`: `AppBackground` والتوهجات والسحب.
- `app_surfaces.dart`: `AppPageShell`، `AppSheetSurface`، `AppDialogShell`، `AppCard`، `AppDecoCircle`، `AppIconChip`.
- `app_design.dart`: barrel يصدّر الملفات الخمسة السابقة.

### 7.2 ملفات قائمة مسموح تعديلها (بصري فقط)

- `lib/app/theme/app_theme.dart` (إعادة بناء الثيم وكل المكوّنات من رموز shared/design)؛ `lib/app/theme/app_colors.dart` لا يُعدّل ويبقى للثوابت القديمة المستعملة في `section_placeholder.dart`.
- `lib/app/app_preferences.dart`، `lib/app/bootstrap.dart`، `lib/app/nasab_app.dart`، `lib/app/app_shell.dart`، `lib/app/settings_page.dart`، `lib/app/routing/app_router.dart` (تمرير `paintBackground` والغلاف البصري فقط)، `lib/app/restore_flow.dart` (غلاف الورقة الشفاف فقط).
- `lib/features/tree/widgets/tree_panel.dart`، `lib/features/tree/widgets/explain_target_picker.dart`، `lib/features/tree/view/tree_screen.dart` (عرض/غلاف/شريط/حواف فقط؛ لا `state/` ولا `navigation/` ولا `rendering/`).
- `lib/features/people/view/people_screen.dart`، `lib/features/people/widgets/people_panel.dart`.
- `lib/features/trees/view/start_screen.dart`، `lib/features/trees/view/trees_screen.dart`، `lib/features/trees/widgets/new_tree_dialog.dart`، `lib/features/trees/widgets/tree_name_form.dart`.
- `lib/features/person/view/person_screen.dart`.
- `lib/features/relationships/view/relationships_screen.dart` و`lib/features/relationships/widgets/relationship_explanation_panel.dart`، `existing_person_picker.dart`، `other_parent_section.dart`، `same_other_parent_suggestion_card.dart`، `shared_parent_section.dart`، `spouse_shortcut_buttons.dart`.
- الاستثناء البصري المذكور في §2.1: `lib/features/backup/view/backup_screen.dart`، `lib/features/backup/view/restore_screen.dart`، `lib/features/export/view/export_screen.dart`.
- `lib/l10n/app_ar.arb` و`lib/l10n/app_en.arb` والملفات المولدة عبر `flutter gen-l10n --format` فقط.
- الاختبارات الجديدة/المحدثة، `docs/decisions/0036-vocas-theme-and-card-palettes.md`، `docs/FileMap.md` (يُضاف صف `lib/shared/design/` وتصحح صفوف `lib/app/theme/` وbackup/restore/export وsettings القديمة لتطابق الواقع)، و`Plan.md`.

### 7.3 محمي (يُمنع تعديله)

`pubspec.yaml`، `pubspec.lock`، `android/`، `qa/`، `docs/Nasab*.md`، `assets/`، `lib/data/` (بما فيه `preferences_store.dart`)، `lib/domain/`، `lib/application/`، `lib/core/`، `lib/platform/`، كل `lib/shared/**` القائم عدا الجديد `lib/shared/design/**`، `lib/features/tree/state/`، `lib/features/tree/navigation/`، `lib/features/tree/rendering/`، `lib/features/backup/state/` و`lib/features/backup/widgets/`، `lib/features/export/state/` و`lib/features/export/widgets/`، كل حالات الميزات الأخرى، `docs/decisions/0001…0035`، `AGENTS.md`، `README.md`، `.gitattributes`، ومشروع Vocas كله. لا اعتماديات جديدة ولا سجلات/تحليلات ولا بيانات حقيقية ولا تغيير في منطق القرابة/التخطيط/التخزين/النصوص الوظيفية.

## 8. الاختبارات ومعايير القبول

### 8.1 أحمر ثم أخضر واختبارات جديدة

- يُكتب أولًا اختبار انحدار فاشل (على الأقل `test/shared/design/app_design_tokens_test.dart` و`test/shared/design/card_palette_test.dart`) ويُسجَّل أمره وخرجه الأحمر الفعلي في سجل `Plan.md` قبل تعديل كود التطبيق، ثم يُصلح حتى يمر. لا `skip` ولا تعديل اختبار قائم لإخفاء فشل.
- `test/shared/design/app_design_tokens_test.dart`:
  - قيم Vocas الحرفية للثيمين: `ColorScheme`، `scaffoldBackgroundColor`، `canvasColor`، `AppBarTheme`، `DialogThemeData`، `BottomSheetThemeData`، `SnackBarThemeData`، `PopupMenuThemeData`، `ProgressIndicatorThemeData`، `DividerThemeData`، `IconThemeData`، `RadioThemeData`، `InputDecorationTheme`، `FilledButtonThemeData`، `OutlinedButtonThemeData`، `TextButtonThemeData`، `CardThemeData`، `NavigationBarThemeData`، و`Tajawal` في كل الأنماط؛ وتحقّق أن `AppTheme.light == buildTheme(Brightness.light, CardColorPalette.auto)` و`AppTheme.dark` كذلك.
  - مصفوفة 11 نمطًا × الثيمين (auto + عشرة): لكل نمط بناء `AppTheme.buildTheme` وفحص كل بطاقات `auto` العشرة (الفهرس 0..9) واللوحة المختارة: عنوان ≥4.5، ثانوي ≥4.5، أيقونة/محتوى ≥4.5 على التعبئة، شريحة أيقونة ≥3، والحدود الدلالية والأيقونات ≥3. تُحسب النسب من `Color.computeLuminance` مباشرة لا من الثوابت.
  - بطاقات المحتوى الدلالية السبعة في الثيمين (بما فيها Neutral وIndigo المركّبان فوق وقفات التدرج الثلاث): حد ≥3 ونص ≥4.5؛ و`brandNavy`/`brandNavyFill`/`translationGreen`/`expression*`/`keyTermChip` وفق §3.2.
  - بطاقات الشجرة: الحالات الثلاث في الثيمين (النصوص والشارة والحدود ≥ المتطلبات)، كل تعبئات `auto` العشرة واللوحات العشر للحالة العادية، الثوابت الحرفية للظلال ونصف القطر، أخفّ من ظل Vocas العام، وغياب `AppIconChip`/`AppDecoCircle`/الحشوة 16/نصف القطر 26 عن بطاقة الشجرة، وألوان الفروع §5.4 وتباينها ≥3 على كل حالة وثيم ولكل التعبئات في العادية.
  - حواف الشجرة: القيمة الفعلية لـ`parent`/`union`/`nonLineage`/`highlight` في الثيمين مع محاكاة `unionColor.withValues(alpha: 0.6)` للزيجة المنتهية فوق وقفات الصفحة الثلاث والتعبئات العشر؛ ≥3 لكل حالة؛ ورفض `#7A5A00` النهاري القديم.
  - اختبارات بصمة مرجعية لعقود Vocas (`hub_card.dart`/`article_card.dart`/`theme_mode_selector.dart`) تثبت القيم المنقولة: `appCardDecoration` (الحافة 26 والحد 2 والظلان)، أحجام `AppIconChip` 56/29 و64/32، `AppDecoCircle` 96/80/72، حبة `theme_mode_selector` (اختيار `selectedTint`/`fieldFill` وحد 1.5 مقابل 1)؛ دون قراءة مجلد Vocas في الاختبار كي يعمل CI بلا المرجع الخارجي.
- `test/shared/design/card_palette_test.dart`: قيم `enum` وأسماؤها، `auto` افتراضي، متجهات FNV-1a العشرة المذكورة (بما فيها العربية)، ثبات الفهرس عبر عكس القوائم/ترتيب الإدخال/تغيير المركز/تكرار الشخص، فهرس البطاقات غير الشخصية (محلي أو 0)، تباين اللوحات المختارة، وعدم استعمال `String.hashCode`.
- `test/shared/design/app_background_test.dart`: تدرج `AppBackground` وتوقفاته وألوانه في الثيمين، نصف قطر التوهج عند عرض 360 (`300`) و800 (`400`)، مواضع التوهجين والسحابتين ومقاسات `s`، `IgnorePointer`، غياب `BackdropFilter` و`AnimationController`/`Animated*`، و`PositionedDirectional` وانعكاس RTL/LTR، وغياب النجوم/اللؤلؤ.
- `test/app/app_preferences_test.dart` (تحديث وتوسيع): الافتراضي `auto`، `copyWith`/`==`/`hashCode`/`toString`، `toJson` بالمفاتيح الثلاثة، مصفوفة `fromJson` المتسامحة (مفقود/مجهول/`null`/رقم/قائمة/خريطة/قيمة غير معروفة مع حفظ الصالح)، `setCardPalette` لا يشعر عند التكرار ويشعر مرة ويكتب عند التغيير، الحفظ وإعادة التحميل، وعدم تأثر التفضيلات بحذف الأشجار/النسخ/الاستعادة.
- `test/app/app_theme_test.dart` (إعادة كتابة مقصودة): قيم §3 الحرفية، كل مكوّنات §3.3، ثوابت `AppTheme.light/dark`، رفض `#A6D2EE` و`#071A1A` القديمتين، وتوازن `Tajawal` ونجاح اختبارات التباين المحدثة دون حذف تأكيد.
- `test/app/settings_page_test.dart` (جديد): وجود القسم بعد `theme-*` وقبل `language-*`، المفاتيح `card-palette-auto` و`card-palette-0..9`، `Semantics(button/selected/label)`، هدف ≥48×48، لمسة واحدة تطبق فورًا وتكتب في المخزن، `Wrap` ينعكس RTL/LTR، `320×640` مع 200% عربي/إنجليزي وثيمين بلا تجاوز، وتغير تعبئة بطاقة عادية وعدم تغير بطاقة المركز/المضيئة/الدلالية/غلاف الحوار والورقة.
- `test/app/bootstrap_test.dart` (جديد): فصل فشل المستودع عن فشل التفضيلات عبر دالة الحقن؛ فشل أحدهما يبقي الآخر؛ نجاح الاثنين؛ وضع debug.
- `test/app/nasab_app_test.dart` (تحديث): شاشة التحميل بالثيم/اللغة/`AppBackground` و`CircularProgressIndicator` بلون `primary`؛ شريط التنقل الجديد (التدرج، الحد العلوي، الظلال، حبة `nav-pill-<destination>` بالتدرج والحد والظل، ألوان النص/الأيقونة، الوجهات الأربع والمفاتيح و48dp)؛ الخلفية على التبويبات الأربع والبشرة؛ الحوارات بأغلفة §3.3؛ تغيير اللوحة من الإعدادات يعيد بناء الثيم فورًا ويحفظ الحالة والتبويب والتمرير.
- `test/features/tree/tree_light_theme_test.dart` و`tree_person_card_theme_test.dart` (تحديث مقصود): القيم الجديدة للحالات الثلاث والفروع والحدود والظلال والتباين، `148×88`، قصّ F7، غياب `PersonAvatar`/الشرح/الاستفهام، بقاء `tree-explain` والمنتقي و`tree-accessible-*` و`Semantics`، وبقاء كل مفاتيح U05/U06؛ `tree_edges_theme_test.dart` (جديد) للحواف بعد الشفافية.
- `test/features/tree/tree_screen_test.dart`، `tree_navigation_screen_test.dart`، `tree_explanation_trigger_test.dart`، `f7_composed_path_ui_test.dart`، `f15_mixed_collateral_ui_test.dart`، `tree_options_menu_test.dart`: تحديث الخطوات/اللقطات اللونية فقط مع إبقاء تأكيدات السلوك (لمس البطاقة، المركز، الطي/التوسيع، المنتقي، الشرح، قصّ F7، التسميات) حرفية.
- `test/features/people/people_screen_test.dart`، `test/features/trees/start_screen_test.dart`، `trees_screen_test.dart`، `test/features/person/person_profile_screen_test.dart`، `test/features/relationships/*_test.dart`، `test/app/people_app_test.dart`، `person_profile_app_test.dart`، `add_relative_app_test.dart`، `app_router_test.dart`، `test/app/l10n_test.dart`: تحديث توقعات البطاقات/الخلفيات/الحوارات/الأوراق ومفاتيح ARB الجديدة دون إضعاف أي تأكيد سلوكي أو إتاحي؛ واختبارات جديدة إن لزم لبطاقات الإعدادات/النسخ/التصدير تُظهر `AppBackground` و`AppSheetSurface` وتُبقي المفاتيح.
- اختبارات 320×640 و200% للعربية/الإنجليزية RTL/LTR في الثيمين لكل الشاشات والحوارات والأوراق والمنتقي ومبدّل اللوحات، مع `tester.takeException() == null` وغياب أي تجاوز.
- يبقى `test/architecture/import_boundaries_test.dart` دون تعديل وينجح؛ يجب ألا يستورد `lib/shared/design/` أي شيء من `app/` أو `features/` أو `dart:io`.

### 8.2 أوامر التحقق النهائية (تُسجَّل النتائج الفعلية في سجل المحاولة)

1. `flutter --version` و`flutter pub get --enforce-lockfile`.
2. `flutter gen-l10n --format` (بعد إضافة مفاتيح ARB؛ يُحفظ الناتج ولا يُحرر يدويًا).
3. `dart format --output=none --set-exit-if-changed lib test`.
4. `flutter analyze --no-pub` ← «No issues found!».
5. `flutter test --no-pub test/architecture/import_boundaries_test.dart`.
6. الاختبارات الموجهة الجديدة والمحدثة ثم `flutter test --no-pub --concurrency=1` الكامل.
7. `flutter build apk --debug --no-pub`.
8. `git diff --check`؛ وفحص `git diff --name-only` للتأكد من عدم مسّ أي ملف محمي ومن استثناءات §2.1 وحدها؛ والتحقق من بصمتي `assets/icon.jpg` و`qa/family.json` بالقيم أعلاه.
9. التحقق قبل التنفيذ وبعده من `git -C C:\Users\PNN\Downloads\vocas rev-parse HEAD` (`7422b6395a5255d1e5f5d7890ba2f8bbafa264f4`) و`status --porcelain` (` M lib/l10n/app_localizations.dart` فقط) وبصمات الملفات العشرة في §1.
10. تحديث `docs/FileMap.md` و`Plan.md` (حالة F17 وسجل المحاولة)، ثم التزام يبدأ بـ`F17:` ودفعه فورًا إلى `origin/main` والتحقق من `git rev-parse HEAD == git ls-remote origin refs/heads/main`؛ ثم دفع تحديث `Plan.md` والتحقق مرة أخرى.

### 8.3 الفحوص المتوقفة

- P01/P02 (الأداء على جهاز حقيقي) وTalkBack على هاتف فعلي وW03 (نسخة نظيفة/فحص الخصوصية إن لم يُنفَّذ) تبقى **BLOCKED** ما لم يتوفر جهاز/فحص فعلي؛ لا يُدّعى نجاحها من اختبارات Widget. لا تغيير في الحزم أو SDK أو Gradle أو JDK أو `android/` أو التخزين أو المخطط أو بيانات العائلة.

## 9. البدائل المرفوضة

- استيراد Vocas كحزمة أو نسخ اعتمادياته أو تعديل ملفاته: مرفوض؛ القراءة فقط.
- إبقاء `onSurfaceVariant #64748B` أو `vocasAccent` النهاري للأيقونات/النصوص على البطاقات: يفشل 3:1/4.5؛ رُفض بالرموز المقاسة في §3.
- `#7A5A00` النهاري لحافة الزواج مع شفافية 0.6 أو `colors.outline` للحواف: غير مرئي؛ رُفض بـ`#4F3B00` و`#475569`.
- استخدام `#818CF8` كنص/رمز عبر كل التعبئات الداكنة: يفشل على `#2A3412` (4.40)؛ رُفض بـ`#A5B4FC` (6.59).
- تلوين أغلفة الحوارات والأوراق بلوحة البطاقات أو جعلها `Card` عادية: يخالف فصل Vocas بين الأسطح والبطاقات؛ مرفوض.
- تطبيق قياسات بطاقات Vocas (الحشوة 16، الحافة 26، شريحة الأيقونة، الدائرة الزخرفية، ظل 45) على بطاقة الشجرة `148×88`: يكسر F7/P01؛ مرفوض صراحةً.
- إبقاء `String.hashCode` أو ترتيب الرسم لتوزيع `auto`: غير حتمي؛ مرفوض بـFNV-1a.
- إبقاء `try` واحد في `bootstrap.dart` أو شاشة تحميل بثيم افتراضي: يفقد التفضيلات/المظهر؛ مرفوض.
- تعديل `0034` أو أي وثيقة مرجعية أو اختبار معماري أو إضعاف/`skip` أي تأكيد سلوكي: مرفوض.

## 10. التراجع

إرجاع ملفات `lib/shared/design/` (حذفها)، `lib/app/theme/app_theme.dart`، `lib/app/app_preferences.dart`، `lib/app/bootstrap.dart`، `lib/app/nasab_app.dart`، `lib/app/app_shell.dart`، `lib/app/settings_page.dart`، `lib/app/routing/app_router.dart`، `lib/app/restore_flow.dart`، وملفات `lib/features/` المذكورة في §7.2 إلى حالة ما قبل F17، وإعادة توليد l10n من ARB السابق أو استرجاعه، وحذف الاختبارات الجديدة وإرجاع تحديثات الاختبارات القائمة، وحذف `0036` وإرجاع `docs/FileMap.md` و`Plan.md`. لا تغيير في البيانات أو التفضيلات المخزنة أو الحزم أو الملفات المحمية. تنبيه: تفضيل `cardPalette` المضاف إلى ملف التفضيلات يُهمَل بأمان عند التراجع لأن `fromJson` القديم يتجاهل المفاتيح غير المعروفة.

## 11. سجل التنفيذ والتحقق (2026-12-31، UTC+0)

- نُفّذ البند F17 وفق هذا السجل في Windows 11 مع Flutter 3.50.2 (revision 7ba05ddf9b، engine 243fd89367) وDart 3.14.2، دون أي تعديل على Vocas أو الاعتماديات أو SDK/Gradle/JDK أو `android/` أو `qa/` أو `assets/` أو `lib/data/` أو `lib/domain/` أو `lib/application/` أو `lib/core/` أو `lib/platform/` أو `lib/shared/**` القائم أو القرارات 0001–0035 أو التخزين أو منطق القرابة/التخطيط/النصوص الوظيفية. بقيت بصمتا `assets/icon.jpg` (`1853C92602794A77205A0CA88E0BEC182160DE6A92631958165B80DB0E2A942F`) و`qa/family.json` (`7CCC331ECC6A181B37761A9305093A16E75DB99888AE1F10BAB7F25FC1EE7064`) كما هما، وبقي Vocas عند `7422b6395a5255d1e5f5d7890ba2f8bbafa264f4` بحالة ` M lib/l10n/app_localizations.dart` فقط وببصمات ملفاته العشرة المذكورة في §1 دون تغيير.
- جديد `lib/shared/design/`: `app_design_tokens.dart` (قيم §3 و§5 الحرفية)، `card_palette.dart` (`CardColorPalette` والعشرة أنماط و`CardPaletteResolver` مع FNV-1a 32-bit)، `app_design_colors.dart` (`AppDesignColors` كامتداد ثيم مع `of/copyWith/lerp/==/hashCode`)، `app_background.dart` (`AppBackground` بالتدرج والتوهجين والسحابتين و`PositionedDirectional` و`IgnorePointer` بلا حركة أو `BackdropFilter`)، `app_surfaces.dart` (`AppPageShell`، `AppSheetSurface`، `AppDialogShell`، `AppCard`، `AppDecoCircle`، `AppIconChip`، `appCardDecoration`، `appDialogShellDecoration`)، و`app_design.dart` كـbarrel. أُعيد بناء `AppTheme.buildTheme(Brightness, CardColorPalette)` مع ذاكرة لكل زوج (سطوع، لوحة) وبقيم ColorScheme والمكوّنات الحرفية، وبقي `AppTheme.light/dark` لـ`auto` و`app_colors.dart` دون تعديل.
- رُبطت اللوحة بـ`AppPreferences.cardPalette` (افتراضي `auto`، `toJson` بالمفاتيح الثلاثة، `fromJson` متسامح لكل حقل على حدة، `setCardPalette` بلا إشعار عند التكرار ومع إشعار وكتابة عند التغيير)، وفُصل `initializeAppServices` في `bootstrap.dart` عن فشل المستودع والتفضيلات، وصارت شاشة تحميل `NasabApp` بالثيم واللغة والخلفية و`CircularProgressIndicator` بلون `primary`. أُضيف مبدّل «تلقائي + عشرة ألوان» في `SettingsPage` بمفاتيح `card-palette-auto` و`card-palette-0..9` و`Semantics` وهدف ≥48×48 و`Wrap` ينعكس RTL/LTR ومفاتيح ARB الثلاثة عشر المولدة عبر `flutter gen-l10n --format` فقط.
- طُبّق `AppPageShell`/`AppSheetSurface`/`AppDialogShell`/`AppCard` على شاشات الشجرة والأفراد وأشجاري والبداية والإعدادات والملف والعلاقات والمنتقيات والنسخ والاستعادة والتصدير والاستثناء البصري لملفات العرض الثلاثة فقط. شريط التنقل السفلي صار بغلاف متدرج وحافة 28 وحد 2 وظلين وحبة `nav-pill-<destination>`؛ وبطاقة الشجرة حافظت على `148×88` ونصف القطر 14 وقصّ F7 وغياب الصورة الرمزية وأيقونة الشرح مع إبقاء أيقونات الطي/الفتح/المؤشر بألوان §5.4؛ والحواف تُمرَّر صريحة من `tree_panel.dart` إلى `TreeEdgePainter`؛ وشريط أدوات الشجرة صار `StadiumBorder` متدرجًا بحد وظل §3.3.
- ملاحظات تنفيذ: يستعمل `AppCard` `StackFit.passthrough` و`Material` شفافًا ليعمل `InkWell`/`ListTile` بعرض كامل؛ ويلف `AppDialogShell` محتواه بتمرير لتفادي الفيض على 320×640 عند 200%؛ وأُبقي ارتفاع `titleMedium` على 1.3 للحفاظ على قياسات رأس شاشة الشجرة القائمة في اختبارات السلوك.
- الاختبار الأحمر الأول (قبل تعديل كود التطبيق): أُضيفت اختبارات الرموز والخلفية واللوحة والحواف ثم فشل التصريف برسالة «Error when reading 'lib/shared/design/app_design.dart': The system cannot find the path specified» و«Undefined name CardColorPalette/CardPaletteResolver/AppDesignColors/AppDesignTokens» (رمز الخروج 1)، وسُجّل في `Plan.md`.
- التحقق النهائي: `flutter pub get --enforce-lockfile` ← «Got dependencies!» دون تغيير القفل؛ `flutter gen-l10n --format` ← نجاح؛ `dart format --output=none --set-exit-if-changed lib test` ← «Formatted 259 files (0 changed)»؛ `flutter analyze --no-pub` ← «No issues found!»؛ `flutter test --no-pub test/architecture/import_boundaries_test.dart` ← «+19: All tests passed!»؛ الاختبارات الجديدة/المحدّثة الموجهة ناجحة؛ `flutter test --no-pub --concurrency=1` الكامل ← «+861: All tests passed!» (5:11)؛ `git diff --check` نظيف؛ لا تغيير في أي مسار محمي. بناء تجريبي: `flutter build apk --debug --no-pub` ← نجاح (‏177,887,075 بايت، SHA-256 ‏`804B5E103676F0A31198546E8FB5E0BB2536AFAC69D9F6DCA7103577AEF7DDA2`). بناء Release نظيف: `flutter clean` ثم `flutter pub get --enforce-lockfile` ثم `flutter build apk --release` ← «√ Built build\app\outputs\flutter-apk\app-release.apk (63.2MB)» (‏164.8 ثانية، ‏66,276,044 بايت، SHA-256 ‏`8A71E552AF29D79AF58BD288F7E10A6984DD4EEF16BD21259950FB1432654A42`) ونُسخت إلى `C:\Users\PNN\Downloads\nasab-release.apk` بالحجم والبصمة نفسيهما؛ `aapt2 dump badging` ← `package: name='com.example.nasab' versionCode='1' versionName='1.0.0'` و`minSdkVersion:'24'` و`targetSdkVersion:'36'` و`application-label:'Nasab'`؛ `apksigner verify --print-certs` ← `CN=Android Debug` (SHA-256 ‏`cb58e6be9cf284a65318136e3afc29f8c92368b480b397a9fb23b3b897658bef`) لأن `android/key.properties` غير موجود؛ النسخة صالحة للتجربة على الهاتف فقط وليست للتوقيع الإنتاجي أو النشر على المتجر؛ `adb devices -l` ← لا أجهزة موصولة. فحوص P01/P02 وTalkBack على هاتف فعلي وW03 تبقى BLOCKED لعدم توفر جهاز/فحص فعلي ولم يُدَّعَ نجاحها من اختبارات Widget.

## 12. متابعة F17 (2026-12-31، UTC+0)

- العيب والإصلاح: كانت قيم مفاتيح ألوان البطاقات العربية الثلاثة عشر في `app_ar.arb` قد كُتبت حرفيًا كعلامات استفهام `?` بسبب خطأ ترميز عند إدخالها في التنفيذ الأول، فظهرت «؟؟؟؟» في قسم ألوان البطاقات بالعربية. استُبدلت القيم بالنصوص المعتمدة في §6.3 وأُعيد توليد `app_localizations_ar.dart` بـ`flutter gen-l10n --format`، وأُضيفت اختبارات قيم عربية/إنجليزية صريحة في `test/app/l10n_test.dart` واختبار عرض عربي لقسم ألوان البطاقات في `test/app/settings_page_test.dart` يمنع أي `???`. كما صار الافتراضي في `AppPreferences` هو `AppLanguage.arabic` (مع بقاء خيار «لغة الجهاز» متاحًا) ويرجع `fromJson` إلى العربية عند غياب الحقل أو فساده، مع تحديث `app_preferences_test.dart` و`bootstrap_test.dart` و`nasab_app_test.dart` (اختبار افتراضي العربية على جهاز إنجليزي). صُحِّح أيضًا النص العربي الذي أُدخل مشوّهًا في سجل الاختبار الأحمر بـ`Plan.md` وفي §11 من هذا السجل.
- الاختبار الأحمر قبل الإصلاح: `flutter test --no-pub test/app/l10n_test.dart test/app/app_preferences_test.dart test/app/bootstrap_test.dart test/app/settings_page_test.dart test/app/nasab_app_test.dart` ← «+37 -8: Some tests failed»؛ فشلت توقعات النصوص العربية (القيمة الفعلية `????? ????????`) وتوقعات اللغة الافتراضية (Expected `AppLanguage.arabic` Actual `AppLanguage.system`).
- التحقق بعد الإصلاح: `flutter gen-l10n --format` ← نجاح؛ `dart format --output=none --set-exit-if-changed lib test` ← «Formatted 259 files (0 changed)»؛ `flutter analyze --no-pub` ← «No issues found!»؛ الاختبارات الموجهة الخمسة ← «+45: All tests passed!»؛ `flutter test --no-pub --concurrency=1` الكامل ← «+863: All tests passed!» (4:49)؛ `flutter clean` ثم `flutter pub get --enforce-lockfile` ثم `flutter build apk --release` ← «√ Built build\app\outputs\flutter-apk\app-release.apk (63.2MB)» (115.2 ثانية، ‏66,276,044 بايت، SHA-256 ‏`6D408656FC5C715DF2876F35C8A57FAB272DC479BC5A2F8C4B46DFA5A746E14F`) ونُسخت إلى `C:\Users\PNN\Downloads\nasab-release.apk` بالحجم والبصمة نفسيهما؛ `aapt2 dump badging` ← `package: name='com.example.nasab' versionCode='1' versionName='1.0.0'` و`minSdkVersion:'24'` و`targetSdkVersion:'36'` و`application-label:'Nasab'`؛ `apksigner verify --print-certs` ← `CN=Android Debug` (SHA-256 ‏`cb58e6be9cf284a65318136e3afc29f8c92368b480b397a9fb23b3b897658bef`)؛ `git diff --check` نظيف؛ لم تُمسّ الملفات المحمية ولا Vocas ولا الحزم أو SDK/Gradle/JDK.
