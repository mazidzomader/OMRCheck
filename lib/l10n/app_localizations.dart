import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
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
    Locale('en'),
    Locale('bn'),
  ];

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @print.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get print;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @stopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping…'**
  String get stopping;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @nameOptional.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get nameOptional;

  /// No description provided for @roll.
  ///
  /// In en, this message translates to:
  /// **'Roll'**
  String get roll;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @nOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total}'**
  String nOfTotal(int n, int total);

  /// No description provided for @listAnd.
  ///
  /// In en, this message translates to:
  /// **'{items} and {last}'**
  String listAnd(String items, String last);

  /// No description provided for @correct.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get correct;

  /// No description provided for @wrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong'**
  String get wrong;

  /// No description provided for @blank.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get blank;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @noKey.
  ///
  /// In en, this message translates to:
  /// **'No key'**
  String get noKey;

  /// No description provided for @check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get check;

  /// No description provided for @twoMarks.
  ///
  /// In en, this message translates to:
  /// **'Two marks'**
  String get twoMarks;

  /// No description provided for @pass.
  ///
  /// In en, this message translates to:
  /// **'Pass'**
  String get pass;

  /// No description provided for @fail.
  ///
  /// In en, this message translates to:
  /// **'Fail'**
  String get fail;

  /// No description provided for @nCorrect.
  ///
  /// In en, this message translates to:
  /// **'{n} correct'**
  String nCorrect(int n);

  /// No description provided for @nWrong.
  ///
  /// In en, this message translates to:
  /// **'{n} wrong'**
  String nWrong(int n);

  /// No description provided for @nBlank.
  ///
  /// In en, this message translates to:
  /// **'{n} blank'**
  String nBlank(int n);

  /// No description provided for @nTwoMarks.
  ///
  /// In en, this message translates to:
  /// **'{n} with two marks'**
  String nTwoMarks(int n);

  /// No description provided for @countsLine.
  ///
  /// In en, this message translates to:
  /// **'{correct} correct, {wrong} wrong, {blank} blank'**
  String countsLine(int correct, int wrong, int blank);

  /// No description provided for @untitledExam.
  ///
  /// In en, this message translates to:
  /// **'Untitled exam'**
  String get untitledExam;

  /// No description provided for @noRoll.
  ///
  /// In en, this message translates to:
  /// **'No roll'**
  String get noRoll;

  /// No description provided for @rollLabel.
  ///
  /// In en, this message translates to:
  /// **'Roll {roll}'**
  String rollLabel(String roll);

  /// No description provided for @setLabel.
  ///
  /// In en, this message translates to:
  /// **'Set {letter}'**
  String setLabel(String letter);

  /// No description provided for @setCode.
  ///
  /// In en, this message translates to:
  /// **'Set code'**
  String get setCode;

  /// No description provided for @setNotRead.
  ///
  /// In en, this message translates to:
  /// **'Not read'**
  String get setNotRead;

  /// No description provided for @errImage.
  ///
  /// In en, this message translates to:
  /// **'This image could not be opened. Try taking the photo again.'**
  String get errImage;

  /// No description provided for @errMarkers.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find the four black corner squares. Keep the whole sheet in the photo and avoid strong shadows.'**
  String get errMarkers;

  /// No description provided for @errBlurry.
  ///
  /// In en, this message translates to:
  /// **'The photo is blurred. Hold the phone still, let it focus, and take it again.'**
  String get errBlurry;

  /// No description provided for @errGlare.
  ///
  /// In en, this message translates to:
  /// **'Light is reflecting off the sheet. Tilt the sheet or move away from the lamp, then take it again.'**
  String get errGlare;

  /// No description provided for @errSheetSettings.
  ///
  /// In en, this message translates to:
  /// **'The sheet settings are not valid.'**
  String get errSheetSettings;

  /// No description provided for @couldNotRead.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the sheet'**
  String get couldNotRead;

  /// No description provided for @retake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get retake;

  /// No description provided for @couldNotOpenCamera.
  ///
  /// In en, this message translates to:
  /// **'The camera could not be opened.'**
  String get couldNotOpenCamera;

  /// No description provided for @couldNotOpenPhotos.
  ///
  /// In en, this message translates to:
  /// **'Your photos could not be opened.'**
  String get couldNotOpenPhotos;

  /// No description provided for @couldNotOpenFile.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened.'**
  String get couldNotOpenFile;

  /// No description provided for @pdfBroken.
  ///
  /// In en, this message translates to:
  /// **'This PDF could not be opened. It may be damaged or protected with a password.'**
  String get pdfBroken;

  /// No description provided for @nNotRead.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{The sheet could not be read} other{{n} of {total} could not be read}}'**
  String nNotRead(int n, int total);

  /// No description provided for @pageN.
  ///
  /// In en, this message translates to:
  /// **'Page {n}'**
  String pageN(int n);

  /// No description provided for @photoN.
  ///
  /// In en, this message translates to:
  /// **'Photo {n}'**
  String photoN(int n);

  /// No description provided for @markSheets.
  ///
  /// In en, this message translates to:
  /// **'Mark sheets'**
  String get markSheets;

  /// No description provided for @scanAdvice.
  ///
  /// In en, this message translates to:
  /// **'Lay the sheet flat in even light. All four black corner squares must be in the photo. Any rotation is fine.'**
  String get scanAdvice;

  /// No description provided for @checkEachSheet.
  ///
  /// In en, this message translates to:
  /// **'Check each sheet before saving'**
  String get checkEachSheet;

  /// No description provided for @checkEachOn.
  ///
  /// In en, this message translates to:
  /// **'You see every sheet and save it yourself.'**
  String get checkEachOn;

  /// No description provided for @checkEachOff.
  ///
  /// In en, this message translates to:
  /// **'Clear sheets are saved at once. Doubtful ones wait for you to check.'**
  String get checkEachOff;

  /// No description provided for @sourceCamera.
  ///
  /// In en, this message translates to:
  /// **'Use the camera'**
  String get sourceCamera;

  /// No description provided for @sourcePhotos.
  ///
  /// In en, this message translates to:
  /// **'Choose photos'**
  String get sourcePhotos;

  /// No description provided for @sourcePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get sourcePhoto;

  /// No description provided for @sourcePdf.
  ///
  /// In en, this message translates to:
  /// **'Import a PDF'**
  String get sourcePdf;

  /// No description provided for @onePagePerStudent.
  ///
  /// In en, this message translates to:
  /// **'One page per student'**
  String get onePagePerStudent;

  /// No description provided for @readingSheet.
  ///
  /// In en, this message translates to:
  /// **'Reading the sheet…'**
  String get readingSheet;

  /// No description provided for @readingPdf.
  ///
  /// In en, this message translates to:
  /// **'Reading the PDF…'**
  String get readingPdf;

  /// No description provided for @takingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Taking the photo…'**
  String get takingPhoto;

  /// No description provided for @fitCorners.
  ///
  /// In en, this message translates to:
  /// **'Fit all four black corner squares in the frame.'**
  String get fitCorners;

  /// No description provided for @holdSteady.
  ///
  /// In en, this message translates to:
  /// **'Hold steady.'**
  String get holdSteady;

  /// No description provided for @nextSheet.
  ///
  /// In en, this message translates to:
  /// **'Put the next sheet down.'**
  String get nextSheet;

  /// No description provided for @takePhotoNow.
  ///
  /// In en, this message translates to:
  /// **'Take the photo now'**
  String get takePhotoNow;

  /// No description provided for @cameraFailed.
  ///
  /// In en, this message translates to:
  /// **'The camera could not be started. Check that OMRCheck is allowed to use it.'**
  String get cameraFailed;

  /// No description provided for @usePhoneCamera.
  ///
  /// In en, this message translates to:
  /// **'Use the phone camera app'**
  String get usePhoneCamera;

  /// No description provided for @nMarked.
  ///
  /// In en, this message translates to:
  /// **'{n} marked'**
  String nMarked(int n);

  /// No description provided for @nToCheck.
  ///
  /// In en, this message translates to:
  /// **'{n} to check'**
  String nToCheck(int n);

  /// No description provided for @sameSheetAgain.
  ///
  /// In en, this message translates to:
  /// **'Same sheet as before. Nothing was added.'**
  String get sameSheetAgain;

  /// No description provided for @batchToCheck.
  ///
  /// In en, this message translates to:
  /// **'{who}: saved for checking'**
  String batchToCheck(String who);

  /// No description provided for @batchSaved.
  ///
  /// In en, this message translates to:
  /// **'{who}: {score}'**
  String batchSaved(String who, String score);

  /// No description provided for @checkAndSave.
  ///
  /// In en, this message translates to:
  /// **'Check and save'**
  String get checkAndSave;

  /// No description provided for @saveAndNext.
  ///
  /// In en, this message translates to:
  /// **'Save and next'**
  String get saveAndNext;

  /// No description provided for @sheet.
  ///
  /// In en, this message translates to:
  /// **'Sheet'**
  String get sheet;

  /// No description provided for @answers.
  ///
  /// In en, this message translates to:
  /// **'Answers'**
  String get answers;

  /// No description provided for @nNeedChecking.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 mark needs checking. Tap a bubble to change it.} other{{n} marks need checking. Tap a bubble to change it.}}'**
  String nNeedChecking(int n);

  /// No description provided for @rollIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The roll is incomplete'**
  String get rollIncomplete;

  /// No description provided for @rollIncompleteBody.
  ///
  /// In en, this message translates to:
  /// **'Some digits could not be read. Type the roll or tap its bubbles, or save it as it is.'**
  String get rollIncompleteBody;

  /// No description provided for @saveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get saveAnyway;

  /// No description provided for @chooseSetBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the set (A–D) marked on this sheet, so the right answer key is used.'**
  String get chooseSetBody;

  /// No description provided for @duplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'Roll {roll} is already marked'**
  String duplicateTitle(String roll);

  /// No description provided for @duplicateBody.
  ///
  /// In en, this message translates to:
  /// **'Replace the earlier result with this sheet?'**
  String get duplicateBody;

  /// No description provided for @duplicateEditBody.
  ///
  /// In en, this message translates to:
  /// **'Another sheet in this exam already has this roll. Change or delete that one first.'**
  String get duplicateEditBody;

  /// No description provided for @savedResult.
  ///
  /// In en, this message translates to:
  /// **'{who} saved: {score}'**
  String savedResult(String who, String score);

  /// No description provided for @deleteSheet.
  ///
  /// In en, this message translates to:
  /// **'Delete sheet'**
  String get deleteSheet;

  /// No description provided for @deleteSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this sheet?'**
  String get deleteSheetTitle;

  /// No description provided for @deleteSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Exams that already use this sheet keep working.'**
  String get deleteSheetBody;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'This sheet has not been saved.'**
  String get discardBody;

  /// No description provided for @discardChangesBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes to this sheet have not been saved.'**
  String get discardChangesBody;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get discard;

  /// No description provided for @rollNotInClass.
  ///
  /// In en, this message translates to:
  /// **'Roll {roll} is not on the list for {name}.'**
  String rollNotInClass(String roll, String name);

  /// No description provided for @noPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'No photo of this sheet'**
  String get noPhotoTitle;

  /// No description provided for @noPhotoBody.
  ///
  /// In en, this message translates to:
  /// **'Photos are not part of a backup, and are not kept for checked sheets in the setting for old phones. Use the Answers tab or the paper itself.'**
  String get noPhotoBody;

  /// No description provided for @reasonRoll.
  ///
  /// In en, this message translates to:
  /// **'Roll not read'**
  String get reasonRoll;

  /// No description provided for @reasonSet.
  ///
  /// In en, this message translates to:
  /// **'Set code not read'**
  String get reasonSet;

  /// No description provided for @reasonAnswers.
  ///
  /// In en, this message translates to:
  /// **'Unclear marks'**
  String get reasonAnswers;

  /// No description provided for @reasonDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Roll already marked'**
  String get reasonDuplicate;

  /// No description provided for @reasonNotInClass.
  ///
  /// In en, this message translates to:
  /// **'Roll not on the class list'**
  String get reasonNotInClass;

  /// No description provided for @sheetsToCheck.
  ///
  /// In en, this message translates to:
  /// **'Sheets to check'**
  String get sheetsToCheck;

  /// No description provided for @nSheetsToCheck.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 sheet needs checking} other{{n} sheets need checking}}'**
  String nSheetsToCheck(int n);

  /// No description provided for @checkNSheets.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Check 1 sheet} other{Check {n} sheets}}'**
  String checkNSheets(int n);

  /// No description provided for @notCountedYet.
  ///
  /// In en, this message translates to:
  /// **'Not counted in the results until you check them.'**
  String get notCountedYet;

  /// No description provided for @queueEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to check'**
  String get queueEmptyTitle;

  /// No description provided for @queueEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Every sheet counts in the results.'**
  String get queueEmptyBody;

  /// No description provided for @reportCard.
  ///
  /// In en, this message translates to:
  /// **'Report card'**
  String get reportCard;

  /// No description provided for @reportCards.
  ///
  /// In en, this message translates to:
  /// **'Report cards'**
  String get reportCards;

  /// No description provided for @editStudent.
  ///
  /// In en, this message translates to:
  /// **'Edit student'**
  String get editStudent;

  /// No description provided for @deleteResult.
  ///
  /// In en, this message translates to:
  /// **'Delete result'**
  String get deleteResult;

  /// No description provided for @deleteResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this result?'**
  String get deleteResultTitle;

  /// No description provided for @editedByTeacher.
  ///
  /// In en, this message translates to:
  /// **'Corrected by hand'**
  String get editedByTeacher;

  /// No description provided for @exams.
  ///
  /// In en, this message translates to:
  /// **'Exams'**
  String get exams;

  /// No description provided for @classes.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get classes;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @backUp.
  ///
  /// In en, this message translates to:
  /// **'Back up data'**
  String get backUp;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get restore;

  /// No description provided for @howItWorks.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get howItWorks;

  /// No description provided for @newExam.
  ///
  /// In en, this message translates to:
  /// **'New exam'**
  String get newExam;

  /// No description provided for @noExamsTitle.
  ///
  /// In en, this message translates to:
  /// **'No exams yet'**
  String get noExamsTitle;

  /// No description provided for @noExamsBody.
  ///
  /// In en, this message translates to:
  /// **'Make an exam to print its answer sheets, then mark them with this phone.'**
  String get noExamsBody;

  /// No description provided for @keyProgress.
  ///
  /// In en, this message translates to:
  /// **'Answer key: {n} of {total} set'**
  String keyProgress(int n, int total);

  /// No description provided for @nQuestions.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 question} other{{n} questions}}'**
  String nQuestions(int n);

  /// No description provided for @averageShort.
  ///
  /// In en, this message translates to:
  /// **'avg {score}'**
  String averageShort(String score);

  /// No description provided for @keyIncompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'The answer key is not finished'**
  String get keyIncompleteTitle;

  /// No description provided for @keyIncompleteBody.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 question has no answer and will not be marked. You can finish the key later; saved sheets are marked again by themselves.} other{{n} questions have no answer and will not be marked. You can finish the key later; saved sheets are marked again by themselves.}}'**
  String keyIncompleteBody(int n);

  /// No description provided for @markAnyway.
  ///
  /// In en, this message translates to:
  /// **'Mark anyway'**
  String get markAnyway;

  /// No description provided for @finishKey.
  ///
  /// In en, this message translates to:
  /// **'Finish the key'**
  String get finishKey;

  /// No description provided for @finishKeyHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap to finish the key or read it from a master sheet.'**
  String get finishKeyHelp;

  /// No description provided for @keysIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Some sets have no complete answer key'**
  String get keysIncomplete;

  /// No description provided for @deleteExamTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String deleteExamTitle(String name);

  /// No description provided for @deleteExamBody.
  ///
  /// In en, this message translates to:
  /// **'The exam, its answer key and all its results are removed from this phone.'**
  String get deleteExamBody;

  /// No description provided for @examSettings.
  ///
  /// In en, this message translates to:
  /// **'Exam settings'**
  String get examSettings;

  /// No description provided for @questionAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Question analysis'**
  String get questionAnalysis;

  /// No description provided for @classSummaryInWords.
  ///
  /// In en, this message translates to:
  /// **'Class summary in words'**
  String get classSummaryInWords;

  /// No description provided for @deleteExam.
  ///
  /// In en, this message translates to:
  /// **'Delete exam'**
  String get deleteExam;

  /// No description provided for @figureMarked.
  ///
  /// In en, this message translates to:
  /// **'marked'**
  String get figureMarked;

  /// No description provided for @average.
  ///
  /// In en, this message translates to:
  /// **'average'**
  String get average;

  /// No description provided for @highest.
  ///
  /// In en, this message translates to:
  /// **'highest'**
  String get highest;

  /// No description provided for @lowest.
  ///
  /// In en, this message translates to:
  /// **'lowest'**
  String get lowest;

  /// No description provided for @passRate.
  ///
  /// In en, this message translates to:
  /// **'passed'**
  String get passRate;

  /// No description provided for @answerKey.
  ///
  /// In en, this message translates to:
  /// **'Answer key'**
  String get answerKey;

  /// No description provided for @printSheets.
  ///
  /// In en, this message translates to:
  /// **'Print sheets'**
  String get printSheets;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @results.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get results;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @sortRoll.
  ///
  /// In en, this message translates to:
  /// **'By roll'**
  String get sortRoll;

  /// No description provided for @sortScore.
  ///
  /// In en, this message translates to:
  /// **'Highest marks first'**
  String get sortScore;

  /// No description provided for @sortRecent.
  ///
  /// In en, this message translates to:
  /// **'Last marked first'**
  String get sortRecent;

  /// No description provided for @searchResults.
  ///
  /// In en, this message translates to:
  /// **'Roll or name'**
  String get searchResults;

  /// No description provided for @noSheetsTitle.
  ///
  /// In en, this message translates to:
  /// **'No sheets marked yet'**
  String get noSheetsTitle;

  /// No description provided for @noSheetsBody.
  ///
  /// In en, this message translates to:
  /// **'Print the answer sheets, then mark the filled ones with the camera, photos or a PDF.'**
  String get noSheetsBody;

  /// No description provided for @nMissing.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 student has no sheet} other{{n} students have no sheet}}'**
  String nMissing(int n);

  /// No description provided for @missingHelp.
  ///
  /// In en, this message translates to:
  /// **'On the list for {name} but not marked yet.'**
  String missingHelp(String name);

  /// No description provided for @missingStudents.
  ///
  /// In en, this message translates to:
  /// **'Missing students'**
  String get missingStudents;

  /// No description provided for @missingOf.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total} students in {name} have no marked sheet.'**
  String missingOf(int n, int total, String name);

  /// No description provided for @checkSheetsFirst.
  ///
  /// In en, this message translates to:
  /// **'Check the waiting sheets first.'**
  String get checkSheetsFirst;

  /// No description provided for @markSheetsFirst.
  ///
  /// In en, this message translates to:
  /// **'Mark some sheets first.'**
  String get markSheetsFirst;

  /// No description provided for @exportLeavesOut.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 sheet still needs checking and is left out.} other{{n} sheets still need checking and are left out.}}'**
  String exportLeavesOut(int n);

  /// No description provided for @exportExcelHelp.
  ///
  /// In en, this message translates to:
  /// **'Results and question analysis'**
  String get exportExcelHelp;

  /// No description provided for @exportCsvHelp.
  ///
  /// In en, this message translates to:
  /// **'Plain table for other programs'**
  String get exportCsvHelp;

  /// No description provided for @exportPdfHelp.
  ///
  /// In en, this message translates to:
  /// **'Results list to print'**
  String get exportPdfHelp;

  /// No description provided for @reportCardsHelp.
  ///
  /// In en, this message translates to:
  /// **'PDF with one page per student'**
  String get reportCardsHelp;

  /// No description provided for @couldNotExport.
  ///
  /// In en, this message translates to:
  /// **'The file could not be made. Check that the phone has free space.'**
  String get couldNotExport;

  /// No description provided for @couldNotPrint.
  ///
  /// In en, this message translates to:
  /// **'Printing could not be started.'**
  String get couldNotPrint;

  /// No description provided for @analysisEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Mark some sheets to see which questions students missed.'**
  String get analysisEmptyBody;

  /// No description provided for @scoreDistribution.
  ///
  /// In en, this message translates to:
  /// **'Marks across the class'**
  String get scoreDistribution;

  /// No description provided for @distributionHelp.
  ///
  /// In en, this message translates to:
  /// **'Students in each 10% band. Hollow bars are below the pass mark.'**
  String get distributionHelp;

  /// No description provided for @questions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get questions;

  /// No description provided for @orderByMissed.
  ///
  /// In en, this message translates to:
  /// **'Most missed first'**
  String get orderByMissed;

  /// No description provided for @orderByNumber.
  ///
  /// In en, this message translates to:
  /// **'In order'**
  String get orderByNumber;

  /// No description provided for @analysisCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{From 1 sheet} other{From {n} sheets}}'**
  String analysisCount(int n);

  /// No description provided for @questionKey.
  ///
  /// In en, this message translates to:
  /// **'Question {n} · key {answer}'**
  String questionKey(int n, String answer);

  /// No description provided for @percentCorrect.
  ///
  /// In en, this message translates to:
  /// **'{n}% correct'**
  String percentCorrect(int n);

  /// No description provided for @summaryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Not enough sheets yet'**
  String get summaryEmptyTitle;

  /// No description provided for @summaryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Mark at least {n} sheets and finish the answer key to see how the class did.'**
  String summaryEmptyBody(int n);

  /// No description provided for @insightOverview.
  ///
  /// In en, this message translates to:
  /// **'{count} sheets are marked. The class average is {average}%, and {passed, plural, =0{no student passed} =1{1 student passed} other{{passed} students passed}}.'**
  String insightOverview(int count, int average, int passed);

  /// No description provided for @insightMiddle.
  ///
  /// In en, this message translates to:
  /// **'The middle half of the class scored between {low}% and {high}%.'**
  String insightMiddle(int low, int high);

  /// No description provided for @insightNearPass.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 student is within {within}% of passing.} other{{n} students are within {within}% of passing.}} A little help could be enough.'**
  String insightNearPass(int n, int within);

  /// No description provided for @insightSections.
  ///
  /// In en, this message translates to:
  /// **'{best} went best, with {bestPercent}% of answers correct. {weakest} went worst, with {weakestPercent}%.'**
  String insightSections(
    String best,
    int bestPercent,
    String weakest,
    int weakestPercent,
  );

  /// No description provided for @insightHard.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Question {list} was hard: fewer than 40% got it right.} other{Questions {list} were hard: fewer than 40% got each one right.}}'**
  String insightHard(int n, String list);

  /// No description provided for @insightHardMany.
  ///
  /// In en, this message translates to:
  /// **'{n} questions were hard: fewer than 40% got each one right. The hardest were {list}.'**
  String insightHardMany(int n, String list);

  /// No description provided for @insightPopularWrong.
  ///
  /// In en, this message translates to:
  /// **'On question {question}, {percent}% chose {option}, but the key says {answer}. Check the key, or go over this question in class.'**
  String insightPopularWrong(
    int question,
    int percent,
    String option,
    String answer,
  );

  /// No description provided for @insightBlank.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Question {list} was left blank by at least 3 in 10 students.} other{Questions {list} were each left blank by at least 3 in 10 students.}}'**
  String insightBlank(int n, String list);

  /// No description provided for @insightEasy.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 question was easy: at least 90% got it right.} other{{n} questions were easy: at least 90% got each one right.}}'**
  String insightEasy(int n);

  /// No description provided for @errOneQuestion.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 1 question'**
  String get errOneQuestion;

  /// No description provided for @errTooManyQuestions.
  ///
  /// In en, this message translates to:
  /// **'At most {n} questions fit on one A4 page with these settings'**
  String errTooManyQuestions(int n);

  /// No description provided for @keyRead.
  ///
  /// In en, this message translates to:
  /// **'Answer key read from the master sheet.'**
  String get keyRead;

  /// No description provided for @keyReadUnclear.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Answer key read. 1 question needs checking.} other{Answer key read. {n} questions need checking.}}'**
  String keyReadUnclear(int n);

  /// No description provided for @changeLayoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Change the sheet?'**
  String get changeLayoutTitle;

  /// No description provided for @changeLayoutBody.
  ///
  /// In en, this message translates to:
  /// **'Sheets already printed for this exam can no longer be read, and saved results are fitted to the new number of questions.'**
  String get changeLayoutBody;

  /// No description provided for @examTitleOptional.
  ///
  /// In en, this message translates to:
  /// **'Exam title (optional)'**
  String get examTitleOptional;

  /// No description provided for @examTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Physics class test 3'**
  String get examTitleHint;

  /// No description provided for @detailsOptional.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get detailsOptional;

  /// No description provided for @detailsHint.
  ///
  /// In en, this message translates to:
  /// **'Printed under the title'**
  String get detailsHint;

  /// No description provided for @classOptional.
  ///
  /// In en, this message translates to:
  /// **'Class (optional)'**
  String get classOptional;

  /// No description provided for @numberOfQuestions.
  ///
  /// In en, this message translates to:
  /// **'Number of questions'**
  String get numberOfQuestions;

  /// No description provided for @maxQuestions.
  ///
  /// In en, this message translates to:
  /// **'Max {n} questions with these settings'**
  String maxQuestions(int n);

  /// No description provided for @optionsPerQuestion.
  ///
  /// In en, this message translates to:
  /// **'Options per question'**
  String get optionsPerQuestion;

  /// No description provided for @rollDigits.
  ///
  /// In en, this message translates to:
  /// **'Roll digits'**
  String get rollDigits;

  /// No description provided for @nDigits.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 digit} other{{n} digits}}'**
  String nDigits(int n);

  /// No description provided for @setCodeAtoD.
  ///
  /// In en, this message translates to:
  /// **'Set code (A–D)'**
  String get setCodeAtoD;

  /// No description provided for @setCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'One answer key per set'**
  String get setCodeHelp;

  /// No description provided for @nameField.
  ///
  /// In en, this message translates to:
  /// **'Name field'**
  String get nameField;

  /// No description provided for @dateField.
  ///
  /// In en, this message translates to:
  /// **'Date field'**
  String get dateField;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @previewInvalid.
  ///
  /// In en, this message translates to:
  /// **'Correct the settings above to see the sheet.'**
  String get previewInvalid;

  /// No description provided for @marksPerCorrect.
  ///
  /// In en, this message translates to:
  /// **'Marks per correct'**
  String get marksPerCorrect;

  /// No description provided for @errAboveZero.
  ///
  /// In en, this message translates to:
  /// **'Enter a number above 0'**
  String get errAboveZero;

  /// No description provided for @negativePerWrong.
  ///
  /// In en, this message translates to:
  /// **'Minus per wrong'**
  String get negativePerWrong;

  /// No description provided for @negativeHint.
  ///
  /// In en, this message translates to:
  /// **'0.25, or 0 for none'**
  String get negativeHint;

  /// No description provided for @errZeroOrMore.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 or more'**
  String get errZeroOrMore;

  /// No description provided for @passMark.
  ///
  /// In en, this message translates to:
  /// **'Pass mark (%)'**
  String get passMark;

  /// No description provided for @gradesHelp.
  ///
  /// In en, this message translates to:
  /// **'Grades: {bands}'**
  String gradesHelp(String bands);

  /// No description provided for @errPercent.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 to 100'**
  String get errPercent;

  /// No description provided for @sections.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get sections;

  /// No description provided for @addSection.
  ///
  /// In en, this message translates to:
  /// **'Add section'**
  String get addSection;

  /// No description provided for @editSection.
  ///
  /// In en, this message translates to:
  /// **'Edit section'**
  String get editSection;

  /// No description provided for @removeSection.
  ///
  /// In en, this message translates to:
  /// **'Remove section'**
  String get removeSection;

  /// No description provided for @sectionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Every question carries the same marks. Add a section to give a range of questions different marks.'**
  String get sectionsHelp;

  /// No description provided for @questionsRange.
  ///
  /// In en, this message translates to:
  /// **'Questions {from}–{to}'**
  String questionsRange(int from, int to);

  /// No description provided for @sectionLine.
  ///
  /// In en, this message translates to:
  /// **'Questions {from}–{to}, {marks} marks each'**
  String sectionLine(int from, int to, String marks);

  /// No description provided for @errSectionRange.
  ///
  /// In en, this message translates to:
  /// **'Goes past the last question ({n})'**
  String errSectionRange(int n);

  /// No description provided for @fromQuestion.
  ///
  /// In en, this message translates to:
  /// **'From question'**
  String get fromQuestion;

  /// No description provided for @toQuestion.
  ///
  /// In en, this message translates to:
  /// **'To question'**
  String get toQuestion;

  /// No description provided for @keyHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap the correct option. Tap more than one to accept several answers. The button at the end cancels a question, so everyone gets its marks.'**
  String get keyHelp;

  /// No description provided for @keyUnclear.
  ///
  /// In en, this message translates to:
  /// **'The shaded rows were unclear on the master sheet. Please check them.'**
  String get keyUnclear;

  /// No description provided for @cancelledRow.
  ///
  /// In en, this message translates to:
  /// **'Cancelled, full marks for everyone'**
  String get cancelledRow;

  /// No description provided for @cancelQuestion.
  ///
  /// In en, this message translates to:
  /// **'Cancel question'**
  String get cancelQuestion;

  /// No description provided for @restoreQuestion.
  ///
  /// In en, this message translates to:
  /// **'Restore question'**
  String get restoreQuestion;

  /// No description provided for @answerSheet.
  ///
  /// In en, this message translates to:
  /// **'Answer sheet'**
  String get answerSheet;

  /// No description provided for @marking.
  ///
  /// In en, this message translates to:
  /// **'Marking'**
  String get marking;

  /// No description provided for @scanMaster.
  ///
  /// In en, this message translates to:
  /// **'Read a master sheet'**
  String get scanMaster;

  /// No description provided for @createExam.
  ///
  /// In en, this message translates to:
  /// **'Create exam'**
  String get createExam;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @printAdvice.
  ///
  /// In en, this message translates to:
  /// **'Print on plain white A4 at 100% (“Actual size”), not “Fit to page”. Photocopies work if the four corner squares stay sharp and black.'**
  String get printAdvice;

  /// No description provided for @newClass.
  ///
  /// In en, this message translates to:
  /// **'New class'**
  String get newClass;

  /// No description provided for @renameClass.
  ///
  /// In en, this message translates to:
  /// **'Rename class'**
  String get renameClass;

  /// No description provided for @deleteClass.
  ///
  /// In en, this message translates to:
  /// **'Delete class'**
  String get deleteClass;

  /// No description provided for @className.
  ///
  /// In en, this message translates to:
  /// **'Class name'**
  String get className;

  /// No description provided for @classNameHint.
  ///
  /// In en, this message translates to:
  /// **'Class 9, Section A'**
  String get classNameHint;

  /// No description provided for @noClassesTitle.
  ///
  /// In en, this message translates to:
  /// **'No classes yet'**
  String get noClassesTitle;

  /// No description provided for @noClassesBody.
  ///
  /// In en, this message translates to:
  /// **'Add a class list to see names beside rolls and to find students whose sheet is missing.'**
  String get noClassesBody;

  /// No description provided for @nStudents.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 student} other{{n} students}}'**
  String nStudents(int n);

  /// No description provided for @deleteClassTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String deleteClassTitle(String name);

  /// No description provided for @deleteClassBody.
  ///
  /// In en, this message translates to:
  /// **'The student list is removed. Exams and results stay, but show rolls without names from this list.'**
  String get deleteClassBody;

  /// No description provided for @addStudent.
  ///
  /// In en, this message translates to:
  /// **'Add student'**
  String get addStudent;

  /// No description provided for @noStudentsTitle.
  ///
  /// In en, this message translates to:
  /// **'No students yet'**
  String get noStudentsTitle;

  /// No description provided for @noStudentsBody.
  ///
  /// In en, this message translates to:
  /// **'Import a list from Excel (.xlsx) or CSV with a roll and a name in each row, or add students one by one.'**
  String get noStudentsBody;

  /// No description provided for @noName.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get noName;

  /// No description provided for @importList.
  ///
  /// In en, this message translates to:
  /// **'Import a list'**
  String get importList;

  /// No description provided for @importHelp.
  ///
  /// In en, this message translates to:
  /// **'Check that these are the right columns. Students already on the list with the same roll are updated.'**
  String get importHelp;

  /// No description provided for @rollColumn.
  ///
  /// In en, this message translates to:
  /// **'Roll column'**
  String get rollColumn;

  /// No description provided for @nameColumn.
  ///
  /// In en, this message translates to:
  /// **'Name column'**
  String get nameColumn;

  /// No description provided for @columnN.
  ///
  /// In en, this message translates to:
  /// **'Column {n}'**
  String columnN(int n);

  /// No description provided for @columnSample.
  ///
  /// In en, this message translates to:
  /// **'Column {n} ({sample})'**
  String columnSample(int n, String sample);

  /// No description provided for @andNMore.
  ///
  /// In en, this message translates to:
  /// **'and {n} more'**
  String andNMore(int n);

  /// No description provided for @addNStudents.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Add 1 student} other{Add {n} students}}'**
  String addNStudents(int n);

  /// No description provided for @importedN.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 student imported.} other{{n} students imported.}}'**
  String importedN(int n);

  /// No description provided for @couldNotImport.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t import the list'**
  String get couldNotImport;

  /// No description provided for @rosterUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file is not an Excel (.xlsx) or CSV file.'**
  String get rosterUnreadable;

  /// No description provided for @rosterOldExcel.
  ///
  /// In en, this message translates to:
  /// **'This is an old Excel file (.xls). Open it in Excel or Google Sheets, save it as .xlsx or CSV, and import that.'**
  String get rosterOldExcel;

  /// No description provided for @rosterEmpty.
  ///
  /// In en, this message translates to:
  /// **'This file has no rows.'**
  String get rosterEmpty;

  /// No description provided for @rollTaken.
  ///
  /// In en, this message translates to:
  /// **'Already on this list'**
  String get rollTaken;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as the phone'**
  String get languageSystem;

  /// No description provided for @lowEndMode.
  ///
  /// In en, this message translates to:
  /// **'Lighter mode for old phones'**
  String get lowEndMode;

  /// No description provided for @lowEndModeHelp.
  ///
  /// In en, this message translates to:
  /// **'Reads sheets faster with less detail, and keeps photos only of sheets waiting to be checked.'**
  String get lowEndModeHelp;

  /// No description provided for @appLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLock;

  /// No description provided for @appLockHelp.
  ///
  /// In en, this message translates to:
  /// **'Ask for a PIN when OMRCheck opens.'**
  String get appLockHelp;

  /// No description provided for @useBiometric.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint or face'**
  String get useBiometric;

  /// No description provided for @unlockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock OMRCheck'**
  String get unlockReason;

  /// No description provided for @enterPin.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN to see your exams.'**
  String get enterPin;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @wrongPin.
  ///
  /// In en, this message translates to:
  /// **'That PIN is not right.'**
  String get wrongPin;

  /// No description provided for @enterPinToTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN to turn off the lock.'**
  String get enterPinToTurnOff;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @choosePin.
  ///
  /// In en, this message translates to:
  /// **'Choose a PIN of {min} to {max} digits.'**
  String choosePin(int min, int max);

  /// No description provided for @repeatPin.
  ///
  /// In en, this message translates to:
  /// **'Type the same PIN again.'**
  String get repeatPin;

  /// No description provided for @pinsDiffer.
  ///
  /// In en, this message translates to:
  /// **'The two PINs are different.'**
  String get pinsDiffer;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get pin;

  /// No description provided for @pinWarning.
  ///
  /// In en, this message translates to:
  /// **'A forgotten PIN cannot be recovered. Keep a backup of your exams.'**
  String get pinWarning;

  /// No description provided for @tooManyTries.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait {n} seconds.'**
  String tooManyTries(int n);

  /// No description provided for @nothingToBackUp.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to back up yet.'**
  String get nothingToBackUp;

  /// No description provided for @couldNotBackUp.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be made. Check that the phone has free space.'**
  String get couldNotBackUp;

  /// No description provided for @couldNotRestore.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore'**
  String get couldNotRestore;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get restoreTitle;

  /// No description provided for @restoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreAction;

  /// No description provided for @backupContents.
  ///
  /// In en, this message translates to:
  /// **'It has {exams, plural, =1{1 exam} other{{exams} exams}}, {results, plural, =1{1 result} other{{results} results}} and {classes, plural, =1{1 class} other{{classes} classes}}.'**
  String backupContents(int exams, int results, int classes);

  /// No description provided for @restoreChoices.
  ///
  /// In en, this message translates to:
  /// **'Add: keeps what is on this phone and updates matching items.\n\nReplace: this phone will have exactly what is in the backup.'**
  String get restoreChoices;

  /// No description provided for @replaceAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace everything on this phone?'**
  String get replaceAllTitle;

  /// No description provided for @replaceAllBody.
  ///
  /// In en, this message translates to:
  /// **'Exams, classes and results that are not in the backup are removed, along with all saved photos of sheets.'**
  String get replaceAllBody;

  /// No description provided for @restored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored.'**
  String get restored;

  /// No description provided for @restoreFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. What was on this phone has not changed.'**
  String get restoreFailedBody;

  /// No description provided for @backupNotABackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not an OMRCheck backup.'**
  String get backupNotABackup;

  /// No description provided for @backupNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version of OMRCheck. Update the app, then try again.'**
  String get backupNewer;

  /// No description provided for @backupDamaged.
  ///
  /// In en, this message translates to:
  /// **'This backup is damaged and could not be read.'**
  String get backupDamaged;

  /// No description provided for @stepExam.
  ///
  /// In en, this message translates to:
  /// **'Make an exam'**
  String get stepExam;

  /// No description provided for @stepExamBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the number of questions, the options, the roll digits and the marks.'**
  String get stepExamBody;

  /// No description provided for @stepPrint.
  ///
  /// In en, this message translates to:
  /// **'Print the answer sheet'**
  String get stepPrint;

  /// No description provided for @stepPrintBody.
  ///
  /// In en, this message translates to:
  /// **'Print it on A4 at 100% and give a copy to each student.'**
  String get stepPrintBody;

  /// No description provided for @stepKey.
  ///
  /// In en, this message translates to:
  /// **'Set the answer key'**
  String get stepKey;

  /// No description provided for @stepKeyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the correct answers, or fill in one sheet yourself and read it.'**
  String get stepKeyBody;

  /// No description provided for @stepMark.
  ///
  /// In en, this message translates to:
  /// **'Mark the sheets'**
  String get stepMark;

  /// No description provided for @stepMarkBody.
  ///
  /// In en, this message translates to:
  /// **'Photograph each sheet. The page is straightened even if the photo is tilted or upside down.'**
  String get stepMarkBody;

  /// No description provided for @stepCheck.
  ///
  /// In en, this message translates to:
  /// **'Check what is unclear'**
  String get stepCheck;

  /// No description provided for @stepCheckBody.
  ///
  /// In en, this message translates to:
  /// **'Light marks, erasures and double answers are pointed out. Tap a bubble to correct it.'**
  String get stepCheckBody;

  /// No description provided for @stepExport.
  ///
  /// In en, this message translates to:
  /// **'Share the results'**
  String get stepExport;

  /// No description provided for @stepExportBody.
  ///
  /// In en, this message translates to:
  /// **'Export to Excel, CSV or PDF, or print a report card for each student.'**
  String get stepExportBody;

  /// No description provided for @howReadingWorks.
  ///
  /// In en, this message translates to:
  /// **'How marks are read'**
  String get howReadingWorks;

  /// No description provided for @howReadingWorksBody.
  ///
  /// In en, this message translates to:
  /// **'Every bubble is compared with the paper right around it, so shadows do not count as marks. How dark a filled bubble is gets worked out for each sheet, to suit each student’s pen or pencil. Anything doubtful is shown to you and never decided silently.'**
  String get howReadingWorksBody;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'Everything happens on this phone. Nothing is uploaded and no account is needed.'**
  String get privacyBody;

  /// No description provided for @errPage.
  ///
  /// In en, this message translates to:
  /// **'This doesn\'t look like the sheet chosen for this exam. Keep the whole page in the photo, on a darker surface if you can.'**
  String get errPage;

  /// No description provided for @scanAdvicePage.
  ///
  /// In en, this message translates to:
  /// **'Lay the sheet flat in even light, on something darker than the paper. The whole page must be in the photo.'**
  String get scanAdvicePage;

  /// No description provided for @fitPage.
  ///
  /// In en, this message translates to:
  /// **'Fit the whole page in the frame.'**
  String get fitPage;

  /// No description provided for @sheetUsed.
  ///
  /// In en, this message translates to:
  /// **'Sheet'**
  String get sheetUsed;

  /// No description provided for @sheetFromApp.
  ///
  /// In en, this message translates to:
  /// **'Printed from OMRCheck'**
  String get sheetFromApp;

  /// No description provided for @sheetAnother.
  ///
  /// In en, this message translates to:
  /// **'Another printed sheet…'**
  String get sheetAnother;

  /// No description provided for @printedSheets.
  ///
  /// In en, this message translates to:
  /// **'Other printed sheets'**
  String get printedSheets;

  /// No description provided for @printedSheetsHelp.
  ///
  /// In en, this message translates to:
  /// **'Board or school sheets you have set up'**
  String get printedSheetsHelp;

  /// No description provided for @noPrintedSheets.
  ///
  /// In en, this message translates to:
  /// **'No sheets added'**
  String get noPrintedSheets;

  /// No description provided for @noPrintedSheetsBody.
  ///
  /// In en, this message translates to:
  /// **'Add a blank board or school sheet once. After that, any exam can use it.'**
  String get noPrintedSheetsBody;

  /// No description provided for @addSheet.
  ///
  /// In en, this message translates to:
  /// **'Add a sheet'**
  String get addSheet;

  /// No description provided for @blankSheetAdvice.
  ///
  /// In en, this message translates to:
  /// **'Use a blank sheet. Lay it flat in even light, on something darker than the paper.'**
  String get blankSheetAdvice;

  /// No description provided for @firstPageOnly.
  ///
  /// In en, this message translates to:
  /// **'The first page is used'**
  String get firstPageOnly;

  /// No description provided for @pageCorners.
  ///
  /// In en, this message translates to:
  /// **'Page corners'**
  String get pageCorners;

  /// No description provided for @pageCornersHelp.
  ///
  /// In en, this message translates to:
  /// **'Drag each ring to a corner of the page.'**
  String get pageCornersHelp;

  /// No description provided for @turnPicture.
  ///
  /// In en, this message translates to:
  /// **'Turn the picture'**
  String get turnPicture;

  /// No description provided for @paperSize.
  ///
  /// In en, this message translates to:
  /// **'Paper size'**
  String get paperSize;

  /// No description provided for @cornerN.
  ///
  /// In en, this message translates to:
  /// **'Corner {n}'**
  String cornerN(int n);

  /// No description provided for @placeBubbles.
  ///
  /// In en, this message translates to:
  /// **'Place the bubbles'**
  String get placeBubbles;

  /// No description provided for @placeHelpStart.
  ///
  /// In en, this message translates to:
  /// **'Add each block of bubbles on the sheet: the questions, the roll number and the set code.'**
  String get placeHelpStart;

  /// No description provided for @placeHelpDrag.
  ///
  /// In en, this message translates to:
  /// **'Drag the two rings onto the first and the last bubble of the block.'**
  String get placeHelpDrag;

  /// No description provided for @placeSnapped.
  ///
  /// In en, this message translates to:
  /// **'Lined up with the printed bubbles.'**
  String get placeSnapped;

  /// No description provided for @placeNotSnapped.
  ///
  /// In en, this message translates to:
  /// **'No printed bubbles found here. Zoom in and move the rings.'**
  String get placeNotSnapped;

  /// No description provided for @addBubbles.
  ///
  /// In en, this message translates to:
  /// **'Add bubbles'**
  String get addBubbles;

  /// No description provided for @blockQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get blockQuestions;

  /// No description provided for @blockQuestionsHelp.
  ///
  /// In en, this message translates to:
  /// **'One column at a time, in order'**
  String get blockQuestionsHelp;

  /// No description provided for @blockRoll.
  ///
  /// In en, this message translates to:
  /// **'Roll number'**
  String get blockRoll;

  /// No description provided for @blockQuestionsLine.
  ///
  /// In en, this message translates to:
  /// **'Questions {from}–{to}'**
  String blockQuestionsLine(int from, int to);

  /// No description provided for @blockRollLine.
  ///
  /// In en, this message translates to:
  /// **'Roll number, {n} digits'**
  String blockRollLine(int n);

  /// No description provided for @questionsInColumn.
  ///
  /// In en, this message translates to:
  /// **'Questions in this column'**
  String get questionsInColumn;

  /// No description provided for @errRange.
  ///
  /// In en, this message translates to:
  /// **'Between {min} and {max}'**
  String errRange(int min, int max);

  /// No description provided for @firstRow.
  ///
  /// In en, this message translates to:
  /// **'Top row'**
  String get firstRow;

  /// No description provided for @firstBubble.
  ///
  /// In en, this message translates to:
  /// **'First bubble'**
  String get firstBubble;

  /// No description provided for @lastBubble.
  ///
  /// In en, this message translates to:
  /// **'Last bubble'**
  String get lastBubble;

  /// No description provided for @saveSheet.
  ///
  /// In en, this message translates to:
  /// **'Save sheet'**
  String get saveSheet;

  /// No description provided for @sheetName.
  ///
  /// In en, this message translates to:
  /// **'Sheet name'**
  String get sheetName;

  /// No description provided for @sheetNameHint.
  ///
  /// In en, this message translates to:
  /// **'Board answer sheet, 60 questions'**
  String get sheetNameHint;

  /// No description provided for @notLinedUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Save without lining up?'**
  String get notLinedUpTitle;

  /// No description provided for @notLinedUpBody.
  ///
  /// In en, this message translates to:
  /// **'Some rings are not on printed bubbles. Marks there may be read wrongly.'**
  String get notLinedUpBody;

  /// No description provided for @discardSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get discardSheetTitle;

  /// No description provided for @discardSheetBody.
  ///
  /// In en, this message translates to:
  /// **'The bubbles you placed will be lost.'**
  String get discardSheetBody;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark answer sheets with this phone'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Print the sheets, photograph the filled ones, and get every student’s marks. It works without internet.'**
  String get welcomeBody;

  /// No description provided for @welcomeStep1.
  ///
  /// In en, this message translates to:
  /// **'Make and print'**
  String get welcomeStep1;

  /// No description provided for @welcomeStep1Body.
  ///
  /// In en, this message translates to:
  /// **'Choose the number of questions and print the A4 sheet.'**
  String get welcomeStep1Body;

  /// No description provided for @welcomeStep2.
  ///
  /// In en, this message translates to:
  /// **'Mark'**
  String get welcomeStep2;

  /// No description provided for @welcomeStep2Body.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone over each sheet. It takes the photo by itself.'**
  String get welcomeStep2Body;

  /// No description provided for @welcomeStep3.
  ///
  /// In en, this message translates to:
  /// **'Check and share'**
  String get welcomeStep3;

  /// No description provided for @welcomeStep3Body.
  ///
  /// In en, this message translates to:
  /// **'Look at anything unclear, then share the results.'**
  String get welcomeStep3Body;

  /// No description provided for @trySample.
  ///
  /// In en, this message translates to:
  /// **'Try with a sample sheet'**
  String get trySample;

  /// No description provided for @startOwn.
  ///
  /// In en, this message translates to:
  /// **'Start with my own exam'**
  String get startOwn;

  /// No description provided for @sampleExamName.
  ///
  /// In en, this message translates to:
  /// **'Practice exam'**
  String get sampleExamName;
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
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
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
