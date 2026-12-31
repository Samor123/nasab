# 0039 • T02: مفتاح الجهاز، ترحيل القاعدة، الحفظ المتسلسل، والإعدادات الذرّية

- التاريخ: 2026-12-31.
- الحالة: **معتمد للتنفيذ** بعد إغلاق موانع ثلاث مراجعات عدائية مستقلة (انظر سجل المحاولة في `Plan.md`).
- يستند إلى: `Plan.md` T02، و`C:\Users\ahmad\Downloads\fix-plan-final.md` البند T02، وقرارات المالك الثابتة. أولوية طلب المالك الصريح تتقدم على الصياغات الأقدم في `docs/Nasab*.md`.
- لا تُعدَّل الوثائق المحمية `docs/Nasab*.md` ولا `qa/*` ولا `assets/*` ولا `pubspec.*` ولا `android/app/src/main/AndroidManifest.xml` ولا قرارات `0001..0038` ولا إصدارات Gradle/JDK/SDK/Flutter.

## 0. الإفصاح الصريح عن المفتاح القديم والنسخ المتسربة

**إفصاح إلزامي للمستخدم:** الإصدارات السابقة من نَسَب كانت تفتح قاعدة البيانات المحلية بكلمة سر ثابتة منشورة حرفيًا داخل الشيفرة هي `nasab-local-device-passphrase` (وليست سرًا). لذلك **أي نسخة من قاعدة البيانات تسرّبت أو نُسخت أو خرجت من الجهاز قبل إصلاح T02 تبقى قابلة للفتح إلى الأبد بهذه الكلمة القديمة**، ولا يستطيع هذا الإصلاح سحبها أو إبطالها أو إعادة تشفيرها. الترحيل في T02 يعيد تشفير النسخة الموجودة على جهاز المستخدم فقط بمفتاح عشوائي محمي في Android Keystore، ويمنع استخدام الكلمة القديمة في أي قاعدة جديدة أو في قاعدة التطوير. المستخدم الذي شارك قاعدة بياناته سابقًا يجب أن يعتبرها مكشوفة.

- لا تظهر الكلمة القديمة إلا في ثابت واحد معلَّق بوضوح داخل `lib/data/database/device_database.dart` مخصص لمسار ترحيل القواعد المحلية القديمة فقط (`production` وملف `nasab.db` الموجود مسبقًا)، وفي اختبارات التركيب/الحراسة. لا يستوردها `lib/app/bootstrap.dart` ولا أي مسار إنشاء/فتح جديد، ولا تُستخدم لقاعدة `nasab_dev.db` أبدًا.
- اختبار حراسة ثابت يمنع وجود النص القديم في أي ملف آخر تحت `lib/`، ويختبر أن قاعدة جديدة لا تُفتح بالكلمة القديمة، وأن نسخة Legacy منسوخة إلى مسار آخر تبقى قابلة للفتح بالقديم بعد ترحيل الأصل ولا تُفتح بمفتاح الجهاز.

## 1. المفتاح العشوائي وAndroid Keystore

