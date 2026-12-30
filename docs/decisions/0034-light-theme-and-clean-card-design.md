# 0034 • F14: تصميم الوضع النهاري الفخم والبطاقات النظيفة

- التاريخ: 2026-12-30 (بعد المراجعة العدائية الثلاثية لبند F14)
- الحالة: **معتمدة كمواصفة ملزمة لـF14**؛ لا يُنفَّذ F14 قبل الرجوع إليها وتطبيق معاييرها.
- يستند إلى: طلب المالك 2026-12-30 وتصحيحه، `Plan.md` F14، `docs/Nasab.md` (الوصف البصري العام)، `docs/Nasab-Audit.md` §٢، `qa/checks.md` U05/U06 وW01/W02/W03، و`docs/decisions/0009` و`0012` و`0013` و`0031` و`0033`.
- ملاحظة أولوية: طلب المالك الصريح له الأولوية على صياغات الوثائق المرجعية القديمة وفق `AGENTS.md` و`Plan.md`؛ لا تُعدَّل الوثائق المرجعية المحمية (`docs/Nasab*.md` و`docs/decisions/0001…0033`) في F14.

## طلب المالك وتصحيحه (ملزمان)

الطلب الأصلي: «الوضع الليلي جيد جدًا لكن الوضع النهاري كلاسيكي وغير جميل لذلك أريد تصميم فخم وعصري للوضع النهاري: الخلفية سماوي فاتح والأيقونات والعناصر في الأسفل فخمة تتناسب مع اللون، الكروت العادية رمادي فاتح جدًا جدًا بدون حدود خارجية للكرت مع ظل خفيف أما كرت المركز الحالي فلون مميز فخم يناسب الثيم الجديد، كذلك لا داعي لأن يظهر في الكرت أي أيقونة ولا حتى إشارة الاستفهام».

التصحيح الصريح: «لا يحب إزالة أيقونات الطي والفرع المطوي بل يحب أن تكون بألوان مميزة للدلالة».

## ١. الخلفية ونطاق الشاشات (نهاري فقط)

- **الوضع النهاري فقط** يستعمل لوحة جديدة مستقلة في `AppColors`؛ لا تتغير أي قيمة من قيم `AppTheme.dark` أو ثوابت `night*` أو الثوابت المشتركة التي يستعملها الداكن (`deepTeal`، `emerald`، `mint`، `gold`، `goldInk`، `goldSoft`، `ivory`، `ink`).
- **الخلفية السماوية الفاتحة موحدة بلا تدرج في خلفيات الشاشات**: `AppColors.daySky = #A6D2EE` لـ`colorScheme.surface` و`scaffoldBackgroundColor` وخلفية `AppBar` وخلفية كل الشاشات الرئيسية (البداية، الشجرة، الأفراد، أشجاري، الإعدادات) والنوافذ والأوراق والحوارات. لا يبقى أي دور `paper*` عاجي مستعمل في الوضع النهاري.
- رموز الخلفية النهارية الملزمة:
  - `daySky = #A6D2EE`؛ `dayOnSurface = #102625`؛ `dayOnSurfaceVariant = #3A4F4B`.
  - `daySurfaceContainerLowest = #FFFFFF`؛ `daySurfaceContainerLow = #E8F4FB`؛ `daySurfaceContainer = #DDF0FA`؛ `daySurfaceContainerHigh = #D2EAF6`؛ `daySurfaceContainerHighest = #C7E4F2`.
  - `dayPrimary = #014242`؛ `dayOnPrimary = #FFFFFF`؛ `dayPrimaryContainer = #CDEAF3`؛ `dayOnPrimaryContainer = #073C4A`.
  - `daySecondary = #7A5A00`؛ `dayOnSecondary = #FFFFFF`؛ `daySecondaryContainer = #FFE08A`؛ `dayOnSecondaryContainer = #102625`.
  - `dayTertiary = #0B5E73`؛ `dayOnTertiary = #FFFFFF`؛ `dayTertiaryContainer = #D5EEF2`؛ `dayOnTertiaryContainer = #0B4C5C`.
  - `dayOutline = #456B7E`؛ `dayOutlineVariant = #5E8AA3`؛ `dayError = #B3261E`؛ `dayOnError = #FFFFFF`؛ `dayErrorContainer = #F9DEDC`؛ `dayOnErrorContainer = #410E0B`.
  - `dayInverseSurface = #0B4C5C`؛ `dayOnInverseSurface = #F4FBFF`؛ `dayInversePrimary = #FFE08A`.
