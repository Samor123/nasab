import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nasab/l10n/app_localizations.dart';

const List<String> _shellKeys = <String>[
  'appTitle',
  'appTagline',
  'navTree',
  'navPeople',
  'navTrees',
  'navSettings',
  'treeShellTitle',
  'treeShellBody',
  'peopleShellTitle',
  'peopleShellBody',
  'treesShellTitle',
  'treesShellBody',
  'settingsAppearanceSection',
  'settingsLanguageSection',
  'settingsThemeSystem',
  'settingsThemeLight',
  'settingsThemeDark',
  'settingsLanguageSystem',
  'settingsLanguageArabic',
  'settingsLanguageEnglish',
  'settingsAppearanceNote',
];

Map<String, dynamic> _readArb(String path) {
  final Object? decoded = jsonDecode(File(path).readAsStringSync());
  expect(decoded, isA<Map<String, dynamic>>(), reason: path);
  return decoded! as Map<String, dynamic>;
}

void main() {
  test('Arabic and English ARB files keep the same non-empty keys', () {
    final Map<String, dynamic> english = _readArb('lib/l10n/app_en.arb');
    final Map<String, dynamic> arabic = _readArb('lib/l10n/app_ar.arb');

    final Set<String> englishKeys = english.keys
        .where((String key) => !key.startsWith('@'))
        .toSet();
    final Set<String> arabicKeys = arabic.keys
        .where((String key) => !key.startsWith('@'))
        .toSet();

    expect(englishKeys, arabicKeys);
    expect(englishKeys, containsAll(_shellKeys));
    final RegExp onlyQuestionMarks = RegExp(r'^[?؟\s]+$');
    for (final String key in englishKeys) {
      expect(english[key], isA<String>(), reason: 'en $key');
      expect(arabic[key], isA<String>(), reason: 'ar $key');
      final String enValue = english[key] as String;
      final String arValue = arabic[key] as String;
      expect(enValue.trim(), isNotEmpty, reason: 'en $key');
      expect(arValue.trim(), isNotEmpty, reason: 'ar $key');
      expect(onlyQuestionMarks.hasMatch(enValue), isFalse, reason: 'en $key');
      expect(onlyQuestionMarks.hasMatch(arValue), isFalse, reason: 'ar $key');
      expect(enValue.contains('\uFFFD'), isFalse, reason: 'en $key');
      expect(arValue.contains('\uFFFD'), isFalse, reason: 'ar $key');
      expect(RegExp(r'\?\?|؟؟').hasMatch(enValue), isFalse, reason: 'en $key');
      expect(RegExp(r'\?\?|؟؟').hasMatch(arValue), isFalse, reason: 'ar $key');
    }
    for (final String key in english.keys.where(
      (String key) => key.startsWith('@') && key != '@@locale',
    )) {
      expect(englishKeys, contains(key.substring(1)), reason: key);
    }
    for (final String key in arabic.keys.where(
      (String key) => key.startsWith('@') && key != '@@locale',
    )) {
      expect(arabicKeys, contains(key.substring(1)), reason: key);
    }
  });

  test('generated localizations expose shell strings in both languages', () {
    final AppLocalizations arabic = lookupAppLocalizations(const Locale('ar'));
    final AppLocalizations english = lookupAppLocalizations(const Locale('en'));

    expect(AppLocalizations.supportedLocales, const <Locale>[
      Locale('ar'),
      Locale('en'),
    ]);
    expect(arabic.appTitle, 'نَسَب');
    expect(english.appTitle, 'Nasab');
    expect(arabic.navTree, 'الشجرة');
    expect(arabic.navPeople, 'الأفراد');
    expect(arabic.navTrees, 'أشجاري');
    expect(arabic.navSettings, 'الإعدادات');
    expect(english.navTree, 'Tree');
    expect(english.navPeople, 'People');
    expect(english.navTrees, 'My trees');
    expect(english.navSettings, 'Settings');
    expect(arabic.settingsLanguageArabic, 'العربية');
    expect(arabic.settingsLanguageEnglish, 'الإنجليزية');
    expect(english.settingsLanguageArabic, 'Arabic');
    expect(english.settingsLanguageEnglish, 'English');
    expect(arabic.settingsThemeDark, 'داكن');
    expect(english.settingsThemeDark, 'Dark');
    expect(arabic.treeExplainTargetsTitle, 'اختر شخصًا لشرح القرابة');
    expect(english.treeExplainTargetsTitle, 'Choose a person to explain');
    expect(arabic.treeFitAll, 'ملاءمة الكل');
    expect(english.treeFitAll, 'Fit all');
    expect(arabic.treeFitCore, 'ملاءمة المركز وجيلين');
    expect(english.treeFitCore, 'Fit center and two generations');
    expect(arabic.treeZoomOverview, 'نظرة عامة');
    expect(english.treeZoomOverview, 'Overview');
    expect(arabic.treeZoomStandard, 'عرض قياسي');
    expect(english.treeZoomStandard, 'Standard view');
    expect(arabic.treeZoomDetail, 'عرض تفصيلي');
    expect(english.treeZoomDetail, 'Detail view');
    expect(arabic.treeSearchOpen, 'بحث بالاسم');
    expect(english.treeSearchOpen, 'Search by name');
    expect(arabic.treeSearchHint, 'ابحث بالاسم');
    expect(english.treeSearchHint, 'Search by name');
    expect(arabic.treeSearchClear, 'مسح البحث');
    expect(english.treeSearchClear, 'Clear search');
    expect(arabic.treeSearchEmpty, 'لا توجد نتائج');
    expect(english.treeSearchEmpty, 'No results');
    expect(arabic.treeSearchMovedTo('سارة'), 'انتقلت العارضة إلى سارة');
    expect(english.treeSearchMovedTo('Sarah'), 'Moved view to Sarah');
    expect(arabic.treeRepeatBadgeSemantics('٢'), 'يظهر في ٢ مواضع أخرى');
    expect(english.treeRepeatBadgeSemantics('2'), 'Appears in 2 other places');
    expect(arabic.treeCollapsedBranchWithCount('٣'), 'فرع مطوي — ٣');
    expect(english.treeCollapsedBranchWithCount('3'), 'Collapsed branch — 3');
    expect(arabic.treeCollapseBranchFor('أحمد'), 'طيّ فرع أحمد');
    expect(english.treeCollapseBranchFor('Ahmad'), "Collapse Ahmad's branch");
    expect(arabic.treeExpandBranchFor('أحمد'), 'فتح فرع أحمد');
    expect(english.treeExpandBranchFor('Ahmad'), "Expand Ahmad's branch");
    final Map<String, dynamic> arabicArb = _readArb('lib/l10n/app_ar.arb');
    expect(
      arabicArb.keys.where((String key) => key.contains('settingsCardPalette')),
      isEmpty,
    );
    expect(arabic.relationBrotherUnspecified, 'أخي');
    expect(arabic.relationSisterUnspecified, 'أختي');
    expect(arabic.relationSiblingUnspecified, 'أخي أو أختي');
    expect(english.relationBrotherUnspecified, 'My brother');
    expect(english.relationSisterUnspecified, 'My sister');
    expect(english.relationSiblingUnspecified, 'My brother or sister');
    expect(arabic.kinshipAlternativesSeparator, ' أو ');
    expect(english.kinshipAlternativesSeparator, ' or ');
    expect(
      arabic.siblingTypeUnspecifiedMissingMother,
      'نوع الأخوّة غير محدد: لم تُسجَّل والدة أحد الطرفين أو كلاهما.',
    );
    expect(
      english.siblingTypeUnspecifiedMissingMother,
      'Sibling type is unspecified: the mother of one or both sides is not recorded.',
    );
    expect(
      arabic.siblingTypeUnspecifiedMissingFather,
      'نوع الأخوّة غير محدد: لم يُسجَّل والد أحد الطرفين أو كلاهما.',
    );
    expect(
      arabic.siblingTypeUnspecifiedGeneralClaim,
      'نوع الأخوّة غير محدد: الإفادة المسجلة لم تحدد النوع.',
    );
    expect(
      arabic.siblingTypeUnspecifiedInsufficientData,
      'نوع الأخوّة غير محدد: البيانات المؤكدة لا تكفي لتحديده.',
    );
    expect(
      arabic.relationClaimDerivedNotice,
      'جزء من هذه الصلة مبني على إفادة أخوة مسجلة لم تُثبت برابط والدية.',
    );
    expect(
      english.relationClaimDerivedNotice,
      'Part of this relation is based on a recorded sibling declaration not confirmed by a parent link.',
    );
    expect(
      arabic.claimSiblingStepUnspecified('خالد', 'محمد'),
      'إفادة أخوة مسجلة بين خالد ومحمد (نوع الأخوة غير محدد)',
    );
    expect(
      english.claimSiblingStepUnspecified('Khalid', 'Muhammad'),
      'Recorded sibling declaration between Khalid and Muhammad (sibling type unspecified)',
    );
    expect(
      arabic.claimSiblingStepFull('خالد', 'محمد'),
      'إفادة أخوة شقيقة مسجلة بين خالد ومحمد',
    );
    expect(
      english.claimSiblingStepFull('Khalid', 'Muhammad'),
      'Recorded full-sibling declaration between Khalid and Muhammad',
    );
    expect(
      arabic.claimSiblingStepPaternal('خالد', 'محمد'),
      'إفادة أخوة لأب مسجلة بين خالد ومحمد',
    );
    expect(
      english.claimSiblingStepPaternal('Khalid', 'Muhammad'),
      'Recorded paternal half-sibling declaration between Khalid and Muhammad',
    );
    expect(
      arabic.claimSiblingStepMaternal('خالد', 'محمد'),
      'إفادة أخوة لأم مسجلة بين خالد ومحمد',
    );
    expect(
      english.claimSiblingStepMaternal('Khalid', 'Muhammad'),
      'Recorded maternal half-sibling declaration between Khalid and Muhammad',
    );
    expect(
      arabic.addSharedParentUnknownGuidance('أحمد'),
      'لن يُضاف والد الآن. ستُسجَّل الإفادة في الاتجاهين، وقد تُستنتج بعض علاقات الأقارب في الذاكرة من الإفادة دون إنشاء والد أو رابط والدية. لإظهار بقية الصلات أضف الوالد الناقص لـأحمد وللطرف الآخر لاحقًا أو أعد إضافة الأخوة نفسها.',
    );
    expect(
      english.addSharedParentUnknownGuidance('Ahmad'),
      'No parent will be added now. A declaration will be recorded in both directions, and some relations may be inferred in memory from the declaration without creating a parent or a parent link. To show the remaining relations, add the missing parent for Ahmad and for the other party later, or re-add the same sibling relation.',
    );
    expect(
      arabic.addErrorForbiddenAffinityStepdaughter,
      'هذه الزيجة محرمة بالمصاهرة: الربيبة تحرم بالدخول بأمها.',
    );
    expect(
      english.addErrorForbiddenAffinityStepdaughter,
      'Forbidden by affinity: a stepdaughter is prohibited after consummation with her mother.',
    );
    expect(
      arabic.addErrorForbiddenBreastfeeding,
      'هذه الزيجة محرمة بالرضاعة: الرضاع يحرّم ما يحرّمه النسب والمصاهرة.',
    );
    expect(
      english.addErrorForbiddenBreastfeeding,
      'Forbidden by breastfeeding: milk kinship prohibits what lineage and affinity prohibit.',
    );
    expect(arabic.addSpouseConsummatedLabel, 'تم الدخول بالزوجة');
    expect(english.addSpouseConsummatedLabel, 'Consummated');
    expect(arabic.addBreastfeedingTitle, 'الرضاعة المحرمة');
    expect(english.addBreastfeedingTitle, 'Breastfeeding (mahram)');
    expect(arabic.personUnionsSection, 'الزيجات');
    expect(english.personUnionsSection, 'Marriages');
    expect(
      <String>{
        arabic.navTree,
        arabic.navPeople,
        arabic.navTrees,
        arabic.navSettings,
      }.length,
      4,
    );
    expect(
      <String>{
        english.navTree,
        english.navPeople,
        english.navTrees,
        english.navSettings,
      }.length,
      4,
    );
  });
}