1. **العقد النقي:** `lib/domain/ports/device_key_store.dart` يعرّف `abstract class DeviceKeyStore` ودالة `Future<String> getOrCreateDatabaseKey({required DeviceKeyNamespace namespace})` مع `enum DeviceKeyNamespace { production, development }` و`DeviceKeyStoreException` وأكواد فشل مصنّفة. الطبقة النقية لا تستورد Flutter أو `dart:io` ولا تعرف Keystore.
2. **التنفيذ:** `lib/platform/security/device_key_store.dart` يغلّف `MethodChannel('nasab/device_key_store')`، يتحقق من أن الناتج `^[0-9a-f]{64}$`، ويحوّل أخطاء المنصة إلى `DeviceKeyStoreException` دون كشف تفاصيل حساسة. لا استيراد لطبقة `platform` من `data` أو `domain`؛ الحقن من `app/bootstrap.dart`.
3. **Kotlin (`MainActivity.kt`):** قناة بالاسم نفسه تُسجَّل في `configureFlutterEngine` بعد استدعاء `super`. لكل `namespace` (`production` أو `development` فقط) اسم مفتاح مستقل في AndroidKeyStore (`nasab_db_key_<namespace>`) وتفضيلات خاصة مستقلة (`MODE_PRIVATE`). المفتاح غير القابل للتصدير AES-256-GCM (`KeyGenParameterSpec`: `PURPOSE_ENCRYPT|PURPOSE_DECRYPT`، `BLOCK_MODE_GCM`، `ENCRYPTION_PADDING_NONE`، `setKeySize(256)`، `setRandomizedEncryptionRequired(true)`، بلا شرط مصادقة مستخدم). عند أول استخدام فقط يُولَّد مفتاح قاعدة عشوائي 32 بايت بـ`SecureRandom` (64 حرفًا hex صغيرًا)، يُغلَّف بـ`Cipher AES/GCM/NoPadding` مع IV عشوائي ينتجه Cipher، ويُخزَّن الغلاف بإصدار (`v1:<Base64(IV)>:<Base64(ciphertext+tag)>`) باستخدام `android.util.Base64.NO_WRAP` و`SharedPreferences.commit()` مع فحص القيمة المعادة. لا سجلات للمفتاح أو النص الصريح أو الغلاف.
4. **الفشل المغلق:** إذا وُجد غلاف مخزَّن لكن فك التغليف فشل (سر مفقود/تالف/`KeyPermanentlyInvalidatedException`/`UnrecoverableKeyException`/`AEADBadTagException`) أو وُجد الاسم في Keystore بلا غلاف، تُرجع القناة خطأ مصنّفًا (`KEYSTORE_UNAVAILABLE`، `KEY_INVALID`، `WRAPPED_KEY_CORRUPT`، `PREF_WRITE_FAILED`، `INVALID_NAMESPACE`) ولا تُولَّد مفاتيح بديلة ولا يُستبدل الغلاف. إذا فشل `commit()` بعد إنشاء أول مفتاح يُحذف الاسم الجديد وتفشل العملية. التزامن داخل التطبيق محمي بقفل Kotlin واحد.
5. **دورة الحياة:** Keystore غير قابل للنسخ الاحتياطي (`allowBackup=false` و`data_extraction_rules.xml` قائمان ولا يُعدَّلان). فقد المفتاح أو التفضيلات أو استبدالها أو إعادة التثبيت يجعل قاعدة موجودة غير قابلة للفتح؛ النتيجة خطأ عربي صريح مع إبقاء الملف كما هو، بلا إنشاء قاعدة جديدة فوقه وبلا رجوع للمفتاح القديم. فحوص Keystore الحقيقية على جهاز (توليد/بقاء عبر إعادة التشغيل/فصل التطبيقات/فقد المفتاح) تبقى **BLOCKED** لعدم وجود جهاز، وتُغطى العقود والقناة باختبارات محاكاة على المضيف + بناء APK.
6. **وضع التطوير:** `kDebugMode` يستخدم `DeviceKeyNamespace.development` وملف `nasab_dev.db`؛ الإصدار وprofile يستخدمان `production` و`nasab.db`. لكل وضع اسم مفتاح Keystore مستقل. وضع التطوير لم يكن يحفظ سابقًا؛ الآن يحفظ فعليًا في قاعدة منفصلة ولا يقرأ أو يرحّل أو يحذف `nasab.db` أبدًا. التفضيلات وملفات الوسائط والنسخ المؤقتة وسجل الاستعادة تبقى مشتركة عمدًا في مجلد المستندات حفاظًا على مسارات T01 القائمة، ولا يُرحَّل أي legacy إلى قاعدة التطوير.

## 2. فتح القاعدة وترحيلها بلا فقد