- تدرج الشريط السفلي العائم للشجرة وحده مسموح بين `dayToolbarTop = #F7FCFF` و`dayToolbarBottom = #DDEFFA`؛ لا تدرجات أخرى في الخلفيات.
- **الحواف والأسطح**: اختبار تباين ≥3:1 لألوان حواف الشجرة الأربع مقابل `daySky` وألوان البطاقات الثلاثة: `dayPrimary = #014242` (والدية)، `daySecondary = #7A5A00` (زيجة/إضاءة)، `dayOutline = #456B7E` (غير نسبية)؛ وتُختبر القيم الفعلية التي يمررها `tree_panel.dart` إلى `TreeEdgePainter`.
- **جميع الشاشات**: تُراجع اختبارات الشاشات الرئيسية والنوافذ والأوراق والحوارات بعد تغيير `ColorScheme` (بما فيها حقول الإدخال والفواصل والأزرار والشرائح)، مع تباين نص ≥4.5:1 وحدود تفاعلية ≥3:1، وعدم بقاء أي لون عاجي/زمردي قديم ظاهر في الوضع النهاري.

## ٢. البطاقات وحالاتها (نهاري + تثبيت الداكن)

### ٢.١ البطاقات العادية على كل الشاشات

- **البطاقة العادية** في الوضع النهاري: لون `dayCard = #F7F8FA` (رمادي فاتح جدًا جدًا)، **بلا حد خارجي أصلاً** (`BorderSide.none` في `Material.shape` وفي `CardTheme` وأي `DecoratedBox`/`Container`؛ وليس حدًا شفافًا)، وظل خفيف فقط `dayCardShadow = Color(0x140B2A3A)` بضبابية 12 وإزاحة `(0, 4)`، بلا `BackdropFilter`/ضبابية لكل بطاقة (أداء P01/P02).
- في `TreePersonCard` تُطبَّق الخلفية والظل عبر `DecoratedBox` خارج `Material` (أو ما يضمن ظل `BoxShadow` المحدد) دون تغيير أبعاد البطاقة الثابتة `148×88` ولا إضافة `InkWell` جديد داخل البطاقة؛ يبقى `Material` شفاف الحد (`BorderSide.none`).
- `CardTheme` النهاري: `color = #F7F8FA`، `elevation = 1`، `shadowColor = #140B2A3A`، `surfaceTintColor = transparent`، `shape = RoundedRectangleBorder(radius: 20, side: BorderSide.none)`.
- تُراجع التخصيصات الصريحة للحدود في بطاقات الشاشات النهارية (`people_panel.dart`، `trees_screen.dart`، `relationship_explanation_panel.dart`، وبطاقات `relationships_screen`/`person_screen`/`settings_page`) وتُزال لحدود البطاقات العادية غير النشطة فقط؛ تُبقى حدود/ألوان التحديد والنشاط والخطأ حيث تلزم الإتاحة، وتحدَّث اختبارات تلك الشاشات بقصد.
- تباين البطاقة العادية مع الخلفية السماوية ≥1.5:1 (`#F7F8FA` على `#A6D2EE` = 1.51)، والنص الأساسي ≥4.5:1 (`#102625` على `#F7F8FA` = 14.65)، والنص الثانوي ≥4.5:1 (`#3A4F4B` = 8.23).

### ٢.٢ حالات بطاقة الشجرة الثلاث (أولوية: المركز ثم المضيء ثم العادي)

| الحالة | الخلفية | الحد | الظل | النصوص |
|---|---|---|---|---|
| عادية (نهاري) | `#F7F8FA` | `BorderSide.none` | `#140B2A3A`، blur 12، offset (0,4) | الاسم `#102625`، القرابة والعمر/الحياة `#3A4F4B`، شارة «نفس الشخص» خلفية `#FFE08A` ونص `#102625` |
| مضيئة (`isHighlighted && !isCenter`، نهاري) | `dayHighlighted = #D5EEF2` | `#0B5E73` بسماكة 2.4 | نفس ظل العادية | الاسم `#102625`، القرابة والعمر `#3A4F4B`، شارة «نفس الشخص» كما هي |
| المركز (`isCenter`، نهاري، ولو كانت مضيئة) | `dayCenter = #0B4C5C` | ذهبي `dayCenterBorder = #D4A83C` بسماكة 2.4 | `dayCenterShadow = Color(0x260B2A3A)`، blur 14، offset (0,5) | الاسم `#FFFFFF`، القرابة/شارة «المركز الحالي» `#FFFFFF`، العمر/الحياة `#D8ECF5`، شارة «نفس الشخص» خلفية `#FFE08A` ونص `#102625` |

