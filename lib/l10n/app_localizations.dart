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
  /// **'My paternal half-brother or half-sister'**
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
  /// **'My maternal half-brother or half-sister'**
  String get relationMaternalSiblingUnspecified;

  /// No description provided for @relationBrotherUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My brother'**
  String get relationBrotherUnspecified;

  /// No description provided for @relationSisterUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My sister'**
  String get relationSisterUnspecified;

  /// No description provided for @relationSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My brother or sister'**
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
  /// **'Son of the son of one of my father\'s siblings'**
  String get relationPaternalDistantCousinMale;

  /// No description provided for @relationPaternalDistantCousinFemale.
  ///
  /// In en, this message translates to:
  /// **'Daughter of the son of one of my father\'s siblings'**
  String get relationPaternalDistantCousinFemale;

  /// No description provided for @relationPaternalDistantCousinUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Son or daughter of the son of one of my father\'s siblings'**
  String get relationPaternalDistantCousinUnspecified;

  /// No description provided for @relationMaternalDistantCousinMale.
  ///
  /// In en, this message translates to:
  /// **'Son of the son of one of my mother\'s siblings'**
  String get relationMaternalDistantCousinMale;

  /// No description provided for @relationMaternalDistantCousinFemale.
  ///
  /// In en, this message translates to:
  /// **'Daughter of the son of one of my mother\'s siblings'**
  String get relationMaternalDistantCousinFemale;

  /// No description provided for @relationMaternalDistantCousinUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Son or daughter of the son of one of my mother\'s siblings'**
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

  /// No description provided for @relationWifesFather.
  ///
  /// In en, this message translates to:
  /// **'My wife\'s father'**
  String get relationWifesFather;

  /// No description provided for @relationWifesMother.
  ///
  /// In en, this message translates to:
  /// **'My wife\'s mother'**
  String get relationWifesMother;

  /// No description provided for @relationHusbandsFather.
  ///
  /// In en, this message translates to:
  /// **'My husband\'s father'**
  String get relationHusbandsFather;

  /// No description provided for @relationHusbandsMother.
  ///
  /// In en, this message translates to:
  /// **'My husband\'s mother'**
  String get relationHusbandsMother;

  /// No description provided for @relationWifesBrother.
  ///
  /// In en, this message translates to:
  /// **'My wife\'s brother'**
  String get relationWifesBrother;

  /// No description provided for @relationWifesSister.
  ///
  /// In en, this message translates to:
  /// **'My wife\'s sister'**
  String get relationWifesSister;

  /// No description provided for @relationHusbandsBrother.
  ///
  /// In en, this message translates to:
  /// **'My husband\'s brother'**
  String get relationHusbandsBrother;

  /// No description provided for @relationHusbandsSister.
  ///
  /// In en, this message translates to:
  /// **'My husband\'s sister'**
  String get relationHusbandsSister;

  /// No description provided for @relationFathersWife.
  ///
  /// In en, this message translates to:
  /// **'My father\'s wife'**
  String get relationFathersWife;

  /// No description provided for @relationMothersHusband.
  ///
  /// In en, this message translates to:
  /// **'My mother\'s husband'**
  String get relationMothersHusband;

  /// No description provided for @relationStepson.
  ///
  /// In en, this message translates to:
  /// **'My stepson'**
  String get relationStepson;

  /// No description provided for @relationStepdaughter.
  ///
  /// In en, this message translates to:
  /// **'My stepdaughter'**
  String get relationStepdaughter;

  /// No description provided for @relationPaternalUncleWife.
  ///
  /// In en, this message translates to:
  /// **'My paternal uncle\'s wife'**
  String get relationPaternalUncleWife;

  /// No description provided for @relationMaternalUncleWife.
  ///
  /// In en, this message translates to:
  /// **'My maternal uncle\'s wife'**
  String get relationMaternalUncleWife;

  /// No description provided for @relationPaternalAuntHusband.
  ///
  /// In en, this message translates to:
  /// **'My paternal aunt\'s husband'**
  String get relationPaternalAuntHusband;

  /// No description provided for @relationMaternalAuntHusband.
  ///
  /// In en, this message translates to:
  /// **'My maternal aunt\'s husband'**
  String get relationMaternalAuntHusband;

  /// No description provided for @relationHusbandsSistersHusband.
  ///
  /// In en, this message translates to:
  /// **'My husband\'s sister\'s husband'**
  String get relationHusbandsSistersHusband;

  /// No description provided for @relationWifesBrothersWife.
  ///
  /// In en, this message translates to:
  /// **'My wife\'s brother\'s wife'**
  String get relationWifesBrothersWife;

  /// No description provided for @relationGrandsonsWife.
  ///
  /// In en, this message translates to:
  /// **'My grandson\'s wife'**
  String get relationGrandsonsWife;

  /// No description provided for @relationMotherOfMyChildren.
  ///
  /// In en, this message translates to:
  /// **'Mother of my children'**
  String get relationMotherOfMyChildren;

  /// No description provided for @relationFatherOfMyChildren.
  ///
  /// In en, this message translates to:
  /// **'Father of my children'**
  String get relationFatherOfMyChildren;

  /// No description provided for @relationGranddaughtersHusband.
  ///
  /// In en, this message translates to:
  /// **'Husband of my granddaughter'**
  String get relationGranddaughtersHusband;

  /// No description provided for @relationHusbandsGrandfather.
  ///
  /// In en, this message translates to:
  /// **'My husband\'s grandfather'**
  String get relationHusbandsGrandfather;

  /// No description provided for @relationHusbandsGrandmother.
  ///
  /// In en, this message translates to:
  /// **'My husband\'s grandmother'**
  String get relationHusbandsGrandmother;

  /// No description provided for @relationWifesGrandfather.
  ///
  /// In en, this message translates to:
  /// **'My wife\'s grandfather'**
  String get relationWifesGrandfather;

  /// No description provided for @relationWifesGrandmother.
  ///
  /// In en, this message translates to:
  /// **'My wife\'s grandmother'**
  String get relationWifesGrandmother;

  /// No description provided for @relationFosterFather.
  ///
  /// In en, this message translates to:
  /// **'My foster father'**
  String get relationFosterFather;

  /// No description provided for @relationFosterMother.
  ///
  /// In en, this message translates to:
  /// **'My foster mother'**
  String get relationFosterMother;

  /// No description provided for @relationFosterChildMale.
  ///
  /// In en, this message translates to:
  /// **'My foster son'**
  String get relationFosterChildMale;

  /// No description provided for @relationFosterChildFemale.
  ///
  /// In en, this message translates to:
  /// **'My foster daughter'**
  String get relationFosterChildFemale;

  /// No description provided for @relationFosterChildUnspecified.
  ///
  /// In en, this message translates to:
  /// **'My foster son or daughter'**
  String get relationFosterChildUnspecified;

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

  /// No description provided for @kinshipAlternativesSeparator.
  ///
  /// In en, this message translates to:
  /// **' or '**
  String get kinshipAlternativesSeparator;

  /// No description provided for @siblingTypeUnspecifiedMissingMother.
  ///
  /// In en, this message translates to:
  /// **'Sibling type is unspecified: the mother of one or both sides is not recorded.'**
  String get siblingTypeUnspecifiedMissingMother;

  /// No description provided for @siblingTypeUnspecifiedMissingFather.
  ///
  /// In en, this message translates to:
  /// **'Sibling type is unspecified: the father of one or both sides is not recorded.'**
  String get siblingTypeUnspecifiedMissingFather;

  /// No description provided for @siblingTypeUnspecifiedGeneralClaim.
  ///
  /// In en, this message translates to:
  /// **'Sibling type is unspecified: the recorded declaration does not name it.'**
  String get siblingTypeUnspecifiedGeneralClaim;

  /// No description provided for @siblingTypeUnspecifiedInsufficientData.
  ///
  /// In en, this message translates to:
  /// **'Sibling type is unspecified: the confirmed data is not enough to determine it.'**
  String get siblingTypeUnspecifiedInsufficientData;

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

  /// No description provided for @relationComposedPath.
  ///
  /// In en, this message translates to:
  /// **'Composed relation'**
  String get relationComposedPath;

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

  /// No description provided for @composedFirstParentUnspecified.
  ///
  /// In en, this message translates to:
  /// **'my father or mother'**
  String get composedFirstParentUnspecified;

  /// No description provided for @composedFatherOf.
  ///
  /// In en, this message translates to:
  /// **'father of {of}'**
  String composedFatherOf(String of);

  /// No description provided for @composedMotherOf.
  ///
  /// In en, this message translates to:
  /// **'mother of {of}'**
  String composedMotherOf(String of);

  /// No description provided for @composedParentOfUnspecified.
  ///
  /// In en, this message translates to:
  /// **'father or mother of {of}'**
  String composedParentOfUnspecified(String of);

  /// No description provided for @composedSonOf.
  ///
  /// In en, this message translates to:
  /// **'son of {of}'**
  String composedSonOf(String of);

  /// No description provided for @composedDaughterOf.
  ///
  /// In en, this message translates to:
  /// **'daughter of {of}'**
  String composedDaughterOf(String of);

  /// No description provided for @composedChildOfUnspecified.
  ///
  /// In en, this message translates to:
  /// **'son or daughter of {of}'**
  String composedChildOfUnspecified(String of);

  /// No description provided for @composedBrotherOf.
  ///
  /// In en, this message translates to:
  /// **'brother of {of}'**
  String composedBrotherOf(String of);

  /// No description provided for @composedBrotherGenitiveOf.
  ///
  /// In en, this message translates to:
  /// **'brother of {of}'**
  String composedBrotherGenitiveOf(String of);

  /// No description provided for @composedSisterOf.
  ///
  /// In en, this message translates to:
  /// **'sister of {of}'**
  String composedSisterOf(String of);

  /// No description provided for @composedSiblingOfUnspecified.
  ///
  /// In en, this message translates to:
  /// **'brother or sister of {of}'**
  String composedSiblingOfUnspecified(String of);

  /// No description provided for @composedHusbandOf.
  ///
  /// In en, this message translates to:
  /// **'husband of {of}'**
  String composedHusbandOf(String of);

  /// No description provided for @composedWifeOf.
  ///
  /// In en, this message translates to:
  /// **'wife of {of}'**
  String composedWifeOf(String of);

  /// No description provided for @composedSpouseOfUnspecified.
  ///
  /// In en, this message translates to:
  /// **'husband or wife of {of}'**
  String composedSpouseOfUnspecified(String of);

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

  /// No description provided for @treeAccessibleListView.
  ///
  /// In en, this message translates to:
  /// **'Accessible list view'**
  String get treeAccessibleListView;

  /// No description provided for @treeCanvasView.
  ///
  /// In en, this message translates to:
  /// **'Tree canvas view'**
  String get treeCanvasView;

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

  /// No description provided for @treeCollapseBranchFor.
  ///
  /// In en, this message translates to:
  /// **'Collapse {name}\'s branch'**
  String treeCollapseBranchFor(String name);

  /// No description provided for @treeExpandBranchFor.
  ///
  /// In en, this message translates to:
  /// **'Expand {name}\'s branch'**
  String treeExpandBranchFor(String name);

  /// No description provided for @treeCollapsedBranch.
  ///
  /// In en, this message translates to:
  /// **'Collapsed branch'**
  String get treeCollapsedBranch;

  /// No description provided for @treeFitAll.
  ///
  /// In en, this message translates to:
  /// **'Fit all'**
  String get treeFitAll;

  /// No description provided for @treeFitCore.
  ///
  /// In en, this message translates to:
  /// **'Fit center and two generations'**
  String get treeFitCore;

  /// No description provided for @treeZoomOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get treeZoomOverview;

  /// No description provided for @treeZoomStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard view'**
  String get treeZoomStandard;

  /// No description provided for @treeZoomDetail.
  ///
  /// In en, this message translates to:
  /// **'Detail view'**
  String get treeZoomDetail;

  /// No description provided for @treeSearchOpen.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get treeSearchOpen;

  /// No description provided for @treeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get treeSearchHint;

  /// No description provided for @treeSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get treeSearchClear;

  /// No description provided for @treeSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get treeSearchEmpty;

  /// No description provided for @treeSearchMovedTo.
  ///
  /// In en, this message translates to:
  /// **'Moved view to {name}'**
  String treeSearchMovedTo(String name);

  /// No description provided for @treeRepeatBadgeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Appears in {count} other places'**
  String treeRepeatBadgeSemantics(String count);

  /// No description provided for @treeCollapsedBranchWithCount.
  ///
  /// In en, this message translates to:
  /// **'Collapsed branch — {count}'**
  String treeCollapsedBranchWithCount(String count);

  /// Title of the picker for choosing a non-center person whose relation to the center will be explained.
  ///
  /// In en, this message translates to:
  /// **'Choose a person to explain'**
  String get treeExplainTargetsTitle;

  /// No description provided for @treeOptionsMenu.
  ///
  /// In en, this message translates to:
  /// **'Tree options'**
  String get treeOptionsMenu;

  /// No description provided for @treeMenuBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get treeMenuBackup;

  /// No description provided for @treeMenuRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get treeMenuRestore;

  /// No description provided for @treeMenuExport.
  ///
  /// In en, this message translates to:
  /// **'Export tree image'**
  String get treeMenuExport;

  /// No description provided for @treeMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete tree'**
  String get treeMenuDelete;

  /// No description provided for @treeOptionBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get treeOptionBackup;

  /// No description provided for @treeOptionRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get treeOptionRestore;

  /// No description provided for @treeOptionExport.
  ///
  /// In en, this message translates to:
  /// **'Export tree image'**
  String get treeOptionExport;

  /// No description provided for @treeOptionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete tree'**
  String get treeOptionDelete;

  /// No description provided for @treeBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get treeBackup;

  /// No description provided for @treeRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get treeRestore;

  /// No description provided for @treeExport.
  ///
  /// In en, this message translates to:
  /// **'Export tree image'**
  String get treeExport;

  /// No description provided for @treeDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete tree'**
  String get treeDelete;

  /// No description provided for @treeDeleteConfirmPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type the tree name “{name}” to confirm.'**
  String treeDeleteConfirmPrompt(String name);

  /// No description provided for @treeDeleteNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Tree name'**
  String get treeDeleteNameLabel;

  /// No description provided for @treeDeleteError.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the tree.'**
  String get treeDeleteError;

  /// No description provided for @treeDeleteSuccess.
  ///
  /// In en, this message translates to:
  /// **'Tree deleted.'**
  String get treeDeleteSuccess;

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @relationExplanationButton.
  ///
  /// In en, this message translates to:
  /// **'How are we related?'**
  String get relationExplanationButton;

  /// No description provided for @relationExplanationButtonFor.
  ///
  /// In en, this message translates to:
  /// **'How are we related to {name}?'**
  String relationExplanationButtonFor(String name);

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

  /// No description provided for @siblingKindFullMale.
  ///
  /// In en, this message translates to:
  /// **'full'**
  String get siblingKindFullMale;

  /// No description provided for @siblingKindFullFemale.
  ///
  /// In en, this message translates to:
  /// **'full'**
  String get siblingKindFullFemale;

  /// No description provided for @siblingKindFullUnspecified.
  ///
  /// In en, this message translates to:
  /// **'full'**
  String get siblingKindFullUnspecified;

  /// No description provided for @siblingKindPaternal.
  ///
  /// In en, this message translates to:
  /// **'paternal'**
  String get siblingKindPaternal;

  /// No description provided for @siblingKindMaternal.
  ///
  /// In en, this message translates to:
  /// **'maternal'**
  String get siblingKindMaternal;

  /// No description provided for @relativeSiblingKindSuffix.
  ///
  /// In en, this message translates to:
  /// **' ({kind})'**
  String relativeSiblingKindSuffix(String kind);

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

  /// No description provided for @peopleClaimConflictBadge.
  ///
  /// In en, this message translates to:
  /// **'Claim conflict'**
  String get peopleClaimConflictBadge;

  /// No description provided for @peopleClaimConflictNote.
  ///
  /// In en, this message translates to:
  /// **'Claim conflict with: {names}'**
  String peopleClaimConflictNote(String names);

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

  /// No description provided for @addRelativeButton.
  ///
  /// In en, this message translates to:
  /// **'Add relative'**
  String get addRelativeButton;

  /// No description provided for @addFirstPersonButton.
  ///
  /// In en, this message translates to:
  /// **'Add first person'**
  String get addFirstPersonButton;

  /// No description provided for @addRelativeFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'Add first person'**
  String get addRelativeFirstTitle;

  /// No description provided for @addRelativeTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a relative of {name}'**
  String addRelativeTitle(String name);

  /// No description provided for @addRelativeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the relationship, then a new or existing person, and review the summary before saving.'**
  String get addRelativeSubtitle;

  /// No description provided for @addRelativeClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get addRelativeClose;

  /// No description provided for @addRelativeSubjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Relation owner'**
  String get addRelativeSubjectLabel;

  /// No description provided for @addRelativeSimilarSubject.
  ///
  /// In en, this message translates to:
  /// **'Similar name exists: {names}'**
  String addRelativeSimilarSubject(String names);

  /// No description provided for @addRelativeNoParentCue.
  ///
  /// In en, this message translates to:
  /// **'No confirmed parents'**
  String get addRelativeNoParentCue;

  /// No description provided for @addRelativeKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get addRelativeKindLabel;

  /// No description provided for @addKindFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get addKindFather;

  /// No description provided for @addKindMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get addKindMother;

  /// No description provided for @addKindSon.
  ///
  /// In en, this message translates to:
  /// **'Son'**
  String get addKindSon;

  /// No description provided for @addKindDaughter.
  ///
  /// In en, this message translates to:
  /// **'Daughter'**
  String get addKindDaughter;

  /// No description provided for @addKindHusband.
  ///
  /// In en, this message translates to:
  /// **'Husband'**
  String get addKindHusband;

  /// No description provided for @addKindWife.
  ///
  /// In en, this message translates to:
  /// **'Wife'**
  String get addKindWife;

  /// No description provided for @addKindFullBrother.
  ///
  /// In en, this message translates to:
  /// **'Full brother'**
  String get addKindFullBrother;

  /// No description provided for @addKindPaternalBrother.
  ///
  /// In en, this message translates to:
  /// **'Paternal half-brother'**
  String get addKindPaternalBrother;

  /// No description provided for @addKindMaternalBrother.
  ///
  /// In en, this message translates to:
  /// **'Maternal half-brother'**
  String get addKindMaternalBrother;

  /// No description provided for @addKindBrotherUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Brother (kind unspecified)'**
  String get addKindBrotherUnspecified;

  /// No description provided for @addKindFullSister.
  ///
  /// In en, this message translates to:
  /// **'Full sister'**
  String get addKindFullSister;

  /// No description provided for @addKindPaternalSister.
  ///
  /// In en, this message translates to:
  /// **'Paternal half-sister'**
  String get addKindPaternalSister;

  /// No description provided for @addKindMaternalSister.
  ///
  /// In en, this message translates to:
  /// **'Maternal half-sister'**
  String get addKindMaternalSister;

  /// No description provided for @addKindSisterUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Sister (kind unspecified)'**
  String get addKindSisterUnspecified;

  /// No description provided for @addKindSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Sibling (unspecified)'**
  String get addKindSiblingUnspecified;

  /// No description provided for @addKindPaternalUncle.
  ///
  /// In en, this message translates to:
  /// **'Paternal uncle'**
  String get addKindPaternalUncle;

  /// No description provided for @addKindPaternalAunt.
  ///
  /// In en, this message translates to:
  /// **'Paternal aunt'**
  String get addKindPaternalAunt;

  /// No description provided for @addKindMaternalUncle.
  ///
  /// In en, this message translates to:
  /// **'Maternal uncle'**
  String get addKindMaternalUncle;

  /// No description provided for @addKindMaternalAunt.
  ///
  /// In en, this message translates to:
  /// **'Maternal aunt'**
  String get addKindMaternalAunt;

  /// No description provided for @addKindFatherSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Father\'s sibling (unspecified)'**
  String get addKindFatherSiblingUnspecified;

  /// No description provided for @addKindMotherSiblingUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Mother\'s sibling (unspecified)'**
  String get addKindMotherSiblingUnspecified;

  /// No description provided for @addTargetNew.
  ///
  /// In en, this message translates to:
  /// **'New person'**
  String get addTargetNew;

  /// No description provided for @addTargetExisting.
  ///
  /// In en, this message translates to:
  /// **'Existing person'**
  String get addTargetExisting;

  /// No description provided for @addRelativeNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Person name'**
  String get addRelativeNameLabel;

  /// No description provided for @addRelativeNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the name as you want it shown'**
  String get addRelativeNameHint;

  /// No description provided for @addRelativeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get addRelativeNameRequired;

  /// No description provided for @addExistingSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search existing people'**
  String get addExistingSearchLabel;

  /// No description provided for @addExistingEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching people.'**
  String get addExistingEmpty;

  /// No description provided for @addSimilarTitle.
  ///
  /// In en, this message translates to:
  /// **'Similar name exists'**
  String get addSimilarTitle;

  /// No description provided for @addSimilarUse.
  ///
  /// In en, this message translates to:
  /// **'Link existing {id}'**
  String addSimilarUse(String id);

  /// No description provided for @addOtherParentLabel.
  ///
  /// In en, this message translates to:
  /// **'Other parent'**
  String get addOtherParentLabel;

  /// No description provided for @addOtherParentUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get addOtherParentUnknown;

  /// No description provided for @addOtherParentHint.
  ///
  /// In en, this message translates to:
  /// **'A child is never attached automatically to the parent\'s spouse.'**
  String get addOtherParentHint;

  /// No description provided for @addSubjectRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Your role for the child'**
  String get addSubjectRoleLabel;

  /// No description provided for @addRoleFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get addRoleFather;

  /// No description provided for @addRoleMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get addRoleMother;

  /// No description provided for @addOtherParentRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Other parent\'s role'**
  String get addOtherParentRoleLabel;

  /// No description provided for @addSummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Save summary'**
  String get addSummaryLabel;

  /// No description provided for @addSummaryNew.
  ///
  /// In en, this message translates to:
  /// **'{name} will be saved as {relation} of {subject}.'**
  String addSummaryNew(String name, String relation, String subject);

  /// No description provided for @addSummaryExisting.
  ///
  /// In en, this message translates to:
  /// **'{name} (ID: {id}) will be linked as {relation} of {subject}.'**
  String addSummaryExisting(
    String name,
    String id,
    String relation,
    String subject,
  );

  /// No description provided for @addSummaryChildOtherParent.
  ///
  /// In en, this message translates to:
  /// **'Other parent: {name}.'**
  String addSummaryChildOtherParent(String name);

  /// No description provided for @addSummaryChildOtherUnknown.
  ///
  /// In en, this message translates to:
  /// **'Other parent: unknown.'**
  String get addSummaryChildOtherUnknown;

  /// No description provided for @addSummaryFirst.
  ///
  /// In en, this message translates to:
  /// **'{name} will be added to the tree.'**
  String addSummaryFirst(String name);

  /// No description provided for @addSiblingSuggestionTitle.
  ///
  /// In en, this message translates to:
  /// **'Is {parent} a sibling of {relative}?'**
  String addSiblingSuggestionTitle(String parent, String relative);

  /// No description provided for @addSiblingSuggestionBody.
  ///
  /// In en, this message translates to:
  /// **'Confirming siblinghood records a sibling declaration between them without creating placeholder parents or a duplicate uncle relation.'**
  String get addSiblingSuggestionBody;

  /// No description provided for @addSiblingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm siblinghood'**
  String get addSiblingConfirm;

  /// No description provided for @addSiblingConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Siblinghood confirmation recorded.'**
  String get addSiblingConfirmed;

  /// No description provided for @addSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get addSave;

  /// No description provided for @addSavedBanner.
  ///
  /// In en, this message translates to:
  /// **'Saved. Add another relative or close.'**
  String get addSavedBanner;

  /// No description provided for @addProblemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Cannot save'**
  String get addProblemsTitle;

  /// No description provided for @addErrorSubjectMissing.
  ///
  /// In en, this message translates to:
  /// **'The relation owner is no longer in the tree; the edit stopped and was not redirected.'**
  String get addErrorSubjectMissing;

  /// No description provided for @addErrorTreeMismatch.
  ///
  /// In en, this message translates to:
  /// **'The tree identity changed; reopen add relative.'**
  String get addErrorTreeMismatch;

  /// No description provided for @addErrorTargetMissing.
  ///
  /// In en, this message translates to:
  /// **'The selected existing person is no longer in the tree.'**
  String get addErrorTargetMissing;

  /// No description provided for @addErrorTargetSame.
  ///
  /// In en, this message translates to:
  /// **'A person cannot be linked to themselves.'**
  String get addErrorTargetSame;

  /// No description provided for @addErrorTargetSex.
  ///
  /// In en, this message translates to:
  /// **'The existing person\'s recorded sex contradicts the chosen relationship.'**
  String get addErrorTargetSex;

  /// No description provided for @addErrorSubjectRole.
  ///
  /// In en, this message translates to:
  /// **'Choose whether you are the father or mother of this child.'**
  String get addErrorSubjectRole;

  /// No description provided for @addErrorOtherParentRole.
  ///
  /// In en, this message translates to:
  /// **'Choose the other parent\'s role.'**
  String get addErrorOtherParentRole;

  /// No description provided for @addErrorOtherParentSame.
  ///
  /// In en, this message translates to:
  /// **'The other parent cannot be the same person.'**
  String get addErrorOtherParentSame;

  /// No description provided for @addErrorParentRoleConflict.
  ///
  /// In en, this message translates to:
  /// **'The two parents cannot fill the same role.'**
  String get addErrorParentRoleConflict;

  /// No description provided for @addErrorDuplicateUnion.
  ///
  /// In en, this message translates to:
  /// **'A current marriage is already recorded between these two people.'**
  String get addErrorDuplicateUnion;

  /// No description provided for @addErrorParentConflict.
  ///
  /// In en, this message translates to:
  /// **'Another confirmed biological parent already fills the same role.'**
  String get addErrorParentConflict;

  /// No description provided for @addErrorDuplicateLink.
  ///
  /// In en, this message translates to:
  /// **'This link is already recorded.'**
  String get addErrorDuplicateLink;

  /// No description provided for @addErrorCycle.
  ///
  /// In en, this message translates to:
  /// **'This link would create a forbidden ancestry cycle.'**
  String get addErrorCycle;

  /// No description provided for @addErrorDuplicateClaim.
  ///
  /// In en, this message translates to:
  /// **'This relationship is already recorded.'**
  String get addErrorDuplicateClaim;

  /// No description provided for @addErrorRejected.
  ///
  /// In en, this message translates to:
  /// **'The edit could not be saved because of a data conflict.'**
  String get addErrorRejected;

  /// No description provided for @personProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s profile'**
  String personProfileTitle(String name);

  /// No description provided for @personProfileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Edit the person\'s details and partial dates. Optional fields stay empty when unknown.'**
  String get personProfileSubtitle;

  /// No description provided for @personProfileClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get personProfileClose;

  /// No description provided for @personProfileSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get personProfileSave;

  /// No description provided for @personProfileSavedBanner.
  ///
  /// In en, this message translates to:
  /// **'Person details saved.'**
  String get personProfileSavedBanner;

  /// No description provided for @personProfileProblemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Cannot save'**
  String get personProfileProblemsTitle;

  /// No description provided for @personProfileDetailsSection.
  ///
  /// In en, this message translates to:
  /// **'Basic details'**
  String get personProfileDetailsSection;

  /// No description provided for @personProfileDatesSection.
  ///
  /// In en, this message translates to:
  /// **'Dates and places'**
  String get personProfileDatesSection;

  /// No description provided for @personProfileOtherSection.
  ///
  /// In en, this message translates to:
  /// **'Additional details'**
  String get personProfileOtherSection;

  /// No description provided for @personProfileNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get personProfileNameLabel;

  /// No description provided for @personProfileNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the name as you want it shown'**
  String get personProfileNameHint;

  /// No description provided for @personProfileSexLabel.
  ///
  /// In en, this message translates to:
  /// **'Sex (optional)'**
  String get personProfileSexLabel;

  /// No description provided for @personProfileSexUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get personProfileSexUnknown;

  /// No description provided for @personProfileSexMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get personProfileSexMale;

  /// No description provided for @personProfileSexFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get personProfileSexFemale;

  /// No description provided for @personProfileSexNote.
  ///
  /// In en, this message translates to:
  /// **'Sex is never inferred from the name; it stays not specified until you choose it.'**
  String get personProfileSexNote;

  /// No description provided for @personProfileLifeStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Life status'**
  String get personProfileLifeStatusLabel;

  /// No description provided for @personProfileLifeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get personProfileLifeUnknown;

  /// No description provided for @personProfileLifeAlive.
  ///
  /// In en, this message translates to:
  /// **'Alive'**
  String get personProfileLifeAlive;

  /// No description provided for @personProfileLifeDeceased.
  ///
  /// In en, this message translates to:
  /// **'Deceased'**
  String get personProfileLifeDeceased;

  /// No description provided for @personProfileBirthSection.
  ///
  /// In en, this message translates to:
  /// **'Birth date (partial)'**
  String get personProfileBirthSection;

  /// No description provided for @personProfileDeathSection.
  ///
  /// In en, this message translates to:
  /// **'Death date (partial)'**
  String get personProfileDeathSection;

  /// No description provided for @personProfileDateNone.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get personProfileDateNone;

  /// No description provided for @personProfilePrecisionYear.
  ///
  /// In en, this message translates to:
  /// **'Year only'**
  String get personProfilePrecisionYear;

  /// No description provided for @personProfilePrecisionMonth.
  ///
  /// In en, this message translates to:
  /// **'Month and year'**
  String get personProfilePrecisionMonth;

  /// No description provided for @personProfilePrecisionDay.
  ///
  /// In en, this message translates to:
  /// **'Day, month and year'**
  String get personProfilePrecisionDay;

  /// No description provided for @personProfileCalendarLabel.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get personProfileCalendarLabel;

  /// No description provided for @personProfileCalendarGregorian.
  ///
  /// In en, this message translates to:
  /// **'Gregorian'**
  String get personProfileCalendarGregorian;

  /// No description provided for @personProfileCalendarHijri.
  ///
  /// In en, this message translates to:
  /// **'Hijri'**
  String get personProfileCalendarHijri;

  /// No description provided for @personProfileApproximate.
  ///
  /// In en, this message translates to:
  /// **'Approximate date'**
  String get personProfileApproximate;

  /// No description provided for @personProfileApproximateRawLabel.
  ///
  /// In en, this message translates to:
  /// **'Original value as entered'**
  String get personProfileApproximateRawLabel;

  /// No description provided for @personProfileApproximateRawHint.
  ///
  /// In en, this message translates to:
  /// **'For example: early 1950s'**
  String get personProfileApproximateRawHint;

  /// No description provided for @personProfileYearLabel.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get personProfileYearLabel;

  /// No description provided for @personProfileMonthLabel.
  ///
  /// In en, this message translates to:
  /// **'Month (1–12)'**
  String get personProfileMonthLabel;

  /// No description provided for @personProfileDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get personProfileDayLabel;

  /// No description provided for @personProfileBirthPlaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Birth place'**
  String get personProfileBirthPlaceLabel;

  /// No description provided for @personProfileDeathPlaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Death place'**
  String get personProfileDeathPlaceLabel;

  /// No description provided for @personProfileOccupationLabel.
  ///
  /// In en, this message translates to:
  /// **'Occupation'**
  String get personProfileOccupationLabel;

  /// No description provided for @personProfileEducationLabel.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get personProfileEducationLabel;

  /// No description provided for @personProfileResidenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Residence'**
  String get personProfileResidenceLabel;

  /// No description provided for @personProfileBioLabel.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get personProfileBioLabel;

  /// No description provided for @personProfileNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get personProfileNotesLabel;

  /// No description provided for @personProfilePhotoSection.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get personProfilePhotoSection;

  /// No description provided for @personProfilePhotoNone.
  ///
  /// In en, this message translates to:
  /// **'No photo'**
  String get personProfilePhotoNone;

  /// No description provided for @personProfilePhotoSynthetic.
  ///
  /// In en, this message translates to:
  /// **'Synthetic demo photo'**
  String get personProfilePhotoSynthetic;

  /// No description provided for @personProfilePhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get personProfilePhotoRemove;

  /// No description provided for @personProfilePhotoNote.
  ///
  /// In en, this message translates to:
  /// **'The demo photo is a synthetic placeholder only; no real family photos are stored.'**
  String get personProfilePhotoNote;

  /// No description provided for @personProfileSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved details'**
  String get personProfileSummaryTitle;

  /// No description provided for @personProfileSummaryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No profile details saved yet.'**
  String get personProfileSummaryEmpty;

  /// No description provided for @personProfileBirthValue.
  ///
  /// In en, this message translates to:
  /// **'Birth: {value}'**
  String personProfileBirthValue(String value);

  /// No description provided for @personProfileDeathValue.
  ///
  /// In en, this message translates to:
  /// **'Death: {value}'**
  String personProfileDeathValue(String value);

  /// No description provided for @personProfileBirthPlaceValue.
  ///
  /// In en, this message translates to:
  /// **'Birth place: {value}'**
  String personProfileBirthPlaceValue(String value);

  /// No description provided for @personProfileDeathPlaceValue.
  ///
  /// In en, this message translates to:
  /// **'Death place: {value}'**
  String personProfileDeathPlaceValue(String value);

  /// No description provided for @personProfileOccupationValue.
  ///
  /// In en, this message translates to:
  /// **'Occupation: {value}'**
  String personProfileOccupationValue(String value);

  /// No description provided for @personProfileEducationValue.
  ///
  /// In en, this message translates to:
  /// **'Education: {value}'**
  String personProfileEducationValue(String value);

  /// No description provided for @personProfileResidenceValue.
  ///
  /// In en, this message translates to:
  /// **'Residence: {value}'**
  String personProfileResidenceValue(String value);

  /// No description provided for @personProfileBioValue.
  ///
  /// In en, this message translates to:
  /// **'Bio: {value}'**
  String personProfileBioValue(String value);

  /// No description provided for @personProfileNotesValue.
  ///
  /// In en, this message translates to:
  /// **'Notes: {value}'**
  String personProfileNotesValue(String value);

  /// No description provided for @personProfileSexValue.
  ///
  /// In en, this message translates to:
  /// **'Sex: {value}'**
  String personProfileSexValue(String value);

  /// No description provided for @personProfileLifeStatusValue.
  ///
  /// In en, this message translates to:
  /// **'Life status: {value}'**
  String personProfileLifeStatusValue(String value);

  /// No description provided for @personProfilePhotoValue.
  ///
  /// In en, this message translates to:
  /// **'Photo: {value}'**
  String personProfilePhotoValue(String value);

  /// No description provided for @treePersonProfile.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s profile'**
  String treePersonProfile(String name);

  /// No description provided for @treePersonProfileButton.
  ///
  /// In en, this message translates to:
  /// **'Open {name}\'s profile'**
  String treePersonProfileButton(String name);

  /// No description provided for @personErrorTreeMismatch.
  ///
  /// In en, this message translates to:
  /// **'The tree identity changed; reopen the person profile.'**
  String get personErrorTreeMismatch;

  /// No description provided for @personErrorPersonMissing.
  ///
  /// In en, this message translates to:
  /// **'The person is no longer in the tree; the edit stopped and was not redirected.'**
  String get personErrorPersonMissing;

  /// No description provided for @personErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a display name.'**
  String get personErrorNameRequired;

  /// No description provided for @personErrorBirthRawRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the original value of the approximate birth date.'**
  String get personErrorBirthRawRequired;

  /// No description provided for @personErrorBirthYearRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the birth year.'**
  String get personErrorBirthYearRequired;

  /// No description provided for @personErrorBirthYearInvalid.
  ///
  /// In en, this message translates to:
  /// **'The birth year is invalid.'**
  String get personErrorBirthYearInvalid;

  /// No description provided for @personErrorBirthMonthRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the birth month.'**
  String get personErrorBirthMonthRequired;

  /// No description provided for @personErrorBirthMonthInvalid.
  ///
  /// In en, this message translates to:
  /// **'The birth month must be between 1 and 12.'**
  String get personErrorBirthMonthInvalid;

  /// No description provided for @personErrorBirthDayRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the birth day.'**
  String get personErrorBirthDayRequired;

  /// No description provided for @personErrorBirthDayInvalid.
  ///
  /// In en, this message translates to:
  /// **'The birth day is invalid for this month and calendar.'**
  String get personErrorBirthDayInvalid;

  /// No description provided for @personErrorDeathRawRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the original value of the approximate death date.'**
  String get personErrorDeathRawRequired;

  /// No description provided for @personErrorDeathYearRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the death year.'**
  String get personErrorDeathYearRequired;

  /// No description provided for @personErrorDeathYearInvalid.
  ///
  /// In en, this message translates to:
  /// **'The death year is invalid.'**
  String get personErrorDeathYearInvalid;

  /// No description provided for @personErrorDeathMonthRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the death month.'**
  String get personErrorDeathMonthRequired;

  /// No description provided for @personErrorDeathMonthInvalid.
  ///
  /// In en, this message translates to:
  /// **'The death month must be between 1 and 12.'**
  String get personErrorDeathMonthInvalid;

  /// No description provided for @personErrorDeathDayRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the death day.'**
  String get personErrorDeathDayRequired;

  /// No description provided for @personErrorDeathDayInvalid.
  ///
  /// In en, this message translates to:
  /// **'The death day is invalid for this month and calendar.'**
  String get personErrorDeathDayInvalid;

  /// No description provided for @personErrorDeathBeforeBirth.
  ///
  /// In en, this message translates to:
  /// **'The death date is definitely before the birth date; correct the dates.'**
  String get personErrorDeathBeforeBirth;

  /// No description provided for @personErrorRejected.
  ///
  /// In en, this message translates to:
  /// **'The edit could not be saved because of a data conflict.'**
  String get personErrorRejected;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupTitle;

  /// No description provided for @backupAllTrees.
  ///
  /// In en, this message translates to:
  /// **'All trees'**
  String get backupAllTrees;

  /// No description provided for @backupCreateButton.
  ///
  /// In en, this message translates to:
  /// **'Create backup'**
  String get backupCreateButton;

  /// No description provided for @backupCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating backup...'**
  String get backupCreating;

  /// No description provided for @backupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup created successfully'**
  String get backupSuccess;

  /// No description provided for @backupFileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get backupFileName;

  /// No description provided for @backupShareButton.
  ///
  /// In en, this message translates to:
  /// **'Share backup'**
  String get backupShareButton;

  /// No description provided for @backupSaveToFilesButton.
  ///
  /// In en, this message translates to:
  /// **'Save to files'**
  String get backupSaveToFilesButton;

  /// No description provided for @backupCancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get backupCancelButton;

  /// No description provided for @backupError.
  ///
  /// In en, this message translates to:
  /// **'Failed to create backup'**
  String get backupError;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get restoreTitle;

  /// No description provided for @restoreFileLabel.
  ///
  /// In en, this message translates to:
  /// **'Backup file'**
  String get restoreFileLabel;

  /// No description provided for @restorePickFileButton.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get restorePickFileButton;

  /// No description provided for @restoreFileRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup file'**
  String get restoreFileRequired;

  /// No description provided for @restorePreviewButton.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get restorePreviewButton;

  /// No description provided for @restorePasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get restorePasswordLabel;

  /// No description provided for @restorePasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the password'**
  String get restorePasswordRequired;

  /// No description provided for @restorePasswordLegacyHint.
  ///
  /// In en, this message translates to:
  /// **'This legacy backup is password-protected; enter its password to open it.'**
  String get restorePasswordLegacyHint;

  /// No description provided for @restoreButton.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreButton;

  /// No description provided for @restoreRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring...'**
  String get restoreRestoring;

  /// No description provided for @restoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Restored successfully'**
  String get restoreSuccess;

  /// No description provided for @restoreFileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get restoreFileName;

  /// No description provided for @restoreTreeCount.
  ///
  /// In en, this message translates to:
  /// **'Trees'**
  String get restoreTreeCount;

  /// No description provided for @restorePersonCount.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get restorePersonCount;

  /// No description provided for @restoreWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password'**
  String get restoreWrongPassword;

  /// No description provided for @restoreCorruptFile.
  ///
  /// In en, this message translates to:
  /// **'Backup file is corrupt or unsupported'**
  String get restoreCorruptFile;

  /// No description provided for @restoreFileNotFound.
  ///
  /// In en, this message translates to:
  /// **'Backup file not found'**
  String get restoreFileNotFound;

  /// No description provided for @restoreTreeExists.
  ///
  /// In en, this message translates to:
  /// **'Tree already exists'**
  String get restoreTreeExists;

  /// No description provided for @restoreError.
  ///
  /// In en, this message translates to:
  /// **'Restore failed'**
  String get restoreError;

  /// No description provided for @restorePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup preview'**
  String get restorePreviewTitle;

  /// No description provided for @restoreVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Format version'**
  String get restoreVersionLabel;

  /// No description provided for @restoreChecksumLabel.
  ///
  /// In en, this message translates to:
  /// **'Checksum'**
  String get restoreChecksumLabel;

  /// No description provided for @restoreMediaCount.
  ///
  /// In en, this message translates to:
  /// **'Media files'**
  String get restoreMediaCount;

  /// No description provided for @restoreSelectTrees.
  ///
  /// In en, this message translates to:
  /// **'Choose trees'**
  String get restoreSelectTrees;

  /// No description provided for @restoreAllTrees.
  ///
  /// In en, this message translates to:
  /// **'All trees'**
  String get restoreAllTrees;

  /// No description provided for @restoreTreeCollision.
  ///
  /// In en, this message translates to:
  /// **'A local tree with this ID already exists'**
  String get restoreTreeCollision;

  /// No description provided for @restoreConflictModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Conflict handling'**
  String get restoreConflictModeTitle;

  /// No description provided for @restoreModeNewId.
  ///
  /// In en, this message translates to:
  /// **'Restore as a new tree'**
  String get restoreModeNewId;

  /// No description provided for @restoreModeReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace the existing tree'**
  String get restoreModeReplace;

  /// No description provided for @restorePreCopyNotice.
  ///
  /// In en, this message translates to:
  /// **'A backup copy of the current tree is saved before replacing it.'**
  String get restorePreCopyNotice;

  /// No description provided for @restoreConfirmNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Type the tree name “{name}” to confirm'**
  String restoreConfirmNameLabel(String name);

  /// No description provided for @restoreUnsupportedVersion.
  ///
  /// In en, this message translates to:
  /// **'Backup format version is not supported'**
  String get restoreUnsupportedVersion;

  /// No description provided for @restoreChecksumMismatch.
  ///
  /// In en, this message translates to:
  /// **'Backup checksum mismatch; the file is altered or corrupt'**
  String get restoreChecksumMismatch;

  /// No description provided for @restoreLimitExceeded.
  ///
  /// In en, this message translates to:
  /// **'Backup exceeds the allowed size limits'**
  String get restoreLimitExceeded;

  /// No description provided for @restoreForbiddenUnion.
  ///
  /// In en, this message translates to:
  /// **'Backup contains a forbidden marriage union'**
  String get restoreForbiddenUnion;

  /// No description provided for @restoreInvalidStructure.
  ///
  /// In en, this message translates to:
  /// **'Backup structure is invalid'**
  String get restoreInvalidStructure;

  /// No description provided for @restoreSelectionRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one tree'**
  String get restoreSelectionRequired;

  /// No description provided for @restoreTreeMissing.
  ///
  /// In en, this message translates to:
  /// **'Selected tree is missing from the backup'**
  String get restoreTreeMissing;

  /// No description provided for @restoreNameConfirmationRequired.
  ///
  /// In en, this message translates to:
  /// **'Tree name confirmation does not match'**
  String get restoreNameConfirmationRequired;

  /// No description provided for @restorePreCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the pre-restore copy; operation cancelled'**
  String get restorePreCopyFailed;

  /// No description provided for @addPersonSexLabel.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get addPersonSexLabel;

  /// No description provided for @addPersonSexMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get addPersonSexMale;

  /// No description provided for @addPersonSexFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get addPersonSexFemale;

  /// No description provided for @addPersonSexUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get addPersonSexUnknown;

  /// No description provided for @addPersonSexLockedByRelation.
  ///
  /// In en, this message translates to:
  /// **'Set by relationship type'**
  String get addPersonSexLockedByRelation;

  /// No description provided for @addPersonSexRequiredHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a sex'**
  String get addPersonSexRequiredHint;

  /// No description provided for @addRelationOther.
  ///
  /// In en, this message translates to:
  /// **'Other relationship…'**
  String get addRelationOther;

  /// No description provided for @addRelationOtherTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose relationship'**
  String get addRelationOtherTitle;

  /// No description provided for @addDirectBrother.
  ///
  /// In en, this message translates to:
  /// **'Brother'**
  String get addDirectBrother;

  /// No description provided for @addDirectSister.
  ///
  /// In en, this message translates to:
  /// **'Sister'**
  String get addDirectSister;

  /// No description provided for @addPersonRelativesTitle.
  ///
  /// In en, this message translates to:
  /// **'Relatives of the new person'**
  String get addPersonRelativesTitle;

  /// No description provided for @addPersonRelativesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No relatives} =1{1 relative} other{{count} relatives}}'**
  String addPersonRelativesCount(int count);

  /// No description provided for @addPersonRelativesErrorBadge.
  ///
  /// In en, this message translates to:
  /// **'Relatives contain an error'**
  String get addPersonRelativesErrorBadge;

  /// No description provided for @addPersonAddRelative.
  ///
  /// In en, this message translates to:
  /// **'Add relative'**
  String get addPersonAddRelative;

  /// No description provided for @addPersonAddRelativeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose relative type'**
  String get addPersonAddRelativeTitle;

  /// No description provided for @addRowKindFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get addRowKindFather;

  /// No description provided for @addRowKindMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get addRowKindMother;

  /// No description provided for @addRowKindSon.
  ///
  /// In en, this message translates to:
  /// **'Son'**
  String get addRowKindSon;

  /// No description provided for @addRowKindDaughter.
  ///
  /// In en, this message translates to:
  /// **'Daughter'**
  String get addRowKindDaughter;

  /// No description provided for @addRowKindBrother.
  ///
  /// In en, this message translates to:
  /// **'Brother'**
  String get addRowKindBrother;

  /// No description provided for @addRowKindSister.
  ///
  /// In en, this message translates to:
  /// **'Sister'**
  String get addRowKindSister;

  /// No description provided for @addRowSiblingKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Sibling type'**
  String get addRowSiblingKindLabel;

  /// No description provided for @addSiblingKindFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get addSiblingKindFull;

  /// No description provided for @addSiblingKindPaternal.
  ///
  /// In en, this message translates to:
  /// **'Paternal'**
  String get addSiblingKindPaternal;

  /// No description provided for @addSiblingKindMaternal.
  ///
  /// In en, this message translates to:
  /// **'Maternal'**
  String get addSiblingKindMaternal;

  /// No description provided for @addSiblingKindUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get addSiblingKindUnspecified;

  /// No description provided for @addRowChooseExisting.
  ///
  /// In en, this message translates to:
  /// **'Choose existing person'**
  String get addRowChooseExisting;

  /// No description provided for @addRowChangePerson.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get addRowChangePerson;

  /// No description provided for @addRowRemoveKind.
  ///
  /// In en, this message translates to:
  /// **'Remove {kind}'**
  String addRowRemoveKind(String kind);

  /// No description provided for @addRowRemoveNamed.
  ///
  /// In en, this message translates to:
  /// **'Remove {kind}: {name}'**
  String addRowRemoveNamed(String kind, String name);

  /// No description provided for @addPersonExistingPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a person'**
  String get addPersonExistingPickerTitle;

  /// No description provided for @addPersonExistingPickerHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or ID'**
  String get addPersonExistingPickerHint;

  /// No description provided for @addPersonExistingEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching people.'**
  String get addPersonExistingEmpty;

  /// No description provided for @addPersonDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get addPersonDiscardTitle;

  /// No description provided for @addPersonKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get addPersonKeepEditing;

  /// No description provided for @addPersonDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get addPersonDiscard;

  /// No description provided for @addPersonSpouseLinkOption.
  ///
  /// In en, this message translates to:
  /// **'Link them as currently married'**
  String get addPersonSpouseLinkOption;

  /// No description provided for @addPersonSpouseLinkHint.
  ///
  /// In en, this message translates to:
  /// **'No union is created automatically; enable this option to record a current union between the parents.'**
  String get addPersonSpouseLinkHint;

  /// No description provided for @addPersonSummaryParentsUnion.
  ///
  /// In en, this message translates to:
  /// **'A current union will be recorded between the parents.'**
  String get addPersonSummaryParentsUnion;

  /// No description provided for @addPersonSummaryNoParentsUnion.
  ///
  /// In en, this message translates to:
  /// **'No union will be recorded between the parents.'**
  String get addPersonSummaryNoParentsUnion;

  /// No description provided for @addPersonMissingName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name'**
  String get addPersonMissingName;

  /// No description provided for @addPersonMissingSex.
  ///
  /// In en, this message translates to:
  /// **'Choose a sex'**
  String get addPersonMissingSex;

  /// No description provided for @addPersonMissingRelation.
  ///
  /// In en, this message translates to:
  /// **'Choose a relationship'**
  String get addPersonMissingRelation;

  /// No description provided for @addPersonMissingTarget.
  ///
  /// In en, this message translates to:
  /// **'Choose a person'**
  String get addPersonMissingTarget;

  /// No description provided for @addPersonMissingRows.
  ///
  /// In en, this message translates to:
  /// **'Complete the relative details'**
  String get addPersonMissingRows;

  /// No description provided for @addErrorSexRequired.
  ///
  /// In en, this message translates to:
  /// **'Sex is required.'**
  String get addErrorSexRequired;

  /// No description provided for @addErrorSexRoleConflict.
  ///
  /// In en, this message translates to:
  /// **'The selected sex does not match the relationship type.'**
  String get addErrorSexRoleConflict;

  /// No description provided for @addErrorUnknownParentSex.
  ///
  /// In en, this message translates to:
  /// **'A person of unspecified sex cannot be linked as a father or mother; set their sex first.'**
  String get addErrorUnknownParentSex;

  /// No description provided for @addErrorFirstPersonTreeNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'The first person can only be added to an empty tree.'**
  String get addErrorFirstPersonTreeNotEmpty;

  /// No description provided for @addErrorDuplicateParentRow.
  ///
  /// In en, this message translates to:
  /// **'A father or mother row already exists.'**
  String get addErrorDuplicateParentRow;

  /// No description provided for @addErrorRowPersonConflict.
  ///
  /// In en, this message translates to:
  /// **'This person cannot be chosen for this row.'**
  String get addErrorRowPersonConflict;

  /// No description provided for @addErrorDuplicateRowPerson.
  ///
  /// In en, this message translates to:
  /// **'This person is already used in another row.'**
  String get addErrorDuplicateRowPerson;

  /// No description provided for @addErrorUnionLimit.
  ///
  /// In en, this message translates to:
  /// **'The current-union limit for this person was exceeded.'**
  String get addErrorUnionLimit;

  /// No description provided for @addErrorForbiddenUnion.
  ///
  /// In en, this message translates to:
  /// **'This union is forbidden or impossible.'**
  String get addErrorForbiddenUnion;

  /// No description provided for @addErrorForbiddenNasabAncestry.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by lineage: one party is an ancestor or descendant of the other.'**
  String get addErrorForbiddenNasabAncestry;

  /// No description provided for @addErrorForbiddenNasabSiblings.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by lineage: the parties are siblings (full, paternal, or maternal).'**
  String get addErrorForbiddenNasabSiblings;

  /// No description provided for @addErrorForbiddenNasabUnclesAunts.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by lineage: one party is an uncle or aunt of the other.'**
  String get addErrorForbiddenNasabUnclesAunts;

  /// No description provided for @addErrorForbiddenNasabNephewsNieces.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by lineage: one party is a nephew or niece of the other.'**
  String get addErrorForbiddenNasabNephewsNieces;

  /// No description provided for @addErrorForbiddenBreastfeeding.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by breastfeeding: milk kinship prohibits what lineage and affinity prohibit.'**
  String get addErrorForbiddenBreastfeeding;

  /// No description provided for @addErrorForbiddenAffinitySpouseAscendant.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by affinity: one party is an ascendant of the other\'s spouse.'**
  String get addErrorForbiddenAffinitySpouseAscendant;

  /// No description provided for @addErrorForbiddenAffinityStepdaughter.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by affinity: a stepdaughter is prohibited after consummation with her mother.'**
  String get addErrorForbiddenAffinityStepdaughter;

  /// No description provided for @addErrorForbiddenAffinityMothersHusband.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by affinity: a mother\'s husband is prohibited after consummation with the mother.'**
  String get addErrorForbiddenAffinityMothersHusband;

  /// No description provided for @addErrorForbiddenAffinitySonsWife.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by affinity: she is the wife of a son or descendant.'**
  String get addErrorForbiddenAffinitySonsWife;

  /// No description provided for @addErrorForbiddenAffinityStepson.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by affinity: he is the husband\'s son or descendant.'**
  String get addErrorForbiddenAffinityStepson;

  /// No description provided for @addErrorForbiddenAffinityFathersWife.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by affinity: she is the wife of the father or grandfather.'**
  String get addErrorForbiddenAffinityFathersWife;

  /// No description provided for @addErrorForbiddenAffinityDaughtersHusband.
  ///
  /// In en, this message translates to:
  /// **'Forbidden by affinity: he is the husband of a daughter or granddaughter.'**
  String get addErrorForbiddenAffinityDaughtersHusband;

  /// No description provided for @addErrorForbiddenTwoSisters.
  ///
  /// In en, this message translates to:
  /// **'Two sisters cannot be combined simultaneously or during either waiting period.'**
  String get addErrorForbiddenTwoSisters;

  /// No description provided for @addErrorForbiddenAuntNiece.
  ///
  /// In en, this message translates to:
  /// **'A woman and her aunt cannot be combined simultaneously or during a waiting period.'**
  String get addErrorForbiddenAuntNiece;

  /// No description provided for @addErrorForbiddenFifthWife.
  ///
  /// In en, this message translates to:
  /// **'A man may not have more than four wives at the same time.'**
  String get addErrorForbiddenFifthWife;

  /// No description provided for @addErrorForbiddenWomanSecondUnion.
  ///
  /// In en, this message translates to:
  /// **'A woman may not have more than one husband at the same time.'**
  String get addErrorForbiddenWomanSecondUnion;

  /// No description provided for @addErrorForbiddenIddah.
  ///
  /// In en, this message translates to:
  /// **'A marriage contract may not be concluded with a woman in her waiting period.'**
  String get addErrorForbiddenIddah;

  /// No description provided for @addErrorForbiddenUnionBeforeBirth.
  ///
  /// In en, this message translates to:
  /// **'Temporally impossible: the union starts before one party\'s birth.'**
  String get addErrorForbiddenUnionBeforeBirth;

  /// No description provided for @addErrorForbiddenUnionAfterDeath.
  ///
  /// In en, this message translates to:
  /// **'Temporally impossible: the union is later than one party\'s death.'**
  String get addErrorForbiddenUnionAfterDeath;

  /// No description provided for @addErrorForbiddenUnionEndBeforeBirth.
  ///
  /// In en, this message translates to:
  /// **'Temporally impossible: the union ends before one party\'s birth.'**
  String get addErrorForbiddenUnionEndBeforeBirth;

  /// No description provided for @addErrorForbiddenUnionEndAfterDeath.
  ///
  /// In en, this message translates to:
  /// **'Temporally impossible: the union ends after one party\'s death.'**
  String get addErrorForbiddenUnionEndAfterDeath;

  /// No description provided for @addErrorForbiddenConsummationState.
  ///
  /// In en, this message translates to:
  /// **'Inconsistent union state: a pre-consummation contract cannot be marked consummated.'**
  String get addErrorForbiddenConsummationState;

  /// No description provided for @addErrorForbiddenUnknownTemporal.
  ///
  /// In en, this message translates to:
  /// **'Cannot verify this marriage: a date is unknown or incomparable; complete dates or correct the state first.'**
  String get addErrorForbiddenUnknownTemporal;

  /// No description provided for @addWarningClaimContradictsUnion.
  ///
  /// In en, this message translates to:
  /// **'This marriage contradicts a recorded declaration; it will remain under review if you proceed.'**
  String get addWarningClaimContradictsUnion;

  /// No description provided for @addErrorParentSexMismatch.
  ///
  /// In en, this message translates to:
  /// **'Sex/role conflict: the father must be male and the mother must be female.'**
  String get addErrorParentSexMismatch;

  /// No description provided for @addErrorBreastfeedingSelf.
  ///
  /// In en, this message translates to:
  /// **'The wet nurse, milk father, and child must be distinct people.'**
  String get addErrorBreastfeedingSelf;

  /// No description provided for @addErrorBreastfeedingSex.
  ///
  /// In en, this message translates to:
  /// **'The wet nurse must be female and the milk father must be male.'**
  String get addErrorBreastfeedingSex;

  /// No description provided for @addErrorBreastfeedingDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This breastfeeding link is already recorded.'**
  String get addErrorBreastfeedingDuplicate;

  /// No description provided for @addErrorBreastfeedingUnknown.
  ///
  /// In en, this message translates to:
  /// **'A breastfeeding link references a missing person.'**
  String get addErrorBreastfeedingUnknown;

  /// No description provided for @addSpouseConsummatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Consummated'**
  String get addSpouseConsummatedLabel;

  /// No description provided for @addSpouseConsummatedHint.
  ///
  /// In en, this message translates to:
  /// **'Uncheck to record a contract before consummation.'**
  String get addSpouseConsummatedHint;

  /// No description provided for @addClaimWarningAcknowledge.
  ///
  /// In en, this message translates to:
  /// **'I acknowledge the declaration conflict and want to proceed.'**
  String get addClaimWarningAcknowledge;

  /// No description provided for @personUnionsSection.
  ///
  /// In en, this message translates to:
  /// **'Marriages'**
  String get personUnionsSection;

  /// No description provided for @personUnionConsummated.
  ///
  /// In en, this message translates to:
  /// **'Consummated'**
  String get personUnionConsummated;

  /// No description provided for @personUnionError.
  ///
  /// In en, this message translates to:
  /// **'Could not update the union state.'**
  String get personUnionError;

  /// No description provided for @addBreastfeedingTitle.
  ///
  /// In en, this message translates to:
  /// **'Breastfeeding (mahram)'**
  String get addBreastfeedingTitle;

  /// No description provided for @addBreastfeedingStatement.
  ///
  /// In en, this message translates to:
  /// **'{nurse} breastfed {child}.'**
  String addBreastfeedingStatement(String nurse, String child);

  /// No description provided for @addBreastfeedingAdd.
  ///
  /// In en, this message translates to:
  /// **'Add breastfeeding link'**
  String get addBreastfeedingAdd;

  /// No description provided for @addBreastfeedingRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove breastfeeding link'**
  String get addBreastfeedingRemove;

  /// No description provided for @personBreastfeedingChild.
  ///
  /// In en, this message translates to:
  /// **'Breastfed child'**
  String get personBreastfeedingChild;

  /// No description provided for @personBreastfeedingNurse.
  ///
  /// In en, this message translates to:
  /// **'Wet nurse'**
  String get personBreastfeedingNurse;

  /// No description provided for @personBreastfeedingHusband.
  ///
  /// In en, this message translates to:
  /// **'Milk father (wet nurse\'s husband)'**
  String get personBreastfeedingHusband;

  /// No description provided for @personBreastfeedingHusbandNone.
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get personBreastfeedingHusbandNone;

  /// No description provided for @personBreastfeedingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get personBreastfeedingConfirm;

  /// No description provided for @personBreastfeedingCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get personBreastfeedingCancel;

  /// No description provided for @addErrorOtherParentIsTarget.
  ///
  /// In en, this message translates to:
  /// **'The other parent cannot be the child themselves.'**
  String get addErrorOtherParentIsTarget;

  /// No description provided for @addErrorRowMissingName.
  ///
  /// In en, this message translates to:
  /// **'Enter the relative\'s name or choose an existing person.'**
  String get addErrorRowMissingName;

  /// No description provided for @unionStateCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current (currently married)'**
  String get unionStateCurrent;

  /// No description provided for @unionStateContracted.
  ///
  /// In en, this message translates to:
  /// **'Contracted (marriage contract only)'**
  String get unionStateContracted;

  /// No description provided for @unionStateRevocablyDivorced.
  ///
  /// In en, this message translates to:
  /// **'Revocably divorced'**
  String get unionStateRevocablyDivorced;

  /// No description provided for @unionStateIrrevocablyDivorced.
  ///
  /// In en, this message translates to:
  /// **'Irrevocably divorced'**
  String get unionStateIrrevocablyDivorced;

  /// No description provided for @unionStateWaitingPeriod.
  ///
  /// In en, this message translates to:
  /// **'Waiting period (iddah)'**
  String get unionStateWaitingPeriod;

  /// No description provided for @unionStateWidowed.
  ///
  /// In en, this message translates to:
  /// **'Widowed (spouse died)'**
  String get unionStateWidowed;

  /// No description provided for @unionStateUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unionStateUnknown;

  /// No description provided for @addOtherParentPartnerOption.
  ///
  /// In en, this message translates to:
  /// **'{name} — {state}'**
  String addOtherParentPartnerOption(String name, String state);

  /// No description provided for @addOtherParentCoParentMother.
  ///
  /// In en, this message translates to:
  /// **'Mother of registered children — no registered marriage'**
  String get addOtherParentCoParentMother;

  /// No description provided for @addOtherParentCoParentFather.
  ///
  /// In en, this message translates to:
  /// **'Father of registered children — no registered marriage'**
  String get addOtherParentCoParentFather;

  /// No description provided for @addOtherParentDisabledSexUnsuitable.
  ///
  /// In en, this message translates to:
  /// **'Sex unsuitable for this role'**
  String get addOtherParentDisabledSexUnsuitable;

  /// No description provided for @addOtherParentDisabledUnknownSex.
  ///
  /// In en, this message translates to:
  /// **'Sex not specified'**
  String get addOtherParentDisabledUnknownSex;

  /// No description provided for @addOtherParentNewOption.
  ///
  /// In en, this message translates to:
  /// **'New person'**
  String get addOtherParentNewOption;

  /// No description provided for @addOtherParentNewNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Other parent\'s name'**
  String get addOtherParentNewNameLabel;

  /// No description provided for @addOtherParentNewSexNote.
  ///
  /// In en, this message translates to:
  /// **'Sex: {sex} — determined by the role'**
  String addOtherParentNewSexNote(String sex);

  /// No description provided for @addOtherParentNewSimilar.
  ///
  /// In en, this message translates to:
  /// **'Similar name exists: {names}'**
  String addOtherParentNewSimilar(String names);

  /// No description provided for @addOtherParentNewUse.
  ///
  /// In en, this message translates to:
  /// **'Use existing {id}'**
  String addOtherParentNewUse(String id);

  /// No description provided for @addOtherParentExistingButton.
  ///
  /// In en, this message translates to:
  /// **'Another existing person…'**
  String get addOtherParentExistingButton;

  /// No description provided for @addOtherParentExistingPickerTitleMother.
  ///
  /// In en, this message translates to:
  /// **'Choose the mother'**
  String get addOtherParentExistingPickerTitleMother;

  /// No description provided for @addOtherParentExistingPickerTitleFather.
  ///
  /// In en, this message translates to:
  /// **'Choose the father'**
  String get addOtherParentExistingPickerTitleFather;

  /// No description provided for @addOtherParentRecordUnion.
  ///
  /// In en, this message translates to:
  /// **'Record a current union between {subject} and {other}'**
  String addOtherParentRecordUnion(String subject, String other);

  /// No description provided for @addOtherParentExistingUnionNote.
  ///
  /// In en, this message translates to:
  /// **'A current union is already recorded: {state}.'**
  String addOtherParentExistingUnionNote(String state);

  /// No description provided for @addErrorOtherParentNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the other parent\'s name.'**
  String get addErrorOtherParentNameRequired;

  /// No description provided for @addErrorOtherParentSexUnsuitable.
  ///
  /// In en, this message translates to:
  /// **'The selected person\'s sex does not fit the other parent\'s role.'**
  String get addErrorOtherParentSexUnsuitable;

  /// No description provided for @addSameOtherParentTitle.
  ///
  /// In en, this message translates to:
  /// **'{role} of the next child: {name}?'**
  String addSameOtherParentTitle(String role, String name);

  /// No description provided for @addSameOtherParentUseMother.
  ///
  /// In en, this message translates to:
  /// **'Yes, same mother'**
  String get addSameOtherParentUseMother;

  /// No description provided for @addSameOtherParentUseFather.
  ///
  /// In en, this message translates to:
  /// **'Yes, same father'**
  String get addSameOtherParentUseFather;

  /// No description provided for @addSameOtherParentDismissMother.
  ///
  /// In en, this message translates to:
  /// **'Not the same mother'**
  String get addSameOtherParentDismissMother;

  /// No description provided for @addSameOtherParentDismissFather.
  ///
  /// In en, this message translates to:
  /// **'Not the same father'**
  String get addSameOtherParentDismissFather;

  /// No description provided for @addSameOtherParentRoleMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get addSameOtherParentRoleMother;

  /// No description provided for @addSameOtherParentRoleFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get addSameOtherParentRoleFather;

  /// No description provided for @addSameOtherParentHint.
  ///
  /// In en, this message translates to:
  /// **'If you do not choose, the other parent stays unknown.'**
  String get addSameOtherParentHint;

  /// No description provided for @addSavedWithSuggestion.
  ///
  /// In en, this message translates to:
  /// **'{saved} {suggestion}'**
  String addSavedWithSuggestion(String saved, String suggestion);

  /// No description provided for @addSpouseShortcutSon.
  ///
  /// In en, this message translates to:
  /// **'Son with {name}'**
  String addSpouseShortcutSon(String name);

  /// No description provided for @addSpouseShortcutDaughter.
  ///
  /// In en, this message translates to:
  /// **'Daughter with {name}'**
  String addSpouseShortcutDaughter(String name);

  /// No description provided for @addRelativeSummaryOtherUnion.
  ///
  /// In en, this message translates to:
  /// **'A current union will be recorded between {subject} and {other}.'**
  String addRelativeSummaryOtherUnion(String subject, String other);

  /// No description provided for @addRelativeSummaryNoOtherUnion.
  ///
  /// In en, this message translates to:
  /// **'No current union will be recorded between {subject} and the other parent.'**
  String addRelativeSummaryNoOtherUnion(String subject);

  /// No description provided for @addRelativeSummaryExistingOtherUnion.
  ///
  /// In en, this message translates to:
  /// **'A current union is already recorded between {subject} and {other}.'**
  String addRelativeSummaryExistingOtherUnion(String subject, String other);

  /// No description provided for @addSummaryChildOtherParentNew.
  ///
  /// In en, this message translates to:
  /// **'Other parent: new — {name}.'**
  String addSummaryChildOtherParentNew(String name);

  /// No description provided for @existingPickerRequiredSexHint.
  ///
  /// In en, this message translates to:
  /// **'Showing only: {sex}'**
  String existingPickerRequiredSexHint(String sex);

  /// No description provided for @addSharedParentTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared parent'**
  String get addSharedParentTitle;

  /// No description provided for @addSharedParentHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the shared parent explicitly. No parent is invented, and no marriage is recorded automatically.'**
  String get addSharedParentHint;

  /// No description provided for @addSharedParentRoleFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get addSharedParentRoleFather;

  /// No description provided for @addSharedParentRoleMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get addSharedParentRoleMother;

  /// No description provided for @addSharedParentExisting.
  ///
  /// In en, this message translates to:
  /// **'Existing person'**
  String get addSharedParentExisting;

  /// No description provided for @addSharedParentNew.
  ///
  /// In en, this message translates to:
  /// **'New person'**
  String get addSharedParentNew;

  /// No description provided for @addSharedParentUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get addSharedParentUnknown;

  /// No description provided for @addSharedParentChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get addSharedParentChange;

  /// No description provided for @addSharedParentPinned.
  ///
  /// In en, this message translates to:
  /// **'{role} pinned: {name} — used automatically from {subject}\'s relation'**
  String addSharedParentPinned(String role, String name, String subject);

  /// No description provided for @addSharedParentNewNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Shared parent name'**
  String get addSharedParentNewNameLabel;

  /// No description provided for @addSharedParentNewNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the shared parent\'s name.'**
  String get addSharedParentNewNameRequired;

  /// No description provided for @addSharedParentNewSexFather.
  ///
  /// In en, this message translates to:
  /// **'Sex: male — set by the father role'**
  String get addSharedParentNewSexFather;

  /// No description provided for @addSharedParentNewSexMother.
  ///
  /// In en, this message translates to:
  /// **'Sex: female — set by the mother role'**
  String get addSharedParentNewSexMother;

  /// No description provided for @addSharedParentUnknownGuidance.
  ///
  /// In en, this message translates to:
  /// **'No parent will be added now. A declaration will be recorded in both directions, and some relations may be inferred in memory from the declaration without creating a parent or a parent link. To show the remaining relations, add the missing parent for {subject} and for the other party later, or re-add the same sibling relation.'**
  String addSharedParentUnknownGuidance(String subject);

  /// No description provided for @addSharedParentSummaryPinned.
  ///
  /// In en, this message translates to:
  /// **'{role}: pinned — {name} ({id})'**
  String addSharedParentSummaryPinned(String role, String name, String id);

  /// No description provided for @addSharedParentSummaryExisting.
  ///
  /// In en, this message translates to:
  /// **'{role}: existing — {name} ({id})'**
  String addSharedParentSummaryExisting(String role, String name, String id);

  /// No description provided for @addSharedParentSummaryNew.
  ///
  /// In en, this message translates to:
  /// **'{role}: new — {name}'**
  String addSharedParentSummaryNew(String role, String name);

  /// No description provided for @addSharedParentSummaryUnknown.
  ///
  /// In en, this message translates to:
  /// **'{role}: unknown — a declaration will be recorded'**
  String addSharedParentSummaryUnknown(String role);

  /// No description provided for @addSharedParentMissingFather.
  ///
  /// In en, this message translates to:
  /// **'Choose the father'**
  String get addSharedParentMissingFather;

  /// No description provided for @addSharedParentMissingMother.
  ///
  /// In en, this message translates to:
  /// **'Choose the mother'**
  String get addSharedParentMissingMother;

  /// No description provided for @addSharedParentSavedGuidance.
  ///
  /// In en, this message translates to:
  /// **'A sibling declaration was recorded in both directions because a shared parent is unknown. Add the missing parent later or re-add the same sibling relation to complete the proof.'**
  String get addSharedParentSavedGuidance;

  /// No description provided for @addSharedParentSavedUnderReview.
  ///
  /// In en, this message translates to:
  /// **'A sibling declaration is under review because it contradicts other recorded facts.'**
  String get addSharedParentSavedUnderReview;

  /// No description provided for @addSharedParentErrorRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose the shared father or mother.'**
  String get addSharedParentErrorRequired;

  /// No description provided for @addSharedParentErrorName.
  ///
  /// In en, this message translates to:
  /// **'Enter the shared parent\'s name.'**
  String get addSharedParentErrorName;

  /// No description provided for @addSharedParentErrorSameAsCenter.
  ///
  /// In en, this message translates to:
  /// **'The shared parent cannot be the relation owner.'**
  String get addSharedParentErrorSameAsCenter;

  /// No description provided for @addSharedParentErrorSameAsTarget.
  ///
  /// In en, this message translates to:
  /// **'The shared parent cannot be the sibling being added.'**
  String get addSharedParentErrorSameAsTarget;

  /// No description provided for @addSharedParentErrorDuplicate.
  ///
  /// In en, this message translates to:
  /// **'The father and mother cannot be the same person.'**
  String get addSharedParentErrorDuplicate;

  /// No description provided for @addSharedParentErrorConflictingClaim.
  ///
  /// In en, this message translates to:
  /// **'Another sibling relation is already recorded between these two people.'**
  String get addSharedParentErrorConflictingClaim;

  /// No description provided for @addSharedParentErrorParentConflict.
  ///
  /// In en, this message translates to:
  /// **'This person already fills another confirmed parent role.'**
  String get addSharedParentErrorParentConflict;

  /// No description provided for @addSharedParentErrorRoleConflict.
  ///
  /// In en, this message translates to:
  /// **'This person cannot fill the other parent role.'**
  String get addSharedParentErrorRoleConflict;

  /// No description provided for @addSharedParentErrorSex.
  ///
  /// In en, this message translates to:
  /// **'The recorded sex does not match this parent role.'**
  String get addSharedParentErrorSex;

  /// No description provided for @addSharedParentErrorMissing.
  ///
  /// In en, this message translates to:
  /// **'The selected shared parent is no longer in the tree.'**
  String get addSharedParentErrorMissing;

  /// No description provided for @addSharedParentRowParentNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Father and mother rows are not used for a sibling. Remove this row and use the shared parent section.'**
  String get addSharedParentRowParentNotAllowed;

  /// No description provided for @addSharedParentPickerTitleFather.
  ///
  /// In en, this message translates to:
  /// **'Choose the father'**
  String get addSharedParentPickerTitleFather;

  /// No description provided for @addSharedParentPickerTitleMother.
  ///
  /// In en, this message translates to:
  /// **'Choose the mother'**
  String get addSharedParentPickerTitleMother;

  /// No description provided for @addSharedParentOptionLabel.
  ///
  /// In en, this message translates to:
  /// **'{role}: {option}'**
  String addSharedParentOptionLabel(String role, String option);

  /// No description provided for @addSharedParentPinnedSemantics.
  ///
  /// In en, this message translates to:
  /// **'{role} pinned: {name}'**
  String addSharedParentPinnedSemantics(String role, String name);

  /// No description provided for @relationClaimDerivedNotice.
  ///
  /// In en, this message translates to:
  /// **'Part of this relation is based on a recorded sibling declaration not confirmed by a parent link.'**
  String get relationClaimDerivedNotice;

  /// No description provided for @claimSiblingStepUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Recorded sibling declaration between {first} and {second} (sibling type unspecified)'**
  String claimSiblingStepUnspecified(String first, String second);

  /// No description provided for @claimSiblingStepFull.
  ///
  /// In en, this message translates to:
  /// **'Recorded full-sibling declaration between {first} and {second}'**
  String claimSiblingStepFull(String first, String second);

  /// No description provided for @claimSiblingStepPaternal.
  ///
  /// In en, this message translates to:
  /// **'Recorded paternal half-sibling declaration between {first} and {second}'**
  String claimSiblingStepPaternal(String first, String second);

  /// No description provided for @claimSiblingStepMaternal.
  ///
  /// In en, this message translates to:
  /// **'Recorded maternal half-sibling declaration between {first} and {second}'**
  String claimSiblingStepMaternal(String first, String second);

  /// No description provided for @startupErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not start the app'**
  String get startupErrorTitle;

  /// No description provided for @startupErrorDatabase.
  ///
  /// In en, this message translates to:
  /// **'Could not open the database saved on this device. Your data was not deleted. Try again; if the problem continues, check available storage.'**
  String get startupErrorDatabase;

  /// No description provided for @startupErrorKeyStore.
  ///
  /// In en, this message translates to:
  /// **'Could not access the secure encryption key on this device. Try again after restarting the device.'**
  String get startupErrorKeyStore;

  /// No description provided for @startupErrorPreferences.
  ///
  /// In en, this message translates to:
  /// **'Could not read the saved settings. Try again.'**
  String get startupErrorPreferences;

  /// No description provided for @startupErrorTrees.
  ///
  /// In en, this message translates to:
  /// **'Could not load the saved trees. Try again.'**
  String get startupErrorTrees;

  /// No description provided for @startupErrorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred while starting the app. Try again.'**
  String get startupErrorUnexpected;

  /// No description provided for @startupRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get startupRetry;

  /// No description provided for @treesSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save your latest change. The last saved version was restored.'**
  String get treesSaveError;

  /// No description provided for @settingsSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save settings. The previous value was restored.'**
  String get settingsSaveError;

  /// No description provided for @personMergeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge records'**
  String get personMergeSectionTitle;

  /// No description provided for @personMergeSplitButton.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get personMergeSplitButton;

  /// No description provided for @personMergeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Split merged person?'**
  String get personMergeConfirmTitle;

  /// No description provided for @personMergeConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The duplicate person is restored with original data and links; later edits are kept.'**
  String get personMergeConfirmBody;

  /// No description provided for @personMergeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm split'**
  String get personMergeConfirm;

  /// No description provided for @personMergeCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get personMergeCancel;

  /// No description provided for @personMergeSuccess.
  ///
  /// In en, this message translates to:
  /// **'Merged person split.'**
  String get personMergeSuccess;

  /// No description provided for @personMergeError.
  ///
  /// In en, this message translates to:
  /// **'Could not split the merged person.'**
  String get personMergeError;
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