1. **حقائق التشفير:** `sqlite3 ^3.9.4` عبر build hook يحمل SQLite3MultipleCiphers 2.8.0 بالتشفير الافتراضي `chacha20` (وليس SQLCipher/AES). لا تُغيَّر أي إعدادات cipher/KDF حتى تبقى القواعد القديمة قابلة للفك. تُمرَّر المفاتيح المُولَّدة (hex صغير 64) عبر `PRAGMA key = '...'` و`PRAGMA rekey = '...'`؛ يرفض الفتح مفتاحًا فارغًا أو يحوي علامة اقتباس مفردة أو NUL أو طولًا غير معقول (منع حقن PRAGMA)، مع اختبار لمفتاح ذي اقتباس.
2. **`app_database.dart`:** يبقى `openAppDatabase(passphrase:)` منخفض المستوى للاختبارات والفتح النهائي بمفتاح الجهاز فقط، ويعيد `Future<AppDatabase>` غير قابل للـnull ويرمي `DatabaseOpenException` مصنّفًا (`invalidKey`, `wrongKeyOrCorrupt`, `transient`, `migrationFailed`, `keyUnavailable`, `legacyUnreadable`) أو `DatabaseSchemaVersionException`. يُحذف فرع إعادة كتابة الملف القائم من الذاكرة نهائيًا؛ الملف الموجود لا يُعدَّل عند فشل الفتح (يبقى بايتًا بايت مع جوانبه)، وتُنظَّف فقط الملفات التي أنشأتها محاولة فاشلة جديدة. يتحقق من `PRAGMA cipher` غير الفارغ ومن قراءة فعلية.
3. **الفتح المنتج (`device_database.dart`):**
   - يُطلب مفتاح الجهاز **قبل** لمس أي ملف؛ فشل Keystore لا ينشئ ولا يغيّر شيئًا. تُنظَّف مسبقًا ملفات الترحيل المؤقتة المعروفة الخاصة بنا فقط (`.nasab-migrate-*.tmp` ومجلدات `.nasab-probe-*`)، دون المساس بأي `-wal/-shm/-journal` غير مؤكدة.
   - **ملف غير موجود:** يُنشأ بمفتاح الجهاز فقط. لا يُجرَّب المفتاح القديم على ملف غير موجود إطلاقًا.
   - **ملف موجود:** يُفحص بمفتاح الجهاز عبر اتصال `sqlite3` خام للقراءة فقط على الملف الرئيسي، أو على نسخة ظل مؤقتة (الرئيسي + الجوانب الموجودة) إذا وُجد `-wal`/`-shm`/`-journal`، لضمان عدم إنشاء أو تغيير أي جانب أثناء الفحص الفاشل. إذا نجح الفتح بمفتاح الجهاز يُفتح عبر drift ويعاد. إذا كان الإصدار أحدث من المدعوم يُرمى `DatabaseSchemaVersionException` قبل أي كتابة. **فقط** خطأ مفتاح خاطئ/ليس قاعدة بيانات (`SQLITE_NOTADB` وما يعادله من رسالة not a database) على ملف الإنتاج `nasab.db` يسمح بمحاولة ترحيل legacy؛ أخطاء busy/locked/IO/صلاحيات/تلف/إصدار أحدث/Keystore لا تبدأ ترحيلًا، بل ترمي خطأً مصنّفًا وتبقي الملف كما هو. إذا فشل المفتاحان يُرمى خطأ صريح ولا يُستبدل الملف بقاعدة فارغة.
   - **الترحيل الذرّي بنسخة ظل:**
     1. فحص نسخة ظل بالمفتاح القديم للتأكد من صحة المفتاح والنسخة (`user_version` و1..2) و`PRAGMA integrity_check = ok`؛ فشل ذلك أو إصدار أحدث يترك الأصل بايتًا بايت.
     2. فتح الأصل للقراءة والكتابة بالمفتاح القديم، `PRAGMA wal_checkpoint(TRUNCATE)` مع اشتراط `busy == 0`، ثم `PRAGMA journal_mode = DELETE` والتأكد من `delete`، ثم إغلاق كامل. أي busy/فشل يُجهض بخطأ ترحيل دون حذف WAL غير المنقول. تُسجَّل بصمة البنية (جداول/فهارس/مشاهدات/مشغلات)، `user_version`، وعدد صفوف كل جدول.
     3. نسخ الملف الرئيسي بعد الدمج إلى ملف مؤقت في المجلد نفسه (`nasab.db.migrate-<time>-<n>.tmp`)، فتح المؤقت بالمفتاح القديم، `PRAGMA synchronous = FULL`، `PRAGMA rekey = '<مفتاح الجهاز>'`، إغلاق كامل.
     4. فتح المؤقت في اتصال جديد بمفتاح الجهاز والتحقق من `integrity_check`، `user_version`، والبنية وعدد الصفوف مطابقة، ورفض المفتاح القديم للمؤقت. أي فشل يحذف المؤقت فقط ويبقي الأصل القديم صالحًا.
     5. استبدال الأصل ذريًا بـ`rename` للمؤقت فوقه (نفس المجلد/نظام الملفات). بعد النجاح تُحذف جوانب `nasab.db-wal/-shm/-journal` القديمة (كانت فارغة/محذوفة بعد checkpoint وDELETE) والملفات المؤقتة، ثم يُفتح النهائي بمفتاح الجهاز ويتحقق مجددًا. إذا انقطعت العملية بعد `rename` فالقاعدة الجديدة صالحة بمفتاح الجهاز، وأي بقايا مؤقتة/جانبية تُنظَّف عند الإقلاع التالي. لا تُترك نسخة `.bak` بالمفتاح القديم بعد النجاح. تكرار الإقلاع idempotent.
     6. خطافات اختبار اختيارية (`DatabaseMigrationTestHooks`) تحاكي الفشل/الانقطاع بعد checkpoint وبعد النسخ وبعد rekey وقبل rename وبعد rename وبعد التنظيف؛ كل حالة تترك قاعدة صالحة (قديمة أو جديدة) قابلة للفتح وإعادة المحاولة.
   - كل المفاصل أعلاه تُختبر ببيانات اصطناعية في جميع الجداول (نصوص عربية/فارسية، تواريخ تقريبية/هجرية، علاقات وإفادات وازدواج ورضاعة v2) مع WAL حقيقي غير مُفرَّغ، وبقايا `.tmp`، وملفات غير ذات صلة لا تُمس.