- **يُصلح لون اسم البطاقة**: اسم الشخص لا يستعمل `colors.onSurface` الثابت؛ كل نصوص البطاقة (الاسم، القرابة/«المركز الحالي»، العمر/الحياة، شارة «نفس الشخص»، شارة المركز النصية) تستخدم لون محتوى الحالة العلوية وتُختبر ≥4.5:1 على الخلفية الفعلية في الحالات الثلاث وفي الثيمين، بما في ذلك بطاقة مركز مضيئة.
- الألوان الثلاث للخلفيات متمايزة (`#F7F8FA` ≠ `#D5EEF2` ≠ `#0B4C5C`)، والمضيئة لها حد ظاهر `#0B5E73`، والمركز له حد ذهبي وخلفية داكنة مميزة؛ تبقى شارة المركز النصية و`Semantics(selected: isCenter)` وشارة «نفس الشخص» النصية.
- الحالات في الوضع الليلي تبقى حرفيًا كما هي اليوم: العادية `nightHighest = #1B3D3A` بحد `nightOutlineVariant = #365350` وبلا ظل/ارتفاع، المضيئة `deepTeal = #014242` بحد `mint = #A6E2B2`، المركز `goldInk = #7A5A00` بحد `gold = #F2C230`، ونصوصها الحالية (`nightOnSurface = #EAF4EF`، `nightOnSurfaceVariant = #A9C3BC`، `goldSoft = #FFE08A`، `mintSoft = #D8F1DE`).
- تثبيت `TreeLayout` وهندسة البطاقات: لا يتغير `TreeLayout` ولا أي `NodePosition` ولا مقاس `148×88` ولا تداخل البطاقات ولا سلوك `FittedBox`/النص ذي السطرين/`Tooltip` في F7؛ أي اختلاف في حشوة النص لا يضعف اختبار قصّ F7 (`didExceedMaxLines == true` وارتفاع ≤32.01) ويُحفظ النص الكامل في `Semantics`.

## ٣. أيقونات البطاقة (المسموح والممنوع وألوان الدلالة)

- **يُحذف من `TreePersonCard` نهائيًا**: `PersonAvatar` بكل صوره (بما فيه `photo_camera_front_rounded` عند وجود `photoRef` ومفاتيح `person-avatar-*`) — ويبقى `PersonAvatar` كما هو في ملف الشخص والقائمة البديلة للإتاحة — وزر الشرح ومفتاح `tree-card-explain-<occurrenceId>` وأي أيقونة/إشارة استفهام (`help_outline_rounded` أو بديلها) وأي نص `?`/`؟` وأي `Icon`/`ImageIcon` آخر غير المسموح أدناه.
- **الأيقونات المسموحة داخل/فوق `TreePersonCard` حصرًا** (تبقى كما هي وظيفيًا ومكانيًا ومقاسيًا):
  - زر طي/توسيع الفرع بمفتاح `tree-card-collapse-<occurrenceId>`، هدف 48×48، أيقونة 20: `unfold_less_rounded` عند إمكان الطي (الفرع مفتوح) و`unfold_more_rounded` عند إمكان الفتح (الفرع مطوي)، مع `Semantics(button:true, toggled:isBranchCollapsed)` والتسميات `treeCollapseBranch`/`treeExpandBranch`، ولمسها لا يغيّر المركز ولا يفتح الشرح.
  - مؤشر الفرع المطوي بمفتاح `tree-collapsed-indicator-<occurrenceId>`، أيقونة `account_tree_rounded` حجم 11 داخل دائرة 15، مع `Semantics(label: treeCollapsedBranch)`.
  - تظهر الحالة نفسها على كل نسخ الشخص المتكرر، وتبقى مواضع `PositionedDirectional` (بداية/نهاية RTL/LTR) كما هي.
  - 48×48 هو هدف التخطيط بزوم 100%؛ لا يغيّر F14 سلوك تصغير `FittedBox` عند زوم أقل (تلك حركة تصغير قائمة).
- **جدول ألوان أيقونات الفروع (ملزم)**:

| السياق | أيقونة الطي `unfold_less_rounded` | أيقونة الفتح `unfold_more_rounded` | دائرة المؤشر | رمز المؤشر `account_tree_rounded` |
|---|---|---|---|---|
| نهاري عادية/مضيئة | `#0B5E73` | `#7A5200` | خلفية `#7A5200` | `#FFE08A` |
| نهاري مركز | `#A6E2B2` | `#FFE08A` | خلفية `#FFE08A` | `#102625` |
| داكن عادية/مضيئة | `#F2C230` | `#FFE08A` | خلفية `#F2C230` | `#102625` |
| داكن مركز | `#A6E2B2` | `#FFFFFF` | خلفية `#F2C230` | `#102625` |

  - رموز `AppColors` الجديدة: `branchLightCollapse/Expand/IndicatorBackground/IndicatorForeground`، `branchLightCenterCollapse/Expand/IndicatorBackground/IndicatorForeground`، `branchDarkCollapse/Expand/IndicatorBackground/IndicatorForeground`، `branchDarkCenterCollapse/Expand/IndicatorBackground/IndicatorForeground`؛ لا تُستعمل ألوان نص عادية للأيقونات.
  - كل أيقونة/دائرة تحقق تباين ≥3:1 مع خلفية بطاقتها في كل حالة وثيم، وتباين الرمز مع خلفية الدائرة ≥3:1، ويكون لونها مختلفًا عن لون النص؛ لا يُعتمد على اللون وحده بل على شكل الأيقونة/الموضع و`Semantics`.
  - لا يُضاف `Icon` أو `InkWell` جديد داخل البطاقة؛ يبقى `InkWell` الوحيد للبطاقة هو المسؤول عن لمسة التمركز (`test/features/tree/tree_screen_test.dart` يتحقق من العدد).

