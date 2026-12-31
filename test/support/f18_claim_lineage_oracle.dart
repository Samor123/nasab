import 'package:nasab/domain/kinship/relation_code.dart';

/// One frozen F18 oracle row for the owner's claim-derived sibling scenario.
///
/// The expectations are literal Arabic and English card/explanation labels and
/// the composed-layout flag, fixed in docs/decisions/0037 before production
/// code and not edited after passing.
class F18ClaimLineageOracleRow {
  const F18ClaimLineageOracleRow({
    required this.centerId,
    required this.targetId,
    required this.code,
    required this.arabic,
    required this.english,
    required this.composedLayout,
  });

  final String centerId;
  final String targetId;
  final RelationCode code;
  final String arabic;
  final String english;
  final bool composedLayout;
}

/// One frozen unknown-sex oracle case for the same owner family.
class F18UnknownSexOracleRow {
  const F18UnknownSexOracleRow({
    required this.id,
    required this.centerId,
    required this.targetId,
    required this.nullSexPersonId,
    required this.code,
    required this.arabic,
    required this.english,
    required this.composedLayout,
  });

  final String id;
  final String centerId;
  final String targetId;

  /// Person whose recorded sex is cleared to null for this case.
  final String nullSexPersonId;
  final RelationCode code;
  final String arabic;
  final String english;
  final bool composedLayout;
}

/// The five synthetic people of the frozen owner scenario.
const Map<String, String> f18OwnerNames = <String, String>{
  'me': 'أنا',
  'mom': 'سارة',
  'mgf': 'محمد',
  'uncle': 'خالد',
  'son': 'عمر',
};

/// All 20 ordered pairs of the frozen owner scenario.
const List<F18ClaimLineageOracleRow> f18OwnerOracle =
    <F18ClaimLineageOracleRow>[
      F18ClaimLineageOracleRow(
        centerId: 'son',
        targetId: 'uncle',
        code: RelationCode.father,
        arabic: 'أبي',
        english: 'My father',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'son',
        targetId: 'mgf',
        code: RelationCode.paternalUncle,
        arabic: 'عمي',
        english: 'My paternal uncle',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'son',
        targetId: 'mom',
        code: RelationCode.paternalUncleDaughter,
        arabic: 'ابنة عمي',
        english: "My paternal uncle's daughter",
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'son',
        targetId: 'me',
        code: RelationCode.paternalDistantCousinMale,
        arabic: 'ابن ابنة عمي',
        english: 'son of daughter of my paternal uncle',
        composedLayout: true,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'mom',
        targetId: 'mgf',
        code: RelationCode.father,
        arabic: 'أبي',
        english: 'My father',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'mom',
        targetId: 'me',
        code: RelationCode.son,
        arabic: 'ابني',
        english: 'My son',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'mom',
        targetId: 'uncle',
        code: RelationCode.paternalUncle,
        arabic: 'عمي',
        english: 'My paternal uncle',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'mom',
        targetId: 'son',
        code: RelationCode.paternalUncleSon,
        arabic: 'ابن عمي',
        english: "My paternal uncle's son",
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'me',
        targetId: 'mom',
        code: RelationCode.mother,
        arabic: 'أمي',
        english: 'My mother',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'me',
        targetId: 'mgf',
        code: RelationCode.maternalGrandfather,
        arabic: 'جدي لأمي',
        english: 'My maternal grandfather',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'me',
        targetId: 'uncle',
        code: RelationCode.maternalGreatUncle,
        arabic: 'عم أمي',
        english: 'paternal uncle of my mother',
        composedLayout: true,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'me',
        targetId: 'son',
        code: RelationCode.maternalDistantCousinMale,
        arabic: 'ابن عم أمي',
        english: 'son of paternal uncle of my mother',
        composedLayout: true,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'mgf',
        targetId: 'mom',
        code: RelationCode.daughter,
        arabic: 'ابنتي',
        english: 'My daughter',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'mgf',
        targetId: 'me',
        code: RelationCode.daughtersSon,
        arabic: 'حفيدي من ابنتي',
        english: "My daughter's son",
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'mgf',
        targetId: 'uncle',
        code: RelationCode.brotherUnspecified,
        arabic: 'أخي',
        english: 'My brother',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'mgf',
        targetId: 'son',
        code: RelationCode.brothersSon,
        arabic: 'ابن أخي',
        english: "My brother's son",
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'uncle',
        targetId: 'son',
        code: RelationCode.son,
        arabic: 'ابني',
        english: 'My son',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'uncle',
        targetId: 'mgf',
        code: RelationCode.undetermined,
        arabic: 'لم تتحدد القرابة من البيانات المتاحة',
        english: 'Kinship could not be determined from the available data',
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'uncle',
        targetId: 'mom',
        code: RelationCode.brothersDaughter,
        arabic: 'ابنة أخي',
        english: "My brother's daughter",
        composedLayout: false,
      ),
      F18ClaimLineageOracleRow(
        centerId: 'uncle',
        targetId: 'me',
        code: RelationCode.siblingsDescendantMale,
        arabic: 'حفيد أحد إخوتي',
        english: "My sibling's grandson",
        composedLayout: false,
      ),
    ];