## 3. فشل الإقلاع والتحميل: رسالة صريحة بلا ذاكرة خفية

1. `lib/core/app_failure.dart` يعرّف `enum AppFailureKind { keyStore, database, preferences, trees, unexpected }` و`class AppFailure` بلا نصوص واجهة ولا أسرار. `bootstrap.dart` يحوّل أخطاء Keystore والقاعدة والتفضيلات إلى `AppBootstrapServices.failure` (مع إبقاء التفضيلات المحملة إن نجحت لاستخدام المظهر/اللغة في شاشة الخطأ فقط)، و`AppBootstrapServices.isReady` يعني repository وتفضيلات غير فارغين وبلا فشل.
2. `bootstrap()` يستدعي `WidgetsFlutterBinding.ensureInitialized()` في كل الأوضاع (بما فيها debug)، ينشئ الخدمات دائمًا، ثم `runApp` إما بالخدمات الجاهزة أو بشاشة فشل صريحة مع زر إعادة محاولة يعيد التهيئة. لا مسار `kDebugMode` يتجاوز الحفظ، ولا `NasabApp` ينشئ `LocalTreesController` في الذاكرة عند غياب المستودع.
3. `NasabApp` يعرض شاشة خطأ ثابتة داخل `MaterialApp` (السمة واللغة والاتجاه RTL افتراضيًا، `Semantics(liveRegion: true)`، مفتاح `nasab-startup-error`) بنص عربي من ARB بحسب النوع (`startupErrorTitle` و`startupErrorDatabase`/`startupErrorKeyStore`/`startupErrorPreferences`/`startupErrorTrees`/`startupErrorUnexpected` و`startupRetry`)، بلا `StartScreen` ولا `AppShell` ولا مؤشر تحميل أبدي ولا نص استثناء أو مسار أو مفتاح. تُختبر 320×640 عند تكبير 200% بالعربية والإنجليزية.
4. تحميل الأشجار: `LocalTreesController.load` يرمي خطأً صريحًا إذا أعاد المستودع معرّفًا ثم أعاد `loadTree(id) == null` بدل تجاهله، وأي خطأ في `FutureBuilder` يتحول إلى شاشة فشل `trees` مع إعادة محاولة (لا دوران لا نهائي ولا أشجار جزئية).
5. `PreferencesStore.read`: غياب الملف يعني الافتراضيات فقط؛ JSON تالف/نوع خاطئ/فشل قراءة يرمي `PreferencesLoadException` ويظهر كفشل تفضيلات صريح، لا افتراضيات صامتة. تنظيف النسخ المؤقتة واسترداد سجل الاستعادة يبقيان أفضل-جهد حسب T01 ولا يخفيان خدمات ناجحة، وهذا الفصل موثق.