## ٤. العناصر السفلية (نهاري فقط)

### ٤.١ شريط التنقل السفلي (`NavigationBar`)

- الإعدادات النهارية الملزمة في `NavigationBarThemeData`: `backgroundColor = dayNavBackground = #EAF5FC`، `indicatorColor = dayNavIndicator = #014242` مع مؤشر حبة/شكل `StadiumBorder`، `surfaceTintColor = transparent`، `elevation = 3`، `shadowColor = #140B2A3A`.
- الألوان: أيقونة المحدد `#FFE08A`، نص المحدد `#0B4C5C` بوزن `w700`، الأيقونة والنص غير المحددين `#3A4F4B` بوزن `w500`؛ التباين: نص المحدد 8.61:1، غير المحدد 7.90:1 على الخلفية، والأيقونة المحددة 8.76:1 على المؤشر، وغير المحددة 7.90:1.
- يبقى `NavigationBar` نفسه والمفتاح `app-navigation` والمفاتيح `nav-<destination>` والأقسام الأربعة وتسمياتها وترتيب RTL/LTR و`SafeArea` وأهداف 48dp؛ لا حاجة لاختراع شريط مخصص إن كفت هذه الثيمات.
- شريط التنقل في الوضع الليلي يبقى حرفيًا كما هو: خلفية `nightLow = #0B2221`، `indicatorColor = goldInk = #7A5A00`، أيقونة المحدد `goldSoft = #FFE08A`، نص المحدد `nightOnSurface = #EAF4EF`، وغير المحدد `nightOnSurfaceVariant = #A9C3BC`، والخط Tajawal.

### ٤.٢ الشريط السفلي العائم لشجرة الشجرة

- النهاري: شكل حبة `StadiumBorder` بلا حد ظاهر (`BorderSide.none`)، خلفية متدرجة `dayToolbarTop = #F7FCFF` → `dayToolbarBottom = #DDEFFA`، ظل `dayToolbarShadow = Color(0x1F0B2A3A)` بضبابية 16 وإزاحة `(0, 6)`، لون العناصر المفعّلة `dayToolbarActive = #014242` (تباين 10.93 على الطرف الفاتح و9.57 على الطرف الغامق)، ولون العناصر المعطّلة `dayToolbarDisabled = #58717F` (تباين واضح ومختلف عن المفعّل)، مع `surfaceTintColor = transparent`.
- يحتفظ الشريط بمفاتيحه وتسمياته وسلوكه (`tree-back`، `tree-zoom-out`، `tree-zoom-level`، `tree-zoom-in`، `tree-accessible-list-toggle`، `tree-return-to-me`، `tree-add-relative`، `tree-open-profile`) وأهداف 48×48، ولا يُقص ظله ولا يغطي البطاقات أو زر إغلاق لوحة الشرح؛ إن اختار المنفذ حشوة رأسية أوضح تُزاد حشوة التمرير السفلي وإزاحة لوحة الشرح بنفس المقدار دون تغيير `TreeLayout` أو هندسة البطاقات، ويُختبر ذلك على 320×640 و200% في العربية/الإنجليزية وRTL/LTR.
- يضاف زر الشرح المثبت `tree-explain` (انظر §٥) خارج منطقة التمرير الأفقي للشريط في بدايته/فتحة مستقلة بحيث يبقى ظاهرًا بالكامل دون تمرير على 320×640 و200%.
- في الوضع الليلي يبقى الشريط حرفيًا كما هو اليوم: `surface` (`night = #071A1A`) بشفافية 0.94، حد `nightOutlineVariant = #365350`، نصف قطر 22، بلا ظل أو تدرج، مع إضافة زر `tree-explain` والمنتقي فقط بألوان الثيم الداكن الحالية.

## ٥. دخول الشرح المستقل U05 (بعد إزالة علامة الاستفهام من البطاقة)

