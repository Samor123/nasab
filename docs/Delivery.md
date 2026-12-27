# دليل التسليم إلى OpenCode Desktop على Windows 11

هذه حزمة مواصفات. لا تتضمن مشروع Flutter ولا تنفّذ أوامر تلقائيًا. احفظ الأصلين للتتبع واقرأ حسم التعارضات في Nasab-Audit.md قبل التنفيذ. الأوامر أدناه مقترحة للتحقق ولم تُشغّل على جهاز المالك.

## المرحلة صفر • بيئة واحدة

افتح المجلد المحتوي على AGENTS.md مباشرة. اتبع بند Plan.md المختار فقط وطبّق docs/GitHub.md للدفع. تأكد من الإصدار المثبت ومكان تشغيل خادم OpenCode ونوع الطرفية. لا يكفي أن تكون النافذة على ويندوز لإثبات أن الأوامر تُنفذ فيه.

المسار المقترح Windows أصلي مع Flutter وAndroid SDK ومحاكي أو هاتف على النظام نفسه. إذا كان الخادم داخل WSL فتحقق من مسارات أدواته ووصوله إلى الجهاز قبل المتابعة. لا تشارك ملفات البناء المؤقتة بين النظامين. لا تغيّر بيئة المستخدم أو تثبّت أدوات لمجرد فشل مسار. استعمل مجلد عمل محلي قصير مثل C:\src\nasab ونسخة Git نظيفة منفصلة للتكرار. عند تنفيذ أوامر PowerShell شغّل كل سطر وحده.

~~~powershell
Get-Location
$PSVersionTable.PSVersion
Get-Command git,flutter,dart,adb,gh -All -ErrorAction SilentlyContinue
git --version
flutter --version
dart --version
flutter doctor -v
flutter devices
flutter emulators
~~~

غياب adb من PATH وحده لا يثبت غياب SDK. استخدم مسار SDK المحدد في تقرير Flutter. دوّن نسخة JDK التي يستخدمها Flutter فعلًا، وحالة Android toolchain والتراخيص والجهاز. راجع التراخيص يدويًا عند الحاجة. تحذيرات منصات غير مستهدفة لا تمنع Android تلقائيًا. قبل مشاركة التقرير احذف أسماء المستخدمين ومعرّفات الأجهزة والمسارات الخاصة. لا حاجة لمشروع Windows Desktop داخل التطبيق.

تحقق من إصدار OpenCode ومن وثائق صلاحياته قبل إدخال أي إعداد آلي. لم تُرفق تهيئة JSON مفروضة لاختلاف إصدارات الوكلاء. راجع صلاحيات الطرفية والقراءة خارج المشروع والتحرير والشبكة والوكلاء الفرعيين كلًّا على حدة. تعليمات AGENTS.md وحدها لا تفرض العزل. لا تضف مفاتيح أو ملفات عائلة إلى المجلد. عند اختلاف الإصدار استخدم جلسات منفصلة يدويًا بأدوار المراجعة نفسها.

## دمج قالب Flutter في N03 وحده

- الجذر نفسه يحوي Plan.md وlib وassets وtest. وجود هذه المجلدات وحده لا يدل على وجود تطبيق مكتمل. عند وجود pubspec.yaml أو آثار محاولة سابقة افحصها أولًا واستأنف الناقص فقط. لا تنشئ Git متداخلًا ولا تستبدل ملفات المستخدم.
- في أول توليد، تحقق من خيارات flutter create --help للنسخة المكتشفة. أنشئ مجلدًا مؤقتًا فريدًا خارج المستودع، واعمل فيه. إذا دعمت النسخة الخيارات فالأمر المقترح هو `flutter create --platforms=android --project-name nasab --no-pub nasab`. إن غاب خيار فاستخدم البديل المدعوم في هذه النسخة مع حفظ هدف Android فقط. لا تنفذه من الجذر ولا تستخدم overwrite.
- افحص قائمة القالب ثم انقل مكونات التطبيق المفقودة من داخل المجلد الناتج مباشرة إلى جذر المشروع. تضم عادة android وpubspec.yaml وanalysis_options.yaml و.metadata ونقطة lib/main.dart واختبار القالب المرافق إن وُجد. ادمج قواعد .gitignore الجديدة بحذر. لا تنقل .git أو ملفات IDE أو caches أو local.properties أو build أو README الافتراضي. لا تنسخ مجلد nasab نفسه. راجع التعارضات ملفًا ملفًا. افحص مسارات الاختبارات مع .gitkeep.
- من الجذر شغّل flutter pub get ثم التحليل والاختبارات وبناء APK التجريبي. راجع تغيرات القفل والملفات المولدة. تحقق من بقاء الخطة والخريطة والأيقونة ومجلدات الاختبار. وجّه فحص التنسيق إلى مجلدات بها Dart فقط. يُحفظ قالب البدء حتى استبداله في N14 واختبار الواجهة الفعلية.