## 4. الحفظ المُنتظر والمتسلسل والسباق

1. `LocalTreesController` يملك طابور كتابة FIFO واحد لكل عمليات `createTree`/`updateTree`/`deleteTree`/`reloadFromRepository`: لا تتزامن كتابتان على المستودع؛ كل عملية تحفظ لقطة الشجرة عند إدخالها. تُحفظ واجهة `createTree`/`updateTree` المتزامنة للتوافق مع الواجهات والاختبارات القائمة، لكن كل عملية تُسجَّل في الطابور وتُلتقط أخطاؤها فورًا (بلا Future غير مُعالج).
2. `deleteTree` يُدخل الحذف في الطابور خلف كل الحفظ السابق وينتظر دوره؛ يمنع أي `updateTree`/حفظ لاحق لنفس المعرّف أثناء الحذف أو بعده، فلا يمكن لحفظ متأخر أن يعيد شجرة محذوفة. الحذف يُنفَّذ في المستودع أولًا، ولا تُزال الشجرة من الكتالوج إلا بعد نجاح الحذف؛ عند الفشل يبقى الكتالوج كما هو وتُعرض رسالة الخطأ. معرّفات الأشجار الجديدة تتقدم ولا تُعاد استخدام معرّف صدر سابقًا في الجلسة.
3. عند فشل حفظ إنشاء/تعديل لا يبقى في الواجهة ما يوهم بأنه محفوظ: يُسجَّل الخطأ في `writeError` ويُشعر المستمعون، وإذا لم تكن هناك عملية أحدث لنفس الشجرة تُرجَع الشجرة إلى آخر نسخة محفوظة ناجحة (أو تُزال إن فشل الإنشاء). الطابور يستمر بعد الفشل بلا جمود. `flush()` ينتظر كل العمليات المُدخلة (بما فيها الحذف) ويرمي الخطأ المسجّل إن وُجد.
4. `StartScreen`/`NasabApp` يعرضان شريط خطأ عربيًا (`treesSaveError`) بمفتاح `nasab-save-error` مع `Semantics(liveRegion: true)` عند `writeError`، وقابلًا للإغلاق. `_NasabHome` يراقب دورة حياة التطبيق (`paused/inactive/detached`) ويستدعي `flush()` محميًا. قبل النسخ الاحتياطي وقبل فتح تدفق الاستعادة وقبل `reloadFromRepository` يُنتظر `flush()` حتى لا يتجاوز حفظ معلّق عملية نسخ/استعادة؛ يظهر خطأ الحفظ بدل المتابعة عند الفشل.

## 5. الإعدادات الذرّية

- `PreferencesStore.write` يكتب UTF-8 إلى ملف مؤقت فريد في المجلد نفسه مع `flushSync`، ثم يستبدل الهدف ذريًا (`rename` مع استبدال الموجود)، ويحذف المؤقت عند أي فشل، ويرمي `PreferencesWriteException`؛ لا يبتلع الأخطاء. الكتابة متسلسلة ومتزامنة فتبقى آخر قيمة هي النهائية بلا بقايا `.tmp`. خطاف استبدال اختياري للاختبار يحاكي فشل الكتابة/الاستبدال مع بقاء الملف القديم بايتًا بايت.
- `AppPreferencesController` يحفظ آخر قيمة محفوظة؛ عند فشل الكتابة يعيد القيمة السابقة فورًا ويسجّل `persistenceError` ويشعر مرة واحدة، فلا تظهر قيمة غير محفوظة كأنها حُفظت. `SettingsPage` يعرض نص `settingsSaveError` عربيًا (`Semantics(liveRegion: true)`، مفتاح `settings-save-error`) ويختفي عند نجاح حفظ لاحق.

## 6. توقيع الإصدار يفشل بصوت عالٍ

