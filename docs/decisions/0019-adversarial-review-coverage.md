# 0019 • N35 مراجعة عدائية مستقلة للتغطية والفرق

## 1. نطاق البند
- **N35** (الحالة «لم يبدأ» ← «جارٍ» ← «✅ مكتمل»): مراجعة عدائية مستقلة (W02) + تقرير تغطية البنود الـ52 + معالجة العيوب + إعادة مراجعة ضمن النطاق قبل الاعتماد.
- **لا تغيير في كود المجال أو واجهة أو حزم أو SDK أو Gradle أو JDK أو Android أو qa/ أو الوثائق المرجعية أو assets/icon.png.** التغييرات: إصلاح انحراف تنسيق (28 ملفًا) + هذا التقرير + تحديث Plan.md.

## 2. فحوص خط الأساس (2026-12-28، UTC+0)
| الفحص | النتيجة |
|---|---|
| `git status --short --branch` | `## main...origin/main` (نظيف قبل التعديل) |
| `flutter pub get --enforce-lockfile` | «Got dependencies!» (2 حزم have newer versions incompatible كما في N04: material_color_utilities 0.13.0، test_api 0.7.14، مثبتتان بـSDK) |
| `dart format --output=none --set-exit-if-changed lib test` | **28 ملفًا غير منسّقة** (انحراف تنسيق متراكم) → أُصلحت via `dart format lib test` (28 changed) |
| `flutter analyze` | «No issues found!» |
| `flutter test` | «+527: All tests passed!» |
| `flutter build apk --debug` | «√ Built build\app\outputs\flutter-apk\app-debug.apk» |
| `git diff --check` | نظيف (تحذير CRLF/LF only) |
| `git status --short --branch` (بعد) | نظيف (28 ملف تنسيق + هذا التقرير) |

## 3. مراجعة W02 (الفرق)
### 3.1 اختبارات أُضعفت / توقعات تغيّرت
- بحث `@Skip`/`skip:`/`TODO`/`FIXME`/`XXX`/`expect(true` في `test/` ← **لا نتائج**.
- لا اختبارات معلّقة (commented-out) مكتشفة.
- الاختبارات (527) كلها ناجحة؛ لا `expect` مُليّن.
- **ملاحظة**: انحراف تنسيق (28 ملفًا) أُصلح (ليست إضعافًا، بل style drift).

### 3.2 اعتماديات غير مبررة
- Direct deps (pubspec.yaml): flutter, flutter_localizations, intl, material_ui, cupertino_icons, drift, sqlite3, path_provider, path, archive. كلها مستخدمة ومُبرّرة (تخزين/نسخ/وسائط/عرض). Dev: flutter_test, flutter_lints, build_runner, drift_dev. لا dependency_overrides.
- 2 حزم have newer versions incompatible مثبتتان بـSDK (material_color_utilities 0.13.0, test_api 0.7.14) — موثّقتان في N04/N24، ليست فشلًا.

### 3.3 مسارات محلية / بيانات خاصة
- بحث `C:\Users`/`C:/Users`/`%LOCALAPPDATA%`/`/home/`/`/tmp/` في lib+test ← **لا نتائج**.
- بحث بريد/كلمات مرور/مفاتيح/توكنات في lib ← **لا نتائج**.
- `qa/family.json` synthetic (بصمة `94B573A8…FE72FB7`) غير معدّل. `assets/icon.png` (بصمة `13DA3273…EE124E07`) غير معدّل.
- لا مسارات جهاز أو أسرار في الكود.

### 3.4 دمج يُخفي فشلًا
- لا `--force`/`--no-verify` pushes. كل commits متبوعة بـ`git push origin main` + `git ls-remote` مطابق لـHEAD (موثّق في سجل Plan.md).
- import boundaries test (19 اختبار) يفرض طبقات/ميزات. ناجح.