## نطاق كل محادثة

جدول Plan.md هو ترتيب التنفيذ الوحيد. يتضمن بند الجرد تحديث الخطة. تُطبق أوامر التحقق التالية بحسب نطاق البند فقط.

يمكن للقراء العمل بالتوازي. كاتب واحد في مساحة العمل. عند ضرورة التوازي تُستخدم مساحات Git منفصلة من نفس الالتزام الأساسي مع ملكية ملفات غير متداخلة. مسؤول دمج واحد يملك مخطط البيانات والعقود المشتركة وpubspec.lock وGradle والـ Manifest. ثبّت نسخ Flutter وJDK وGradle Wrapper والإضافات بعد اختبار توافقها. لا تغيّرها ضمن إصلاح ميزة. لا تستبدل تعليمات مستودع قائم عند نقل الحزمة، بل ادمج القواعد بعد مراجعتها.

## التحقق بعد تجهيز مشروع التطبيق

من جذر التطبيق الفعلي الذي يحتوي pubspec.yaml ومجلدي lib وtest، على نسخة اختبار نظيفة. تحقق من رمز الخروج بعد كل أمر وتوقف عند الفشل. يضاف أمر التوليد المعتمد للمشروع بعد pub get فقط عند استخدام مولّد. لا تحذف نواتج متعارضة تلقائيًا.

~~~powershell
git status --short
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
git diff --check
git status --short
~~~

افحص أي تغير في القفل أو الملفات المولدة، بما فيها غير المتتبعة. أضف integration_test إلى فحص التنسيق عند وجوده. على جهاز اختبار مخصص بعد تحديد معرّفه الفعلي، وفي وجود اختبارات التكامل، نفّذ السطرين كلًا على حدة. أنهِ جلسة القياس يدويًا بعد تسجيل النتائج.

~~~powershell
flutter test integration_test -d DEVICE_ID
flutter run --profile -d DEVICE_ID
~~~

لا تعتمد على نتائج المحاكي أو Debug للحكم على الأداء النهائي. لا تنفّذ اختبارات الانقطاع أو حذف البيانات على هاتف يحمل بيانات حقيقية.

## المراجعة

يفحص المراجع فرق البند الحالي فقط. لا يغيّر ملفات الاختبار لتمرير النتيجة. يتولى الكاتب تحديث الخطة ودفع كل تعديل. المحادثة التالية لا تحتاج سوى الأمر الثابت في Plan.md.

- [إنشاء مستودع GitHub](https://cli.github.com/manual/gh_repo_create) و[الدفع](https://docs.github.com/en/get-started/using-git/pushing-commits-to-a-remote-repository)
- [توافق الحزم](https://dart.dev/tools/pub/cmd/pub-outdated) و[اختبار الترقية](https://dart.dev/tools/pub/cmd/pub-upgrade) و[أيقونة أندرويد](https://docs.flutter.dev/deployment/android#add-a-launcher-icon)

## مراجع رسمية للتحقق حسب الإصدار المثبت

- [OpenCode Desktop](https://opencode.ai/download) و[تعليمات المشروع](https://opencode.ai/docs/instructions/) و[الوكلاء](https://opencode.ai/docs/agents/) و[الصلاحيات](https://opencode.ai/docs/permissions/) و[WSL لإصدار V1](https://opencode.ai/v1/docs/windows-wsl/)
- [تهيئة Flutter لأندرويد](https://docs.flutter.dev/platform-integration/android/setup) و[قياس الأداء](https://docs.flutter.dev/perf/ui-performance)
- [اختبارات ترحيل Drift](https://drift.simonbinder.eu/migrations/tests/) و[لقطة SQLite](https://www.sqlite.org/backup.html)
- [Android Keystore](https://developer.android.com/privacy-and-security/keystore) و[النسخ التلقائي](https://developer.android.com/identity/data/autobackup)