- يُزال رجوع `release` إلى `signingConfigs.getByName("debug")` نهائيًا. يتحقق `android/app/build.gradle.kts` وقت مهام الإصدار فقط (حتى يبقى بناء debug بلا مفتاح ناجحًا) من وجود `android/key.properties` ومن حقول `keyAlias` و`keyPassword` و`storeFile` و`storePassword` غير الفارغة ومن وجود ملف المفتاح، ويرمي `GradleException` برسالة واضحة تسمّي الملف/الحقل الناقص دون طباعة كلمات المرور. يُحلّ `storeFile` النسبي بالنسبة إلى `android/` (حيث `key.properties`) أو كمسار مطلق. لا يُنشأ أي مفتاح توقيع ولا يُرفع أي سر. يُتحقق ببناء release متوقع الفشل برسالة واضحة وعدم إنتاج APK إصدار، مع نجاح بناء debug.
- `android/key.properties` و`*.jks/*.keystore` تبقى مستثناة في `.gitignore`.

## 7. الاختبارات المعدلة عمدًا وحراس الانحدار

تُعدَّل الاختبارات القائمة التالية عمدًا لتطابق العقد الجديد دون إضعاف نية التغطية، وتُسجَّل في `Plan.md`:

- `test/data/database/open_protection_test.dart`: الانتقال من `null` إلى `DatabaseOpenException`/`DatabaseSchemaVersionException` المصنّفة، وفحص عدم تغيّر الملف والجوانب بالبصمات، ورفض المفاتيح الفارغة/الاقتباس.
- `test/data/database/local_family_repository_test.dart`: تحديث توقيع `openAppDatabase` غير القابل للـnull وتوقّع استثناء الإصدار الأحدث المحدد مع بقاء البايتات.
- `test/app/bootstrap_test.dart` و`test/app/startup_backup_test.dart`: توّقع `failure` المصنّف بدل الخدمات الصامتة، واختبار bootstrap في debug بقاعدة `nasab_dev.db` ومفاتيح محقونة.
- `test/app/nasab_app_test.dart`: اختبار نقطة الدخول مع محاكاة قنوات المنصة/Keystore (أو حقن bootstrap) بدل افتراض وضع ذاكرة قديم.
- إضافات جديدة: اختبارات `DeviceKeyStore` والقناة، حراس المصدر/الإعدادات/التوقيع/الإفصاح، ترحيل Legacy كامل مع WAL حقيقي وفشل محقون وبقايا، فشل الإقلاع/التحميل وواجهة الخطأ العربية و320×640@200%، سباق الحفظ/الحذف والفشل والاسترجاع، ذرّية الإعدادات وفشلها، واختبارات الواجهة للأخطاء.

## 8. حدود النطاق المعدَّلة قبل الكود

بالإضافة إلى الملفات المذكورة في بداية T02، يلزم صراحةً لهذا القرار:

- `lib/core/app_failure.dart` (نوع الفشل النقي).
- `lib/app/app_preferences.dart` و`lib/app/settings_page.dart` (إرجاع القيمة عند فشل الحفظ وإظهار رسالة الخطأ العربية).
- `lib/app/restore_flow.dart` (انتظار `trees.flush()` قبل الاستعادة).
- اختبارات جديدة/مساعدة تحت `test/support/` و`test/platform/security/` و`test/app/` و`test/data/` و`test/features/trees/` و`test/data/preferences/`.
- `docs/decisions/0039-device-key-and-serialized-persistence.md` و`docs/FileMap.md` و`Plan.md`.

لا تُمسّ `pubspec.yaml`/`pubspec.lock` ولا `lib/data/database/migrations/` ولا `lib/application/family/local_tree_catalog.dart` (يُدار عدم إعادة استخدام المعرّفات داخل `LocalTreesController`) ولا `lib/features/trees/view/` أو `new_tree_dialog.dart` (تبقى `createTree/updateTree` متزامنتين) ولا `test/architecture/*` (الحراس الجديدة في ملفات اختبار مستقلة) ولا `android/app/src/main/AndroidManifest.xml` ولا أي إعداد Gradle/AGP/Kotlin/JDK/SDK. فحوص الجهاز الحقيقي وTalkBack وP01/P02 تبقى **BLOCKED** لعدم وجود هاتف موصول.