/// The five frozen unknown-sex cases (four with `uncle.sex == null` and one
/// with `me.sex == null`).
const List<F18UnknownSexOracleRow> f18UnknownSexOracle =
    <F18UnknownSexOracleRow>[
      F18UnknownSexOracleRow(
        id: 'mom-uncle-unknown-branch-sex',
        centerId: 'mom',
        targetId: 'uncle',
        nullSexPersonId: 'uncle',
        code: RelationCode.fatherSiblingUnspecified,
        arabic: 'عمي أو عمتي',
        english: "My father's brother or sister",
        composedLayout: false,
      ),
      F18UnknownSexOracleRow(
        id: 'me-uncle-unknown-branch-sex',
        centerId: 'me',
        targetId: 'uncle',
        nullSexPersonId: 'uncle',
        code: RelationCode.maternalGreatSiblingUnspecified,
        arabic: 'عم أمي أو عمة أمي',
        english:
            'paternal uncle of my mother or paternal aunt of my mother',
        composedLayout: true,
      ),
      F18UnknownSexOracleRow(
        id: 'me-son-unknown-branch-sex',
        centerId: 'me',
        targetId: 'son',
        nullSexPersonId: 'uncle',
        code: RelationCode.maternalDistantCousinMale,
        arabic: 'ابن عم أمي أو ابن عمة أمي',
        english:
            'son of paternal uncle of my mother or son of paternal aunt of my mother',
        composedLayout: true,
      ),
      F18UnknownSexOracleRow(
        id: 'mom-son-unknown-branch-sex',
        centerId: 'mom',
        targetId: 'son',
        nullSexPersonId: 'uncle',
        code: RelationCode.paternalCousinMale,
        arabic: 'ابن أحد إخوة أبي',
        english: "My father's sibling's son",
        composedLayout: false,
      ),
      F18UnknownSexOracleRow(
        id: 'son-me-unknown-target-sex',
        centerId: 'son',
        targetId: 'me',
        nullSexPersonId: 'me',
        code: RelationCode.paternalDistantCousinUnspecified,
        arabic: 'ابن ابنة عمي أو ابنة ابنة عمي',
        english:
            'son of daughter of my paternal uncle or daughter of daughter of my paternal uncle',
        composedLayout: true,
      ),
    ];

/// Frozen explanation sentences for the two composed owner-scenario paths.
const String f18SonToMeExplanationArabic =
    'أبي خالد، إفادة أخوة مسجلة بين خالد ومحمد (نوع الأخوة غير محدد)، ابنته سارة، ابنها أنا. إذن أنا ابن ابنة عمي.';
const String f18SonToMeExplanationEnglish =
    'My father خالد, Recorded sibling declaration between خالد and محمد (sibling type unspecified), his daughter سارة, her son أنا. So أنا is son of daughter of my paternal uncle.';
const String f18MeToSonExplanationArabic =
    'أمي سارة، أبوها محمد، إفادة أخوة مسجلة بين محمد وخالد (نوع الأخوة غير محدد)، ابنه عمر. إذن عمر ابن عم أمي.';
const String f18MeToSonExplanationEnglish =
    'My mother سارة, her father محمد, Recorded sibling declaration between محمد and خالد (sibling type unspecified), his son عمر. So عمر is son of paternal uncle of my mother.';

/// Frozen new/updated l10n literals for F18.
const String f18ClaimDerivedNoticeArabic =
    'جزء من هذه الصلة مبني على إفادة أخوة مسجلة لم تُثبت برابط والدية.';
const String f18ClaimDerivedNoticeEnglish =
    'Part of this relation is based on a recorded sibling declaration not confirmed by a parent link.';
const String f18ClaimSiblingStepUnspecifiedArabic =
    'إفادة أخوة مسجلة بين {first} و{second} (نوع الأخوة غير محدد)';
const String f18ClaimSiblingStepUnspecifiedEnglish =
    'Recorded sibling declaration between {first} and {second} (sibling type unspecified)';
const String f18ClaimSiblingStepFullArabic =
    'إفادة أخوة شقيقة مسجلة بين {first} و{second}';
const String f18ClaimSiblingStepFullEnglish =
    'Recorded full-sibling declaration between {first} and {second}';
const String f18ClaimSiblingStepPaternalArabic =
    'إفادة أخوة لأب مسجلة بين {first} و{second}';
const String f18ClaimSiblingStepPaternalEnglish =
    'Recorded paternal half-sibling declaration between {first} and {second}';
const String f18ClaimSiblingStepMaternalArabic =
    'إفادة أخوة لأم مسجلة بين {first} و{second}';
const String f18ClaimSiblingStepMaternalEnglish =
    'Recorded maternal half-sibling declaration between {first} and {second}';
const String f18SharedParentGuidanceArabic =
    'لن يُضاف والد الآن. ستُسجَّل الإفادة في الاتجاهين، وقد تُستنتج بعض علاقات الأقارب في الذاكرة من الإفادة دون إنشاء والد أو رابط والدية. لإظهار بقية الصلات أضف الوالد الناقص لـ{subject} وللطرف الآخر لاحقًا أو أعد إضافة الأخوة نفسها.';
const String f18SharedParentGuidanceEnglish =
    'No parent will be added now. A declaration will be recorded in both directions, and some relations may be inferred in memory from the declaration without creating a parent or a parent link. To show the remaining relations, add the missing parent for {subject} and for the other party later, or re-add the same sibling relation.';