- **المشغل الخارجي**: زر مثبت `tree-explain` في شريط أدوات الشجرة السفلي خارج منطقة التمرير الأفقي، بمقاس 48×48، أيقونة غير استفهام (`Icons.hub_outlined`)، `Tooltip` و`Semantics(button:true, label: relationExplanationButton)`، يظهر فقط عند وجود `explanationPanelBuilder`، ويكون معطّلًا (`Semantics(enabled:false)`) أثناء `isPending` أو غياب اللقطة أو عدم وجود شخص غير المركز.
- **منتقي الأهداف**: لمس `tree-explain` يفتح منتقيًا ظاهرًا بمفتاح `tree-explain-targets` (BottomSheet/حوار) بعنوان جديد `treeExplainTargetsTitle`: «اختر شخصًا لشرح القرابة» / «Choose a person to explain»، وقائمة `ListView.builder` كسولة بمفاتيح `tree-explain-target-<personId>` هدف كل صف ≥48dp و`Semantics` باسم الشخص و`relationExplanationButtonFor(name)` (لضمان بقاء اسم الهدف و«كيف نرتبط» في التسمية الوصفية كما يشترط F7).
- يعرض المنتقي كل شخص غير المركز المتاح في اللقطة الحالية مرة واحدة ولو تكررت بطاقته، بترتيب حتمي: الاسم المطبَّع ثم `PersonId.value`، مع اسم الشخص وقرابته الحالية من منظور المركز إن وُجدت؛ لا يُعرض المركز ولا يفتح شرحًا عليه.
- اختيار صف يستدعي `openExplanation(personId)` ثم يغلق المنتقي دون تغيير المركز أو الطلب أو `TreeLayout` أو مواضع البطاقات؛ ويعمل في كل من العرض المرسوم والقائمة البديلة للإتاحة. الإلغاء/الإغلاق لا يغيّر شيئًا. يُغلق المنتقي تلقائيًا عند تغيير المركز/الشجرة ولا يُفتح شرح على لقطة قديمة؛ يبقى حارس الانتظار القائم في `TreeController`/`TreeScreen` كما هو.
- لا ضغط مطول ولا منطقة لمس مخفية على البطاقة، ولا أيقونة شرح/علامة استفهام على البطاقة؛ بعد إغلاق لوحة الشرح يبقى لمس البطاقة يغيّر المركز فورًا كما كان. تبقى لوحة الشرح الحالية ومفاتيح `relation-explanation-*` والإضاءة والرجوع/الإغلاق كما هي.
- **القائمة البديلة للإتاحة** (`_buildAccessibleList` في `tree_screen.dart`): تبقى أزرار الشرح الخاصة بها (`tree-accessible-explain-<personId>`) تعمل كما هي لأنها ليست بطاقة ولا تخضع لقاعدة إزالة أيقونات البطاقة؛ لا تُحذف ولا تُعتبر مخالفة.
- **مفاتيح l10n الجديدة**: إضافة `treeExplainTargetsTitle` بالعربية والإنجليزية مع بيانات `@` وصفية في `app_ar.arb`/`app_en.arb` وتوليد `lib/l10n/app_localizations*.dart` بـ`flutter gen-l10n --format` فقط؛ تُعاد استخدام النصوص القائمة `relationExplanationButton` و`relationExplanationButtonFor` و`cancelButton` و`relationExplanationClose` دون تغيير قيمها الحالية.

## ٦. الوضع الليلي — قائمة تغييرات مسموحة حصرًا

1. إزالة أيقونة الشرح/علامة الاستفهام و`PersonAvatar` من `TreePersonCard` فقط (نفس قاعدة النهاري).
2. إضافة زر `tree-explain` والمنتقي `tree-explain-targets` بألوان `ColorScheme.dark` الحالية.
3. تغيير ألوان أيقونات الطي/الفتح ومؤشر الفرع المطوي إلى جدول §٣ (لأنها تغيير دلالي مطلوب صريحًا).
4. الحشوة الداخلية اللازمة لإزالة الصورة الرمزية من البطاقة (مع الحفاظ على المقاس 148×88 وعدم كسر F7).
5. **لا تغيير آخر**: تثبت اختبارات بقيم hex حرفية مستقلة (لا تُقرأ من `AppTheme.dark` نفسه) كامل `ColorScheme` الداكن، `scaffoldBackgroundColor`، `AppBarTheme`، `NavigationBarThemeData`، `DividerThemeData`، `RadioThemeData`، `CardThemeData`، وألوان/حدود/ظلال/نصوص بطاقات الشجرة العادية والمركز والمضاءة، وشريط الأدوات الحالي. تُقبل أي زيادة فقط إن أثبت اختبار اللقطة أن القيمة المحفوظة لم تتغير.

## ٧. النطاق والملفات والاختبارات