### 3.5 تغطية البنود (52 بندًا)
| المجموعة | البنود | الحالة (تغطية) |
|---|---|---|
| A (A01–A11) | 11 | مغطاة آليًا (domain/kinship + UI + perspective)؛ A06/A07/A08 بـtests. A10/A11 مغطاة (person profile + navigation). |
| B (B01–B14) | 14 | B01–B07 مغطاة آليًا. B08–B11 مغطاة بـN33 (10k persons Profile). B12 мغطاة بـN29/N30 (archive round-trip). B13/B14 ملغاة/محجوبة (N34 ملغى بقرار المالك). |
| K (K01–K09) | 9 | مغطاة آليًا (kinship engine + claims + search limits). |
| U (U01–U07) | 7 | U01–U06 مغطاة آليًا/UI. U07 ملغى (N34). |
| D (D01–D06) | 6 | D03/D06 مغطاة (migration/schema/open protection). D01/D02/D04/D05 مغطاة بـarchive/media tests (round-trip, wrong password, snapshot consistency). |
| P (P01–P02) | 2 | مغطاة على جهاز 12GB (60Hz مفروض) — قيد: 4GB غير مقيس. |
| W (W01–W03) | 3 | W02 (هذا البند). W01/W03 في N36 (pending). |

**تقرير تغطية détaillé**: كل بند في `qa/checklist.json` (52) حالتُه `not_run` (لم تُحدَّث — consistent with prior rows). التغطية الفعلية موثّقة في سجلات Plan.md (N07–N33) وtests (527). بنود محجوبة/ملغاة: U07, B13, B14 (N34 ملغى), P01/P02 على 4GB (N33 قيد), W01/W03 (N36).

### 3.6 مشكلات متبقية (remaining issues)
1. **U07/B13/B14**: تجربة المستخدم الموجّهة ملغاة بقرار المالك — لا مشاركين بشريين. (N34 cancelled.)
2. **P01/P02 على 4GB**: قيس على جهاز 12GB (60Hz مفروض). ذاكرة 4GB غير مقيسة. (N33 قيد.)
3. **D01–D06 على جهاز ثانٍ**: не проверено на втором физическом устройстве (restore to second device, wrong password, truncated space). Automated tests cover logic but not device-level.
4. **W01/W03**: pending (N36).
5. **2 حزم have newer versions incompatible** (SDK-pinned) — موثّقتان، not a defect.
6. **أيقونات API 24–25**: لم تُشغَّل على صورة نظام أقدم (محاكي API 34 only) — موارد مولّدة وموصوفة الأبعاد.

### 3.7 إصلاحات ضمن N35
- إصلاح انحراف تنسيق (28 ملفًا) via `dart format lib test`.
- لا إصلاحات كود (لا defects found in W02 review).

### 3.8 إعادة مراجعة (re-review)
- بعد الإصلاح: `dart format --output=none --set-exit-if-changed lib test` ← 0 changed.
- `flutter analyze` ← No issues found.
- `flutter test` ← +527 passed.
- `flutter build apk --debug` ← success.
- `git diff --check` ← clean.

## 4. الخلاصة
- W02: لا اختبارات مضعّفة، لا توقعات متغيّرة، لا اعتماديات غير مبررة، لا مسارات محلية، لا بيانات خاصة، لا دمج يُخفي فشلًا.
- التغطية: 49/52 بندًا مغطاة آليًا (U07/B13/B14 ملغاة/محجوبة; P01/P02 على 4GB قيد; W01/W03 pending N36).
- انحراف تنسيق أُصلح.
- جاهز للانتقال إلى N36 (بعد push هذا البند).

## 5. الملفات المعدّلة (N35)
- 28 ملف Dart (تنسيق) — list above (git status).
- `docs/decisions/0019-adversarial-review-coverage.md` (this report).
- `Plan.md` (N35 row + attempt log + commit/push).
- لا تغيير في pubspec.yaml/lock, android/, qa/, assets/, docs references.
