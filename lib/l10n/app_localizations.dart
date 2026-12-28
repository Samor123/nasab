import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @relationFather.
  ///
  /// In en, this message translates to:
  /// **'My father'**
  String get relationFather;

  /// No description provided for @relationMother.
  ///
  /// In en, this message translates to:
  /// **'My mother'**
  String get relationMother;

  /// No description provided for @relationSon.
  ///
  /// In en, this message translates to:
  /// **'My son'**
  String get relationSon;

  /// No description provided for @relationDaughter.
  ///
  /// In en, this message translates to:
  /// **'My daughter'**
  String get relationDaughter;

  /// No description provided for @relationChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My son or daughter'**
  String get relationChildUnspecified;

  /// No description provided for @relationFullBrother.
  ///
  /// In en, this message translates to:
  /// **'My full brother'**
  String get relationFullBrother;

  /// No description provided for @relationFullSister.
  ///
  /// In en, this message translates to:
  /// **'My full sister'**
  String get relationFullSister;

  /// No description provided for @relationFullSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My full brother or sister'**
  String get relationFullSiblingUnspecified;

  /// No description provided for @relationPaternalBrother.
  ///
  /// In en, this message translates to:
  /// **'My paternal half-brother'**
  String get relationPaternalBrother;

  /// No description provided for @relationPaternalSister.
  ///
  /// In en, this message translates to:
  /// **'My paternal half-sister'**
  String get relationPaternalSister;

  /// No description provided for @relationPaternalSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My paternal half-brother or sister'**
  String get relationPaternalSiblingUnspecified;

  /// No description provided for @relationMaternalBrother.
  ///
  /// In en, this message translates to:
  /// **'My maternal half-brother'**
  String get relationMaternalBrother;

  /// No description provided for @relationMaternalSister.
  ///
  /// In en, this message translates to:
  /// **'My maternal half-sister'**
  String get relationMaternalSister;

  /// No description provided for @relationMaternalSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My maternal half-brother or sister'**
  String get relationMaternalSiblingUnspecified;

  /// No description provided for @relationBrotherUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My brother (sibling type unspecified)'**
  String get relationBrotherUnspecified;

  /// No description provided for @relationSisterUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My sister (sibling type unspecified)'**
  String get relationSisterUnspecified;

  /// No description provided for @relationSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My brother or sister (sibling type unspecified)'**
  String get relationSiblingUnspecified;

  /// No description provided for @relationPaternalGrandfather.
  ///
  /// In en, this message translates to:
  /// **'My paternal grandfather'**
  String get relationPaternalGrandfather;

  /// No description provided for @relationPaternalGrandmother.
  ///
  /// In en, this message translates to:
  /// **'My paternal grandmother'**
  String get relationPaternalGrandmother;

  /// No description provided for @relationMaternalGrandfather.
  ///
  /// In en, this message translates to:
  /// **'My maternal grandfather'**
  String get relationMaternalGrandfather;

  /// No description provided for @relationMaternalGrandmother.
  ///
  /// In en, this message translates to:
  /// **'My maternal grandmother'**
  String get relationMaternalGrandmother;

  /// No description provided for @relationPaternalGreatGrandfather.
  ///
  /// In en, this message translates to:
  /// **'My paternal great-grandfather'**
  String get relationPaternalGreatGrandfather;

  /// No description provided for @relationPaternalGreatGrandmother.
  ///
  /// In en, this message translates to:
  /// **'My paternal great-grandmother'**
  String get relationPaternalGreatGrandmother;

  /// No description provided for @relationMaternalGreatGrandfather.
  ///
  /// In en, this message translates to:
  /// **'My maternal great-grandfather'**
  String get relationMaternalGreatGrandfather;

  /// No description provided for @relationMaternalGreatGrandmother.
  ///
  /// In en, this message translates to:
  /// **'My maternal great-grandmother'**
  String get relationMaternalGreatGrandmother;

  /// No description provided for @relationSonsSon.
  ///
  /// In en, this message translates to:
  /// **'My son\'s son'**
  String get relationSonsSon;

  /// No description provided for @relationSonsDaughter.
  ///
  /// In en, this message translates to:
  /// **'My son\'s daughter'**
  String get relationSonsDaughter;

  /// No description provided for @relationSonsChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My son\'s son or daughter'**
  String get relationSonsChildUnspecified;

  /// No description provided for @relationDaughtersSon.
  ///
  /// In en, this message translates to:
  /// **'My daughter\'s son'**
  String get relationDaughtersSon;

  /// No description provided for @relationDaughtersDaughter.
  ///
  /// In en, this message translates to:
  /// **'My daughter\'s daughter'**
  String get relationDaughtersDaughter;

  /// No description provided for @relationDaughtersChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My daughter\'s son or daughter'**
  String get relationDaughtersChildUnspecified;

  /// No description provided for @relationGrandson.
  ///
  /// In en, this message translates to:
  /// **'My grandson'**
  String get relationGrandson;

  /// No description provided for @relationGranddaughter.
  ///
  /// In en, this message translates to:
  /// **'My granddaughter'**
  String get relationGranddaughter;

  /// No description provided for @relationGrandchildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My grandson or granddaughter'**
  String get relationGrandchildUnspecified;

  /// No description provided for @relationGreatGrandson.
  ///
  /// In en, this message translates to:
  /// **'My great-grandson'**
  String get relationGreatGrandson;

  /// No description provided for @relationGreatGranddaughter.
  ///
  /// In en, this message translates to:
  /// **'My great-granddaughter'**
  String get relationGreatGranddaughter;

  /// No description provided for @relationGreatGrandchildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My great-grandson or great-granddaughter'**
  String get relationGreatGrandchildUnspecified;

  /// No description provided for @relationBrothersSon.
  ///
  /// In en, this message translates to:
  /// **'My brother\'s son'**
  String get relationBrothersSon;

  /// No description provided for @relationBrothersDaughter.
  ///
  /// In en, this message translates to:
  /// **'My brother\'s daughter'**
  String get relationBrothersDaughter;

  /// No description provided for @relationBrothersChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My brother\'s son or daughter'**
  String get relationBrothersChildUnspecified;

  /// No description provided for @relationSistersSon.
  ///
  /// In en, this message translates to:
  /// **'My sister\'s son'**
  String get relationSistersSon;

  /// No description provided for @relationSistersDaughter.
  ///
  /// In en, this message translates to:
  /// **'My sister\'s daughter'**
  String get relationSistersDaughter;

  /// No description provided for @relationSistersChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My sister\'s son or daughter'**
  String get relationSistersChildUnspecified;

  /// No description provided for @relationSiblingsSon.
  ///
  /// In en, this message translates to:
  /// **'My sibling\'s son'**
  String get relationSiblingsSon;

  /// No description provided for @relationSiblingsDaughter.
  ///
  /// In en, this message translates to:
  /// **'My sibling\'s daughter'**
  String get relationSiblingsDaughter;

  /// No description provided for @relationSiblingsChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My sibling\'s son or daughter'**
  String get relationSiblingsChildUnspecified;

  /// No description provided for @relationSiblingsDescendantMale.
  ///
  /// In en, this message translates to:
  /// **'My sibling\'s grandson'**
  String get relationSiblingsDescendantMale;

  /// No description provided for @relationSiblingsDescendantFemale.
  ///
  /// In en, this message translates to:
  /// **'My sibling\'s granddaughter'**
  String get relationSiblingsDescendantFemale;

  /// No description provided for @relationSiblingsDescendantUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My sibling\'s grandson or granddaughter'**
  String get relationSiblingsDescendantUnspecified;

  /// No description provided for @relationPaternalUncle.
  ///
  /// In en, this message translates to:
  /// **'My paternal uncle'**
  String get relationPaternalUncle;

  /// No description provided for @relationPaternalAunt.
  ///
  /// In en, this message translates to:
  /// **'My paternal aunt'**
  String get relationPaternalAunt;

  /// No description provided for @relationFatherSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My father\'s brother or sister'**
  String get relationFatherSiblingUnspecified;

  /// No description provided for @relationMaternalUncle.
  ///
  /// In en, this message translates to:
  /// **'My maternal uncle'**
  String get relationMaternalUncle;

  /// No description provided for @relationMaternalAunt.
  ///
  /// In en, this message translates to:
  /// **'My maternal aunt'**
  String get relationMaternalAunt;

  /// No description provided for @relationMotherSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My mother\'s brother or sister'**
  String get relationMotherSiblingUnspecified;

  /// No description provided for @relationPaternalGreatUncle.
  ///
  /// In en, this message translates to:
  /// **'My paternal great-uncle'**
  String get relationPaternalGreatUncle;

  /// No description provided for @relationPaternalGreatAunt.
  ///
  /// In en, this message translates to:
  /// **'My paternal great-aunt'**
  String get relationPaternalGreatAunt;

  /// No description provided for @relationPaternalGreatSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My paternal great-uncle or great-aunt'**
  String get relationPaternalGreatSiblingUnspecified;

  /// No description provided for @relationMaternalGreatUncle.
  ///
  /// In en, this message translates to:
  /// **'My maternal great-uncle'**
  String get relationMaternalGreatUncle;

  /// No description provided for @relationMaternalGreatAunt.
  ///
  /// In en, this message translates to:
  /// **'My maternal great-aunt'**
  String get relationMaternalGreatAunt;

  /// No description provided for @relationMaternalGreatSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My maternal great-uncle or great-aunt'**
  String get relationMaternalGreatSiblingUnspecified;

  /// No description provided for @relationPaternalUncleSon.
  ///
  /// In en, this message translates to:
  /// **'My paternal uncle\'s son'**
  String get relationPaternalUncleSon;

  /// No description provided for @relationPaternalUncleDaughter.
  ///
  /// In en, this message translates to:
  /// **'My paternal uncle\'s daughter'**
  String get relationPaternalUncleDaughter;

  /// No description provided for @relationPaternalUncleChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My paternal uncle\'s son or daughter'**
  String get relationPaternalUncleChildUnspecified;

  /// No description provided for @relationPaternalAuntSon.
  ///
  /// In en, this message translates to:
  /// **'My paternal aunt\'s son'**
  String get relationPaternalAuntSon;

  /// No description provided for @relationPaternalAuntDaughter.
  ///
  /// In en, this message translates to:
  /// **'My paternal aunt\'s daughter'**
  String get relationPaternalAuntDaughter;

  /// No description provided for @relationPaternalAuntChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My paternal aunt\'s son or daughter'**
  String get relationPaternalAuntChildUnspecified;

  /// No description provided for @relationMaternalUncleSon.
  ///
  /// In en, this message translates to:
  /// **'My maternal uncle\'s son'**
  String get relationMaternalUncleSon;

  /// No description provided for @relationMaternalUncleDaughter.
  ///
  /// In en, this message translates to:
  /// **'My maternal uncle\'s daughter'**
  String get relationMaternalUncleDaughter;

  /// No description provided for @relationMaternalUncleChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My maternal uncle\'s son or daughter'**
  String get relationMaternalUncleChildUnspecified;

  /// No description provided for @relationMaternalAuntSon.
  ///
  /// In en, this message translates to:
  /// **'My maternal aunt\'s son'**
  String get relationMaternalAuntSon;

  /// No description provided for @relationMaternalAuntDaughter.
  ///
  /// In en, this message translates to:
  /// **'My maternal aunt\'s daughter'**
  String get relationMaternalAuntDaughter;

  /// No description provided for @relationMaternalAuntChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My maternal aunt\'s son or daughter'**
  String get relationMaternalAuntChildUnspecified;

  /// No description provided for @relationPaternalCousinMale.
  ///
  /// In en, this message translates to:
  /// **'My father\'s sibling\'s son'**
  String get relationPaternalCousinMale;

  /// No description provided for @relationPaternalCousinFemale.
  ///
  /// In en, this message translates to:
  /// **'My father\'s sibling\'s daughter'**
  String get relationPaternalCousinFemale;

  /// No description provided for @relationPaternalCousinUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My father\'s sibling\'s son or daughter'**
  String get relationPaternalCousinUnspecified;

  /// No description provided for @relationMaternalCousinMale.
  ///
  /// In en, this message translates to:
  /// **'My mother\'s sibling\'s son'**
  String get relationMaternalCousinMale;

  /// No description provided for @relationMaternalCousinFemale.
  ///
  /// In en, this message translates to:
  /// **'My mother\'s sibling\'s daughter'**
  String get relationMaternalCousinFemale;

  /// No description provided for @relationMaternalCousinUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My mother\'s sibling\'s son or daughter'**
  String get relationMaternalCousinUnspecified;

  /// No description provided for @relationPaternalDistantCousinMale.
  ///
  /// In en, this message translates to:
  /// **'Distant paternal male cousin'**
  String get relationPaternalDistantCousinMale;

  /// No description provided for @relationPaternalDistantCousinFemale.
  ///
  /// In en, this message translates to:
  /// **'Distant paternal female cousin'**
  String get relationPaternalDistantCousinFemale;

  /// No description provided for @relationPaternalDistantCousinUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Distant paternal cousin'**
  String get relationPaternalDistantCousinUnspecified;

  /// No description provided for @relationMaternalDistantCousinMale.
  ///
  /// In en, this message translates to:
  /// **'Distant maternal male cousin'**
  String get relationMaternalDistantCousinMale;

  /// No description provided for @relationMaternalDistantCousinFemale.
  ///
  /// In en, this message translates to:
  /// **'Distant maternal female cousin'**
  String get relationMaternalDistantCousinFemale;

  /// No description provided for @relationMaternalDistantCousinUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Distant maternal cousin'**
  String get relationMaternalDistantCousinUnspecified;

  /// No description provided for @relationWife.
  ///
  /// In en, this message translates to:
  /// **'My wife'**
  String get relationWife;

  /// No description provided for @relationHusband.
  ///
  /// In en, this message translates to:
  /// **'My husband'**
  String get relationHusband;

  /// No description provided for @relationSpouseUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My husband or wife'**
  String get relationSpouseUnspecified;

  /// No description provided for @relationBrothersWife.
  ///
  /// In en, this message translates to:
  /// **'My brother\'s wife'**
  String get relationBrothersWife;

  /// No description provided for @relationSistersHusband.
  ///
  /// In en, this message translates to:
  /// **'My sister\'s husband'**
  String get relationSistersHusband;

  /// No description provided for @relationSonsWife.
  ///
  /// In en, this message translates to:
  /// **'My son\'s wife'**
  String get relationSonsWife;

  /// No description provided for @relationDaughtersHusband.
  ///
  /// In en, this message translates to:
  /// **'My daughter\'s husband'**
  String get relationDaughtersHusband;

  /// No description provided for @relationWifesSistersHusband.
  ///
  /// In en, this message translates to:
  /// **'My wife\'s sister\'s husband'**
  String get relationWifesSistersHusband;

  /// No description provided for @relationHusbandsBrothersWife.
  ///
  /// In en, this message translates to:
  /// **'My husband\'s brother\'s wife'**
  String get relationHusbandsBrothersWife;

  /// No description provided for @relationCoWife.
  ///
  /// In en, this message translates to:
  /// **'My co-wife'**
  String get relationCoWife;

  /// No description provided for @relationSearchIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Kinship search did not complete'**
  String get relationSearchIncomplete;

  /// No description provided for @relationUndetermined.
  ///
  /// In en, this message translates to:
  /// **'Kinship could not be determined from the available data'**
  String get relationUndetermined;

  /// No description provided for @relationSiblingPlainMale.
  ///
  /// In en, this message translates to:
  /// **'my brother'**
  String get relationSiblingPlainMale;

  /// No description provided for @relationSiblingPlainFemale.
  ///
  /// In en, this message translates to:
  /// **'my sister'**
  String get relationSiblingPlainFemale;

  /// No description provided for @relationSiblingPlainUnspecified.
  ///
  /// In en, this message translates to:
  /// **'my brother or sister'**
  String get relationSiblingPlainUnspecified;

  /// No description provided for @relationMoreRelations.
  ///
  /// In en, this message translates to:
  /// **'Other relations'**
  String get relationMoreRelations;

  /// No description provided for @relationDeclaredOnlyNotice.
  ///
  /// In en, this message translates to:
  /// **'User-declared relation with no confirmed path'**
  String get relationDeclaredOnlyNotice;

  /// No description provided for @pathFatherOf.
  ///
  /// In en, this message translates to:
  /// **'father of {of}'**
  String pathFatherOf(String of);

  /// No description provided for @pathFatherGenitiveOf.
  ///
  /// In en, this message translates to:
  /// **'father of {of}'**
  String pathFatherGenitiveOf(String of);

  /// No description provided for @pathMotherOf.
  ///
  /// In en, this message translates to:
  /// **'mother of {of}'**
  String pathMotherOf(String of);

  /// No description provided for @pathParentOfUnspecified.
  ///
  /// In en, this message translates to:
  /// **'parent of {of}'**
  String pathParentOfUnspecified(String of);

  /// No description provided for @pathSonOf.
  ///
  /// In en, this message translates to:
  /// **'son of {of}'**
  String pathSonOf(String of);

  /// No description provided for @pathDaughterOf.
  ///
  /// In en, this message translates to:
  /// **'daughter of {of}'**
  String pathDaughterOf(String of);

  /// No description provided for @pathChildOfUnspecified.
  ///
  /// In en, this message translates to:
  /// **'son or daughter of {of}'**
  String pathChildOfUnspecified(String of);

  /// No description provided for @pathBrotherOf.
  ///
  /// In en, this message translates to:
  /// **'brother of {of}'**
  String pathBrotherOf(String of);

  /// No description provided for @pathBrotherGenitiveOf.
  ///
  /// In en, this message translates to:
  /// **'brother of {of}'**
  String pathBrotherGenitiveOf(String of);

  /// No description provided for @pathSisterOf.
  ///
  /// In en, this message translates to:
  /// **'sister of {of}'**
  String pathSisterOf(String of);

  /// No description provided for @pathSiblingOfUnspecified.
  ///
  /// In en, this message translates to:
  /// **'brother or sister of {of}'**
  String pathSiblingOfUnspecified(String of);

  /// No description provided for @pathHusbandOf.
  ///
  /// In en, this message translates to:
  /// **'husband of {of}'**
  String pathHusbandOf(String of);

  /// No description provided for @pathWifeOf.
  ///
  /// In en, this message translates to:
  /// **'wife of {of}'**
  String pathWifeOf(String of);

  /// No description provided for @pathSpouseOfUnspecified.
  ///
  /// In en, this message translates to:
  /// **'husband or wife of {of}'**
  String pathSpouseOfUnspecified(String of);

  /// No description provided for @pathPaternalUncleOf.
  ///
  /// In en, this message translates to:
  /// **'paternal uncle of {of}'**
  String pathPaternalUncleOf(String of);

  /// No description provided for @pathPaternalAuntOf.
  ///
  /// In en, this message translates to:
  /// **'paternal aunt of {of}'**
  String pathPaternalAuntOf(String of);

  /// No description provided for @pathPaternalSiblingOfUnspecified.
  ///
  /// In en, this message translates to:
  /// **'paternal uncle or aunt of {of}'**
  String pathPaternalSiblingOfUnspecified(String of);

  /// No description provided for @pathMaternalUncleOf.
  ///
  /// In en, this message translates to:
  /// **'maternal uncle of {of}'**
  String pathMaternalUncleOf(String of);

  /// No description provided for @pathMaternalAuntOf.
  ///
  /// In en, this message translates to:
  /// **'maternal aunt of {of}'**
  String pathMaternalAuntOf(String of);

  /// No description provided for @pathMaternalSiblingOfUnspecified.
  ///
  /// In en, this message translates to:
  /// **'maternal uncle or aunt of {of}'**
  String pathMaternalSiblingOfUnspecified(String of);

  /// No description provided for @dictionaryGroupFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get dictionaryGroupFamily;

  /// No description provided for @dictionaryGroupAncestors.
  ///
  /// In en, this message translates to:
  /// **'Ancestors'**
  String get dictionaryGroupAncestors;

  /// No description provided for @dictionaryGroupBranches.
  ///
  /// In en, this message translates to:
  /// **'Branches'**
  String get dictionaryGroupBranches;

  /// No description provided for @dictionaryGroupSiblings.
  ///
  /// In en, this message translates to:
  /// **'Siblings'**
  String get dictionaryGroupSiblings;

  /// No description provided for @dictionaryGroupBothSides.
  ///
  /// In en, this message translates to:
  /// **'Both sides'**
  String get dictionaryGroupBothSides;

  /// No description provided for @dictionaryGroupDistantGenerations.
  ///
  /// In en, this message translates to:
  /// **'Distant generations'**
  String get dictionaryGroupDistantGenerations;

  /// No description provided for @dictionaryGroupAffinity.
  ///
  /// In en, this message translates to:
  /// **'Affinity'**
  String get dictionaryGroupAffinity;

  /// No description provided for @dictionaryGroupInLaws.
  ///
  /// In en, this message translates to:
  /// **'In-laws'**
  String get dictionaryGroupInLaws;

  /// No description provided for @dictionaryGroupOtherRelations.
  ///
  /// In en, this message translates to:
  /// **'Other relations'**
  String get dictionaryGroupOtherRelations;

  /// No description provided for @dictionaryGroupExtendedFamily.
  ///
  /// In en, this message translates to:
  /// **'Extended family'**
  String get dictionaryGroupExtendedFamily;

  /// No description provided for @calendarGregorianEra.
  ///
  /// In en, this message translates to:
  /// **'CE'**
  String get calendarGregorianEra;

  /// No description provided for @calendarHijriEra.
  ///
  /// In en, this message translates to:
  /// **'AH'**
  String get calendarHijriEra;

  /// No description provided for @dateDayMonthYear.
  ///
  /// In en, this message translates to:
  /// **'{day} {month} {year} {era}'**
  String dateDayMonthYear(String day, String month, String year, String era);

  /// No description provided for @dateMonthYear.
  ///
  /// In en, this message translates to:
  /// **'{month} {year} {era}'**
  String dateMonthYear(String month, String year, String era);

  /// No description provided for @dateYear.
  ///
  /// In en, this message translates to:
  /// **'{year} {era}'**
  String dateYear(String year, String era);

  /// No description provided for @monthGregorian1.
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get monthGregorian1;

  /// No description provided for @monthGregorian2.
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get monthGregorian2;

  /// No description provided for @monthGregorian3.
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get monthGregorian3;

  /// No description provided for @monthGregorian4.
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get monthGregorian4;

  /// No description provided for @monthGregorian5.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get monthGregorian5;

  /// No description provided for @monthGregorian6.
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get monthGregorian6;

  /// No description provided for @monthGregorian7.
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get monthGregorian7;

  /// No description provided for @monthGregorian8.
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get monthGregorian8;

  /// No description provided for @monthGregorian9.
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get monthGregorian9;

  /// No description provided for @monthGregorian10.
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get monthGregorian10;

  /// No description provided for @monthGregorian11.
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get monthGregorian11;

  /// No description provided for @monthGregorian12.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get monthGregorian12;

  /// No description provided for @monthHijri1.
  ///
  /// In en, this message translates to:
  /// **'Muharram'**
  String get monthHijri1;

  /// No description provided for @monthHijri2.
  ///
  /// In en, this message translates to:
  /// **'Safar'**
  String get monthHijri2;

  /// No description provided for @monthHijri3.
  ///
  /// In en, this message translates to:
  /// **'Rabi al-Awwal'**
  String get monthHijri3;

  /// No description provided for @monthHijri4.
  ///
  /// In en, this message translates to:
  /// **'Rabi al-Thani'**
  String get monthHijri4;

  /// No description provided for @monthHijri5.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Ula'**
  String get monthHijri5;

  /// No description provided for @monthHijri6.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Akhirah'**
  String get monthHijri6;

  /// No description provided for @monthHijri7.
  ///
  /// In en, this message translates to:
  /// **'Rajab'**
  String get monthHijri7;

  /// No description provided for @monthHijri8.
  ///
  /// In en, this message translates to:
  /// **'Shaban'**
  String get monthHijri8;

  /// No description provided for @monthHijri9.
  ///
  /// In en, this message translates to:
  /// **'Ramadan'**
  String get monthHijri9;

  /// No description provided for @monthHijri10.
  ///
  /// In en, this message translates to:
  /// **'Shawwal'**
  String get monthHijri10;

  /// No description provided for @monthHijri11.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Qadah'**
  String get monthHijri11;

  /// No description provided for @monthHijri12.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Hijjah'**
  String get monthHijri12;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Nasab'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Your family across generations'**
  String get appTagline;

  /// No description provided for @navTree.
  ///
  /// In en, this message translates to:
  /// **'Tree'**
  String get navTree;

  /// No description provided for @navPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get navPeople;

  /// No description provided for @navTrees.
  ///
  /// In en, this message translates to:
  /// **'My trees'**
  String get navTrees;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @treeShellTitle.
  ///
  /// In en, this message translates to:
  /// **'Family tree'**
  String get treeShellTitle;

  /// No description provided for @treeShellBody.
  ///
  /// In en, this message translates to:
  /// **'Your family tree will appear here after you create the first tree.'**
  String get treeShellBody;

  /// No description provided for @peopleShellTitle.
  ///
  /// In en, this message translates to:
  /// **'Family members'**
  String get peopleShellTitle;

  /// No description provided for @peopleShellBody.
  ///
  /// In en, this message translates to:
  /// **'The list of family members and search will appear here.'**
  String get peopleShellBody;

  /// No description provided for @treesShellTitle.
  ///
  /// In en, this message translates to:
  /// **'Family trees'**
  String get treesShellTitle;

  /// No description provided for @treesShellBody.
  ///
  /// In en, this message translates to:
  /// **'You will create and switch between family trees here.'**
  String get treesShellBody;

  /// No description provided for @settingsAppearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearanceSection;

  /// No description provided for @settingsLanguageSection.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageSection;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get settingsLanguageArabic;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsAppearanceNote.
  ///
  /// In en, this message translates to:
  /// **'Changes apply immediately.'**
  String get settingsAppearanceNote;

  /// No description provided for @treeDemoNotice.
  ///
  /// In en, this message translates to:
  /// **'Demo view with synthetic data'**
  String get treeDemoNotice;

  /// No description provided for @treeSamePersonBadge.
  ///
  /// In en, this message translates to:
  /// **'Same person'**
  String get treeSamePersonBadge;

  /// No description provided for @treePerspectiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Kinship from {name}\'s perspective'**
  String treePerspectiveTitle(String name);

  /// No description provided for @treeCenterBadge.
  ///
  /// In en, this message translates to:
  /// **'Current center'**
  String get treeCenterBadge;

  /// No description provided for @treePerspectivePending.
  ///
  /// In en, this message translates to:
  /// **'Updating labels…'**
  String get treePerspectivePending;

  /// No description provided for @treeBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get treeBack;

  /// No description provided for @treeReturnToMe.
  ///
  /// In en, this message translates to:
  /// **'Return to me'**
  String get treeReturnToMe;

  /// No description provided for @treeSetMyCard.
  ///
  /// In en, this message translates to:
  /// **'Set my card'**
  String get treeSetMyCard;

  /// No description provided for @treeZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get treeZoomIn;

  /// No description provided for @treeZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get treeZoomOut;

  /// No description provided for @treeZoomLevel.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String treeZoomLevel(String percent);

  /// No description provided for @treeCollapseBranch.
  ///
  /// In en, this message translates to:
  /// **'Collapse branch'**
  String get treeCollapseBranch;

  /// No description provided for @treeExpandBranch.
  ///
  /// In en, this message translates to:
  /// **'Expand branch'**
  String get treeExpandBranch;

  /// No description provided for @treeCollapsedBranch.
  ///
  /// In en, this message translates to:
  /// **'Collapsed branch'**
  String get treeCollapsedBranch;

  /// No description provided for @relationExplanationButton.
  ///
  /// In en, this message translates to:
  /// **'How are we related?'**
  String get relationExplanationButton;

  /// No description provided for @relationExplanationTitle.
  ///
  /// In en, this message translates to:
  /// **'How are we related?'**
  String get relationExplanationTitle;

  /// No description provided for @relationExplanationClose.
  ///
  /// In en, this message translates to:
  /// **'Close explanation'**
  String get relationExplanationClose;

  /// No description provided for @relationExplanationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{target} from {center}\'s perspective'**
  String relationExplanationSubtitle(String target, String center);

  /// No description provided for @relationExplanationSentence.
  ///
  /// In en, this message translates to:
  /// **'{steps}. So {name} is {relation}.'**
  String relationExplanationSentence(
    String steps,
    String name,
    String relation,
  );

  /// No description provided for @relationExplanationListSeparator.
  ///
  /// In en, this message translates to:
  /// **','**
  String get relationExplanationListSeparator;

  /// No description provided for @explainFatherHis.
  ///
  /// In en, this message translates to:
  /// **'his father'**
  String get explainFatherHis;

  /// No description provided for @explainFatherHer.
  ///
  /// In en, this message translates to:
  /// **'her father'**
  String get explainFatherHer;

  /// No description provided for @explainFatherOf.
  ///
  /// In en, this message translates to:
  /// **'father of {of}'**
  String explainFatherOf(String of);

  /// No description provided for @explainMotherHis.
  ///
  /// In en, this message translates to:
  /// **'his mother'**
  String get explainMotherHis;

  /// No description provided for @explainMotherHer.
  ///
  /// In en, this message translates to:
  /// **'her mother'**
  String get explainMotherHer;

  /// No description provided for @explainMotherOf.
  ///
  /// In en, this message translates to:
  /// **'mother of {of}'**
  String explainMotherOf(String of);

  /// No description provided for @explainSonHis.
  ///
  /// In en, this message translates to:
  /// **'his son'**
  String get explainSonHis;

  /// No description provided for @explainSonHer.
  ///
  /// In en, this message translates to:
  /// **'her son'**
  String get explainSonHer;

  /// No description provided for @explainSonOf.
  ///
  /// In en, this message translates to:
  /// **'son of {of}'**
  String explainSonOf(String of);

  /// No description provided for @explainDaughterHis.
  ///
  /// In en, this message translates to:
  /// **'his daughter'**
  String get explainDaughterHis;

  /// No description provided for @explainDaughterHer.
  ///
  /// In en, this message translates to:
  /// **'her daughter'**
  String get explainDaughterHer;

  /// No description provided for @explainDaughterOf.
  ///
  /// In en, this message translates to:
  /// **'daughter of {of}'**
  String explainDaughterOf(String of);

  /// No description provided for @explainChildHis.
  ///
  /// In en, this message translates to:
  /// **'his son or daughter'**
  String get explainChildHis;

  /// No description provided for @explainChildHer.
  ///
  /// In en, this message translates to:
  /// **'her son or daughter'**
  String get explainChildHer;

  /// No description provided for @explainChildOf.
  ///
  /// In en, this message translates to:
  /// **'son or daughter of {of}'**
  String explainChildOf(String of);

  /// No description provided for @explainBrotherHis.
  ///
  /// In en, this message translates to:
  /// **'his brother'**
  String get explainBrotherHis;

  /// No description provided for @explainBrotherHer.
  ///
  /// In en, this message translates to:
  /// **'her brother'**
  String get explainBrotherHer;

  /// No description provided for @explainBrotherOf.
  ///
  /// In en, this message translates to:
  /// **'brother of {of}'**
  String explainBrotherOf(String of);

  /// No description provided for @explainSisterHis.
  ///
  /// In en, this message translates to:
  /// **'his sister'**
  String get explainSisterHis;

  /// No description provided for @explainSisterHer.
  ///
  /// In en, this message translates to:
  /// **'her sister'**
  String get explainSisterHer;

  /// No description provided for @explainSisterOf.
  ///
  /// In en, this message translates to:
  /// **'sister of {of}'**
  String explainSisterOf(String of);

  /// No description provided for @explainSiblingHis.
  ///
  /// In en, this message translates to:
  /// **'his brother or sister'**
  String get explainSiblingHis;

  /// No description provided for @explainSiblingHer.
  ///
  /// In en, this message translates to:
  /// **'her brother or sister'**
  String get explainSiblingHer;

  /// No description provided for @explainSiblingOf.
  ///
  /// In en, this message translates to:
  /// **'brother or sister of {of}'**
  String explainSiblingOf(String of);

  /// No description provided for @explainHusbandHer.
  ///
  /// In en, this message translates to:
  /// **'her husband'**
  String get explainHusbandHer;

  /// No description provided for @explainHusbandOf.
  ///
  /// In en, this message translates to:
  /// **'husband of {of}'**
  String explainHusbandOf(String of);

  /// No description provided for @explainWifeHis.
  ///
  /// In en, this message translates to:
  /// **'his wife'**
  String get explainWifeHis;

  /// No description provided for @explainWifeOf.
  ///
  /// In en, this message translates to:
  /// **'wife of {of}'**
  String explainWifeOf(String of);

  /// No description provided for @explainSpouseHis.
  ///
  /// In en, this message translates to:
  /// **'his spouse'**
  String get explainSpouseHis;

  /// No description provided for @explainSpouseHer.
  ///
  /// In en, this message translates to:
  /// **'her spouse'**
  String get explainSpouseHer;

  /// No description provided for @explainSpouseOf.
  ///
  /// In en, this message translates to:
  /// **'spouse of {of}'**
  String explainSpouseOf(String of);

  /// No description provided for @startTitle.
  ///
  /// In en, this message translates to:
  /// **'Start your tree'**
  String get startTitle;

  /// No description provided for @startSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter just a tree name to begin.'**
  String get startSubtitle;

  /// No description provided for @startNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Tree name'**
  String get startNameLabel;

  /// No description provided for @startNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. The Ahmad family'**
  String get startNameHint;

  /// No description provided for @startNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a tree name'**
  String get startNameRequired;

  /// No description provided for @startCreate.
  ///
  /// In en, this message translates to:
  /// **'Create tree'**
  String get startCreate;

  /// No description provided for @startRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get startRestore;

  /// No description provided for @startRestoreNote.
  ///
  /// In en, this message translates to:
  /// **'Restore will be available with encrypted backup.'**
  String get startRestoreNote;

  /// No description provided for @treesCreateNew.
  ///
  /// In en, this message translates to:
  /// **'New tree'**
  String get treesCreateNew;

  /// No description provided for @treesNewDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'New tree'**
  String get treesNewDialogTitle;

  /// No description provided for @treesActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get treesActiveBadge;

  /// No description provided for @treesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No local trees yet.'**
  String get treesEmpty;

  /// No description provided for @treesPeopleCount.
  ///
  /// In en, this message translates to:
  /// **'People: {count}'**
  String treesPeopleCount(String count);

  /// No description provided for @treesDialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get treesDialogCancel;

  /// No description provided for @treesDialogCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get treesDialogCreate;

  /// No description provided for @peopleSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get peopleSearchLabel;

  /// No description provided for @peopleSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Type a name to search'**
  String get peopleSearchHint;

  /// No description provided for @peopleSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get peopleSearchClear;

  /// No description provided for @peopleTotalCount.
  ///
  /// In en, this message translates to:
  /// **'Total people: {count}'**
  String peopleTotalCount(String count);

  /// No description provided for @peopleResultCount.
  ///
  /// In en, this message translates to:
  /// **'Results: {count}'**
  String peopleResultCount(String count);

  /// No description provided for @peopleSeparatedCount.
  ///
  /// In en, this message translates to:
  /// **'Separated: {count}'**
  String peopleSeparatedCount(String count);

  /// No description provided for @peopleEmpty.
  ///
  /// In en, this message translates to:
  /// **'No people in this tree yet.'**
  String get peopleEmpty;

  /// No description provided for @peopleNoResults.
  ///
  /// In en, this message translates to:
  /// **'No people match the search.'**
  String get peopleNoResults;

  /// No description provided for @peopleIdLabel.
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String peopleIdLabel(String id);

  /// No description provided for @peopleFatherLabel.
  ///
  /// In en, this message translates to:
  /// **'Father: {name}'**
  String peopleFatherLabel(String name);

  /// No description provided for @peopleMotherLabel.
  ///
  /// In en, this message translates to:
  /// **'Mother: {name}'**
  String peopleMotherLabel(String name);

  /// No description provided for @peopleKinshipLabel.
  ///
  /// In en, this message translates to:
  /// **'Relation to center: {relation}'**
  String peopleKinshipLabel(String relation);

  /// No description provided for @peopleCenterBadge.
  ///
  /// In en, this message translates to:
  /// **'Current center'**
  String get peopleCenterBadge;

  /// No description provided for @peopleSeparatedBadge.
  ///
  /// In en, this message translates to:
  /// **'Separated'**
  String get peopleSeparatedBadge;

  /// No description provided for @peopleCollapsedBadge.
  ///
  /// In en, this message translates to:
  /// **'In collapsed branch'**
  String get peopleCollapsedBadge;

  /// No description provided for @peopleSimilarNameBadge.
  ///
  /// In en, this message translates to:
  /// **'Similar name'**
  String get peopleSimilarNameBadge;

  /// No description provided for @peopleDuplicateSuspicionBadge.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate'**
  String get peopleDuplicateSuspicionBadge;

  /// No description provided for @peopleDuplicateSuspicionNote.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicate of: {names}'**
  String peopleDuplicateSuspicionNote(String names);

  /// No description provided for @peopleListSeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get peopleListSeparator;

  /// No description provided for @peopleOpenInTree.
  ///
  /// In en, this message translates to:
  /// **'Open {name} in the tree'**
  String peopleOpenInTree(String name);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