- **مسموح**: `lib/app/theme/app_colors.dart`، `lib/app/theme/app_theme.dart`، `lib/app/app_shell.dart` عند الحاجة، `lib/features/tree/widgets/tree_panel.dart`، `lib/features/tree/widgets/explain_target_picker.dart` (جديد عند الحاجة، ويُدرج في `docs/FileMap.md`)، `lib/features/tree/view/tree_screen.dart`، وتعديلات عرض محدودة في `lib/features/people/` و`lib/features/trees/` و`lib/features/relationships/` و`lib/features/person/` و`lib/app/settings_page.dart` فقط لتوحيد بطاقات الوضع النهاري العادية/ألوان الثيم دون تغيير سلوكها، `lib/l10n/app_ar.arb` و`app_en.arb` والمولدة عبر `flutter gen-l10n --format` فقط، الاختبارات الجديدة/المحدثة، `docs/decisions/0034-light-theme-and-clean-card-design.md`، `docs/FileMap.md`، و`Plan.md`.
- **اختبارات جديدة ملزمة**: `test/features/tree/tree_light_theme_test.dart` (ألوان الثيم والعناصر السفلية ولقطات الداكن والقيم الحرفية والتباين)، `test/features/tree/tree_person_card_theme_test.dart` (حالات البطاقة الثلاث وألوان أيقونات الفروع وغياب الشرح/الصورة وثبات البقايا والمقاسات وF7)، `test/features/tree/tree_explanation_trigger_test.dart` (زر `tree-explain` والمنتقي وU05 والحالات المعطلة/القديمة والترتيب وRTL/LTR/200%).
- **اختبارات قائمة تُحدَّث بقصد دون إضعاف** (يُمنع `skip` أو حذف/تخفيف أي تأكيد سلوكي أو إتاحي): `test/app/app_theme_test.dart` (لوحة الضوء الجديدة + لقطة الداكن الكاملة)، `test/app/nasab_app_test.dart` (الأسطح الجديدة وزر الشرح الجديد)، `test/features/tree/tree_screen_test.dart` (استبدال `tree-card-explain-*` وعدّ `help_outline_rounded` العالمي بخطوات `tree-explain`/المنتقي، مع إبقاء تأكيد عدم تغيير المركز والمسار والإغماء والإضاءة ولمس البطاقة والطيّ)، `test/features/tree/tree_navigation_screen_test.dart` (الطي/المؤشر والحشو والإزاحة وتفاصيل البطاقة والوصولية)، `test/features/tree/f7_composed_path_ui_test.dart` (نقل تسمية الهدف من داخل البطاقة إلى صف المنتقي مع إبقاء اسم الهدف و«كيف نرتبط»، والحفاظ على اختبار قصّ F7)، `test/app/people_app_test.dart`، `test/app/person_profile_app_test.dart` (تحديث توقع وجود `PersonAvatar` داخل `tree-panel` لأنه يزال من البطاقة، مع بقائه في ملف الشخص والقائمة البديلة)، `test/features/relationships/relationship_explanation_panel_test.dart`، `test/features/people/people_screen_test.dart`، `test/features/trees/trees_screen_test.dart`، `test/features/person/person_profile_screen_test.dart`، و`test/app/l10n_test.dart` (توازن المفاتيح الجديدة). يبقى `test/architecture/import_boundaries_test.dart` دون تعديل وينجح.
- **محمي**: `pubspec.yaml`، `pubspec.lock`، `android/`، `qa/`، `docs/Nasab*.md`، `assets/`، `lib/data/`، `lib/domain/`، `lib/application/`، `lib/core/`، `lib/platform/`، `lib/shared/` (بما فيه `lib/shared/widgets/person_avatar.dart`)، `lib/features/tree/state/`، `lib/features/tree/navigation/`، `lib/features/tree/rendering/`، `lib/features/backup/`، `lib/features/export/`، `docs/decisions/0001…0033`، `AGENTS.md`، `README.md`، `.gitattributes`. لا اعتماديات جديدة ولا تغيير في منطق القرابة/التخطيط/التخزين/البيانات.

## ٨. دليل القبول والفحوص

### ٨.١ اختبار أحمر ثم أخضر (إلزامي)

