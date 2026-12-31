# أين يوضع كل ملف؟

المجلدات موجودة فعليًا. أسماء الملفات التالية مقترحة عند الوصول إلى بندها كي لا يملأ الوكيل المشروع بشيفرة غير مستخدمة. ينشئ N03 نقطة التشغيل lib/main.dart وقالب أندرويد من Flutter المحلي. نقطة التشغيل تستدعي bootstrap فقط بعد فصلها في N14.

| المسار من الجذر | المسؤولية | أسماء الملفات المقترحة |
|---|---|---|
| `lib/app/` | تركيب الخدمات وربط التطبيق بالواجهة | `bootstrap.dart`، `nasab_app.dart`، `app_shell.dart`، `app_preferences.dart`، `settings_page.dart`، `restore_flow.dart` |
| `lib/app/routing/` | مسارات التنقل بين الشاشات | `app_router.dart` |
| `lib/app/theme/` | بناء ThemeData من رموز التصميم المشتركة (بلا لوحة ألوان بطاقات وفق 0042) | `app_theme.dart`، `app_colors.dart` (ثوابت قديمة للتوافق) |
| `lib/l10n/` | نصوص الواجهة والترجمة | `app_ar.arb`، `app_en.arb` |
| `lib/core/` | أنواع مشتركة صغيرة دون اعتماد على الميزات | `result.dart`، `app_failure.dart` |
| `lib/domain/family/` | الهوية والأشخاص والوالدية وفترات الزواج والدخول والإفادات وروابط الرضاعة المحرّمة | `person.dart`، `family_tree.dart`، `parent_link.dart`، `union_period.dart`، `breastfeeding_link.dart`، `claim.dart`، `partial_date.dart` |
| `lib/domain/validation/` | سلامة الرسم ومنع الدورات وتعارض التواريخ وبوابة المحارم الكاملة (23 فئة) وأسبابها المنظمة | `graph_validator.dart`، `date_validator.dart`، `mahram_gate.dart` |
| `lib/domain/kinship/` | عقد المحرك والمعنى والدليل | `kinship_engine.dart`، `relation_code.dart`، `relation_evidence.dart` |
| `lib/domain/kinship/rules/` | قواعد القرابة الصريحة والمستنتجة | `lineage_rules.dart`، `sibling_rules.dart`، `sibling_constraint_index.dart`، `affinity_rules.dart`، `foster_rules.dart` (لقب الكافل/الكافلة بلا نسب)، `claim_rules.dart`، `composed_path_rules.dart`، `claim_sibling_bridge_index.dart`، `claim_lineage_path_rules.dart` |
| `lib/domain/kinship/resolution/` | معالجة المعاني المتكررة وترتيب الصلات | `relation_ranker.dart`، `evidence_merger.dart` |
| `lib/domain/layout/` | حساب المواقع ومسارات الوصلات دون Flutter: تخطيط Sugiyama مكيّف وفق 0042 (اتجاه rtl/ltr، أجيال لكل مكوّن، قيود ترتيب صلبة، مسحات وهدف موزون، إحصاءات `LayoutStats`، حافلة إخوة وممرات، وحدات ومواضع مستقرة) | `tree_layout.dart`، `node_position.dart`، `edge_route.dart` |
| `lib/domain/ports/` | عقود قراءة البيانات وحفظها دون تفاصيل التخزين | `family_repository.dart`، `media_store.dart`، `backup_store.dart`، `backup_reader.dart`، `backup_temp_storage.dart`، `atomic_family_repository.dart`، `restore_journal.dart`، `device_key_store.dart` |
| `lib/domain/backup/` | أنواع النسخ والمعاينة والحدود والأخطاء المصنّفة وبوابة ما قبل الكتابة | `backup_snapshot.dart`، `backup_errors.dart`، `backup_limits.dart`، `backup_preview.dart`، `forbidden_union_gate.dart` |
| `lib/application/family/` | تنسيق التعديلات والتراجع دون Widgets | `add_person.dart`، `shared_parent_sibling.dart`، `add_relative.dart`، `person_profile.dart`، `unlink_person.dart`، `undo_edit.dart` |
| `lib/application/perspective/` | تحديث المنظور وتجاهل النتائج القديمة | `change_center.dart`، `perspective_snapshot.dart` |
| `lib/application/backup/` | تدفق النسخ والاستعادة والمعاينة والتحقق قبل الاعتماد | `create_backup.dart`، `restore_backup.dart` |
| `lib/application/export/` | إخفاء البيانات الخاصة قبل رسم التصدير | `redact_tree.dart`، `export_snapshot.dart` |
| `lib/data/database/` | فتح القاعدة والمعاملات ومفتاح الجهاز والترحيل الذرّي | `app_database.dart`، `device_database.dart` |
| `lib/data/preferences/` | تخزين الإعدادات الذرّي | `preferences_store.dart` |
| `lib/data/database/tables/` | تعريف الجداول والفهارس | `people_table.dart`، `links_table.dart`، `merge_records_table.dart` (سجلات الدمج في المخطط v4) |
| `lib/data/database/migrations/` | ترقيات المخطط حسب الإصدار (الحالي v4: إضافة جدول سجلات الدمج بعد v3) | `migration_registry.dart` |
| `lib/data/repositories/` | تنفيذ عقود التخزين وتحويل السجلات | `local_family_repository.dart` |
| `lib/data/media/` | الصور والمصغرات ودورة حياتها | `local_media_store.dart` |
| `lib/data/backup/` | الملف المحمول v3 (يشمل دخول الاتحاد وتجاوز الإفادة وروابط الرضاعة) والقراءة المتوافقة مع v1/v2 وفحص السلامة والمؤقت والسجل | `backup_manifest.dart`، `backup_serializer.dart`، `backup_checksum.dart`، `archive_store.dart`، `archive_reader.dart`، `zip_directory_inspector.dart`، `local_backup_temp_storage.dart`، `local_restore_journal.dart` |
| `lib/platform/security/` | تغليف خدمات حماية الجهاز | `device_key_store.dart`، `local_auth.dart` |
| `lib/platform/sharing/` | تسليم الملف المنقح إلى نظام أندرويد | `image_share.dart` |
| `lib/shared/design/` | رموز التصميم المشتركة وفق 0042: خلفية سادة بلا سحاب/وهج، بطاقات موحدة عاجية/داكنة، رموز بطاقات الشجرة وحالات المركز/الزوج/المتوفى والخطوط، وأغلفة الصفحات والأوراق والحوارات والبطاقات (أُزيلت لوحة ألوان البطاقات العشرة) | `app_design_tokens.dart`، `app_design_colors.dart`، `app_background.dart`، `app_surfaces.dart`، `app_design.dart` |
| `lib/shared/widgets/` | مكونات عرض تستخدمها أكثر من ميزة | `person_avatar.dart`، `empty_state.dart` |
| `lib/shared/formatters/` | تحويل رموز المحرك والتاريخ إلى عبارات محلية | `kinship_label.dart`، `kinship_lineage_phrase.dart`، `kinship_path_label.dart`، `kinship_explanation_formatter.dart`، `partial_date_label.dart`، `person_lifespan_formatter.dart` |
| `lib/features/tree/rendering/` | رسم الخطوط وانتقاء العناصر الظاهرة | `edge_painter.dart`، `viewport_culler.dart` |
| `lib/features/tree/navigation/` | الكاميرا والزوم الدلالي والطي على مستوى الوحدات وعدّ الأشخاص وسجل المشاهد | `camera_controller.dart`، `branch_visibility.dart`، `scene_history.dart` |
| `lib/features/tree/view/` | شاشة الشجرة: التوسيط والملاءمة والزوم المثبت على الأصابع والبحث بالاسم والانتقال المتحرك | `tree_screen.dart` |
| `lib/features/tree/state/` | حالة الشجرة: تخطيط أساسي وتخطيط معروض معاد تدفقه عند الطي مع `previous` | `tree_controller.dart` |
| `lib/features/tree/widgets/` | مكونات الشجرة: بطاقة 136×76 وثلاثة أسطر وحالاتها، طبقة الطي، منتقي الشرح، وورقة البحث بالاسم | `tree_panel.dart`، `explain_target_picker.dart`، `tree_search_sheet.dart` |
| `lib/features/trees/view/` | شاشة إدارة الأشجار | `trees_screen.dart` |
| `lib/features/trees/state/` | حالة إدارة الأشجار | `trees_controller.dart` |
| `lib/features/trees/widgets/` | مكونات إدارة الأشجار | `trees_panel.dart` |
| `lib/features/people/view/` | شاشة البحث والأفراد | `people_screen.dart` |
| `lib/features/people/state/` | حالة البحث والأفراد | `people_controller.dart` |
| `lib/features/people/widgets/` | مكونات البحث والأفراد | `people_panel.dart` |
| `lib/features/person/view/` | شاشة ملف الفرد | `person_screen.dart` |
| `lib/features/person/state/` | حالة ملف الفرد | `person_controller.dart` |
| `lib/features/person/widgets/` | مكونات ملف الفرد وقسم الدخول/الرضاعة المحرّمة وقسم فصل المدموج | `person_panel.dart`، `person_union_section.dart`، `person_breastfeeding_section.dart`، `person_merge_section.dart` |
| `lib/features/relationships/view/` | شاشة الإضافة وتفسير القرابات | `relationships_screen.dart` |
| `lib/features/relationships/state/` | حالة الإضافة وتفسير القرابات | `relationships_controller.dart` |
| `lib/features/relationships/widgets/` | مكونات الإضافة وتفسير القرابات | `relationships_panel.dart`، `existing_person_picker.dart`، `other_parent_section.dart`، `same_other_parent_suggestion_card.dart`، `spouse_shortcut_buttons.dart`، `shared_parent_section.dart`، `relationship_explanation_panel.dart` |
| `lib/features/backup/view/` | شاشتا النسخ والاستعادة بغلاف `AppSheetSurface` والألوان المشتركة | `backup_screen.dart`، `restore_screen.dart` |
| `lib/features/backup/state/` | حالة النسخ والاستعادة | `backup_controller.dart`، `restore_controller.dart` |
| `lib/features/backup/widgets/` | مكونات النسخ والاستعادة (غير مستخدمة بعد) | — |
| `lib/features/export/view/` | شاشة تصدير الشجرة بغلاف `AppSheetSurface` والألوان المشتركة | `export_screen.dart` |
| `lib/features/export/state/` | حالة تصدير الشجرة | `export_controller.dart` |
| `lib/features/export/widgets/` | مكونات تصدير الشجرة (غير مستخدمة بعد) | `export_panel.dart` |
| `lib/features/settings/` | مجلد محفوظ للتوسعة فقط؛ شاشة الإعدادات الحالية في `lib/app/settings_page.dart` (المظهر واللغة فقط؛ أُزيل مبدّل ألوان البطاقات وفق 0042) | — |

## الاختبارات والأدوات

- test/domain وtest/application وtest/data تعكس الطبقات. تسمية ملف الاختبار باسم المصدر مع اللاحقة _test.dart.
- test/features لكل ميزة، وtest/widget للمكوّن المشترك، وtest/support للمساعدات دون نسخ التوقعات من qa/family.json.
- test/architecture لفحص قيود الاستيراد في N06. integration_test للتدفقات على أندرويد، وtool للأدوات التي يحتاجها المشروع دون أي بيانات عائلية فعلية.
- يحتفظ Git بالمجلدات الخالية عبر .gitkeep. احذف هذا الملف من مجلده فقط عند إضافة أول ملف متتبّع فيه.