- يُكتب اختبار انحدار فاشل أولًا ويُسجَّل خرجه الأحمر في سجل `Plan.md` (أمر الاختبار والأخطاء الفعلية)، ثم يُصلح حتى يمر؛ لا يُعدَّل اختبار قائم لإخفاء فشل ولا يُستخدم `skip`.
- القيم الملزمة في الاختبارات: `AppTheme.light.colorScheme.surface == scaffoldBackgroundColor == AppColors.daySky == #A6D2EE`؛ أدوار `surfaceContainer*` و`primary*` و`secondary*` و`tertiary*` و`outline*` بالقيم أعلاه؛ `cardTheme.color == #F7F8FA` و`shape.side == BorderSide.none` و`elevation == 1` و`shadowColor == #140B2A3A`؛ `NavigationBarThemeData` النهارية بالقيم أعلاه؛ القيم الداكنة الحرفية للمقارنة كاملة.
- بطاقات الشجرة: عادية `#F7F8FA` بلا حد وظل `BoxShadow(#140B2A3A, blur 12, offset(0,4))`؛ مضيئة `#D5EEF2` بحد `#0B5E73` 2.4؛ مركز `#0B4C5C` بحد `#D4A83C` 2.4 وظل `#260B2A3A`؛ تباين كل النصوص/الشارات ≥4.5 في الحالات الثلاث والثيمين بما فيها اسم المركز؛ ثبات `TreeLayout` و`148×88` وقصّ F7 و`didExceedMaxLines`.
- لا يوجد داخل/فوق `TreePersonCard` أي `Icon`/`ImageIcon`/`IconButton` لغير `unfold_more_rounded`/`unfold_less_rounded`/`account_tree_rounded` في الحالات المطابقة، ولا `PersonAvatar`/`person-avatar-*` ولا `tree-card-explain-*` ولا `help_outline_rounded` ولا نص `?`/`؟` حتى مع `photoRef`، مع بقاء `tree-card-collapse-*` و`tree-collapsed-indicator-*` و48×48 وSemantics والتسميات والمواضع، وتطابق ألوان الجدول وتباينها ≥3:1.
- U05: زر `tree-explain` ظاهر ومثبت بلا تمرير على 320×640 و200%، لا يقصّه الشريط ولا يغطي البطاقات/زر إغلاق اللوحة؛ يفتح المنتقي؛ اختيار خالد من منظور عمر يفتح الشرح بالمسارين ويُبقي المركز عمر والمواضع ثابتة؛ الإغلاق ثم لمس خالد يغيّره إلى خالد؛ اختيار المسار الثاني يعمل؛ الإلغاء لا يغيّر شيئًا؛ الترتيب حتمي عند عكس `people`؛ الأسماء المكررة تظهر مرة واحدة؛ الزر معطّل أثناء الانتظار/غياب اللقطة/عدم وجود غير المركز ولا يُفتح شرح قديم؛ الصفوف ≥48dp و`Semantics` تحمل الاسم و«كيف نرتبط»؛ اللوحة والمفاتيح القديمة والرجوع/الإغلاق والتلوين والإضاءة سليمة؛ لا أيقونة شرح/منطقة لمس مخفية على البطاقة.
- U06: لمس البطاقة يغيّر المركز؛ لمس أيقونة الطي/المؤشر لا يغيّره؛ الطي/الفتح يعملان على كل نسخ الشخص المتكرر وبـSemantics؛ القائمة البديلة وأزرار شرحها تعمل؛ تجاوب 320×640/200%/عربي/إنجليزي/RTL/LTR/فاتح/داكن بلا تجاوز أو قص.

### ٨.٢ الفحوص النهائية

- `flutter gen-l10n --format` (فقط عند تعديل ARB؛ يُحفظ ناتج التوليد ولا يُحرر يدويًا).
- `flutter pub get --enforce-lockfile`؛ `dart format --output=none --set-exit-if-changed lib test`؛ `flutter analyze --no-pub` ← «No issues found!».
- `flutter test --no-pub test/architecture/import_boundaries_test.dart`؛ الاختبارات الموجهة الجديدة والمحدثة؛ ثم `flutter test --no-pub --concurrency=1` الكامل (بما فيه T1/K01/K03/B01/B04/B05/U01 وU05/U06 والقرابة والتخطيط والوصولية).
- `flutter build apk --debug --no-pub`؛ `git diff --check`؛ فحص `git diff --name-only` ضد قائمة المحمي؛ التحقق من بصمتي `assets/icon.jpg` ‏`1853C92602794A77205A0CA88E0BEC182160DE6A92631958165B80DB0E2A942F` و`qa/family.json` ‏`7CCC331ECC6A181B37761A9305093A16E75DB99888AE1F10BAB7F25FC1EE7064` دون تغيير.
- إن طلب المالك نسخة Release نظيفة للتجربة: `flutter clean` ثم `flutter pub get --enforce-lockfile` ثم `flutter build apk --release` ونسخها إلى `C:\Users\ahmad\Downloads\nasab-release.apk` مع تسجيل الحجم والبصمة وتنبيه أن التوقيع Debug لغياب `android/key.properties`.
- تحديث `docs/decisions/0034…` (إن لزم توثيق أي قرار تنفيذي إضافي دون تغيير المواصفة) و`docs/FileMap.md` عند إضافة ملف جديد و`Plan.md` بحالة F14 وسجل المحاولة، ثم الالتزام والدفع إلى `origin/main` والتحقق من `HEAD == origin/main`.
- فحوص الجهاز الحقيقي P01/P02 وTalkBack U05/U06 والمعاينة البصرية على هاتف تبقى **BLOCKED** ما لم يتوفر جهاز؛ لا يُدّعى نجاحها من اختبارات Widget وحدها.

## البدائل المرفوضة

- **إبقاء أيقونة/علامة استفهام على البطاقة أو نقلها كمنطقة لمس مخفية/ضغط مطول**: يخالف طلب المالك الصريح و«بلا ضغط مطول» في 0012/`docs/Nasab-Audit.md`؛ رُفض.
- **حذف أيقونات الطي/التوسيع أو مؤشر الفرع المطوي أو نقلها خارج البطاقة**: يخالف تصحيح المالك الصريح؛ رُفض؛ تبقى داخل البطاقة بألوان دلالية محددة في §٣.
- **حذف `PersonAvatar` من ملف الشخص أو القائمة البديلة**: يخالف النطاق المطلوب؛ الإزالة من بطاقة الشجرة فقط.
- **إبقاء `ContentColor`/`onSurface` للاسم على بطاقة مركز داكنة**: يكسر التباين؛ رُفض بإلزام لون الحالة واختبار ≥4.5.
- **حد شفاف أو `elevation: 0` للبطاقة العادية أو إبقاء `outlineVariant`**: يخالف «بلا حدود خارجية مع ظل خفيف» ويمكن أن يخفي العيب؛ رُفض بالتحقق من `BorderSide.none` وظل `BoxShadow` المحدد.
- **تغيير لوحة الوضع الليلي أو حذف تثبيت قيمه**: يخالف «الوضع الليلي جيد جدًا»؛ رُفض بقائمة سماح حصرية واختبار hex حرفي.
- **تعديل `docs/Nasab*.md` أو `docs/Nasab-Audit.md` أو القرارات القديمة لمواءمة التصميم**: الوثائق المرجعية محمية؛ يُوثَّق التعارض هنا وتُحترم أولوية طلب المالك.
- **حذف/تخفيف اختبارات F7 أو U05/U06 أو استخدام `skip` لتمرير التصميم**: يخالف عقد الاختبار؛ تُحدَّث الخطوات بقصد مع بقاء التأكيدات السلوكية والإتاحية حرفية.
- **`BackdropFilter` أو ظلال ثقيلة/رسوم متحركة لكل بطاقة**: يضر أداء الشجرة الكبيرة P01/P02؛ رُفض؛ ظل خفيف ثابت فقط.

## التراجع

إرجاع `lib/app/theme/app_colors.dart` و`app_theme.dart` (`AppTheme.light` و`ThemeData` والثيمات المكوّنة) و`app_shell.dart` (إن عُدّل) و`tree_panel.dart` و`tree_screen.dart` و`explain_target_picker.dart` (حذفه) وملفات الشاشات المحدودة المعدّلة في people/trees/relationships/person/settings وملفات l10n المولدة (بإعادة `flutter gen-l10n --format` من ARB السابق) إلى حالة ما قبل F14؛ حذف الاختبارات الجديدة الثلاثة وإرجاع تحديثات اختبارات القائمة؛ حذف `docs/decisions/0034-light-theme-and-clean-card-design.md` وإرجاع `docs/FileMap.md` و`Plan.md` إلى صف F14 قبل التنفيذ. لا تغيير في بيانات أو تخزين أو حزم أو ملفات محمية.

## ملاحظات التنفيذ (F14)

- التزمت ملفات `lib/features/tree/` بقاعدة حدود الاستيراد التي تمنع استيراد طبقة `app` من الميزات؛ لذلك تحمل `tree_panel.dart` و`tree_screen.dart` ثوابت ألوان النهاري الخاصة محليًا بقيم مطابقة حرفيًا لرموز `AppColors.day*` و`branch*` و`dayToolbar*` في `app_colors.dart` (المصدر الموثق للثيم والاختبارات). لم تُعدَّل قاعدة حدود الاستيراد ولا اختباراتها.
- نُقلت لوحة الشرح في `TreeScreen` إلى `Stack` الجذر فوق الرأس ومحتوى الشجرة لضمان ألا يغطيها الشريط السفلي ولا تُقص عند 320×640 مع تكبير 200%، مع إبقاء الشريط داخل منطقة العرض السفلية وحشوة تمرير 48 وإزاحة لوحة 56 كما في السابق (والحد الأقصى للارتفاع محسوب من ارتفاع الشاشة) وتفعيل `Clip.none` لظل الشريط.
- بطاقة الشجرة: الخلفية والظل والحد عبر `DecoratedBox` خارج `Material` شفاف الحد `BorderSide.none`؛ الوضع الليلي يحتفظ بقيمه الحرفية السابقة، والنهاري يستعمل `dayCard`/`dayHighlighted`/`dayCenter` وظلالها وحدودها وجدول ألوان أيقونات الطرف. أُزيل `PersonAvatar` وزر الشرح/علامة الاستفهام من البطاقة فقط، وبقيت أيقونات الطي/الفتح ومؤشر الفرع المطوي.
- منتقي الأهداف `ExplainTargetPicker` جديد في `lib/features/tree/widgets/explain_target_picker.dart` (مُدرج في `docs/FileMap.md`): `ListView.builder` كسول، ترتيب حتمي بالاسم المطبَّع (`trim().toLowerCase()`) ثم `PersonId.value`، صف بمعرّف `tree-explain-target-<personId>` و`Semantics` بالاسم و`relationExplanationButtonFor(name)`، وإغلاق تلقائي عند تغير المركز/الشجرة أو طلوع اللقطة.
- الاختبارات الجديدة: `tree_light_theme_test.dart` (4)، `tree_person_card_theme_test.dart` (6)، `tree_explanation_trigger_test.dart` (8)، مع تحديث مقصود لاختبارات الثيم والشجرة والتنقل وF7 والتطبيق دون إضعاف التأكيدات.
