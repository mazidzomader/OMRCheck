// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get save => 'Save';

  @override
  String get done => 'Done';

  @override
  String get delete => 'Delete';

  @override
  String get remove => 'Remove';

  @override
  String get add => 'Add';

  @override
  String get replace => 'Replace';

  @override
  String get change => 'Change';

  @override
  String get share => 'Share';

  @override
  String get print => 'Print';

  @override
  String get none => 'None';

  @override
  String get stop => 'Stop';

  @override
  String get stopping => 'Stopping…';

  @override
  String get name => 'Name';

  @override
  String get nameOptional => 'Name (optional)';

  @override
  String get roll => 'Roll';

  @override
  String get continueLabel => 'Continue';

  @override
  String nOfTotal(int n, int total) {
    return '$n of $total';
  }

  @override
  String listAnd(String items, String last) {
    return '$items and $last';
  }

  @override
  String get correct => 'Correct';

  @override
  String get wrong => 'Wrong';

  @override
  String get blank => 'Blank';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get noKey => 'No key';

  @override
  String get check => 'Check';

  @override
  String get twoMarks => 'Two marks';

  @override
  String get pass => 'Pass';

  @override
  String get fail => 'Fail';

  @override
  String nCorrect(int n) {
    return '$n correct';
  }

  @override
  String nWrong(int n) {
    return '$n wrong';
  }

  @override
  String nBlank(int n) {
    return '$n blank';
  }

  @override
  String nTwoMarks(int n) {
    return '$n with two marks';
  }

  @override
  String countsLine(int correct, int wrong, int blank) {
    return '$correct correct, $wrong wrong, $blank blank';
  }

  @override
  String get untitledExam => 'Untitled exam';

  @override
  String get noRoll => 'No roll';

  @override
  String rollLabel(String roll) {
    return 'Roll $roll';
  }

  @override
  String setLabel(String letter) {
    return 'Set $letter';
  }

  @override
  String get setCode => 'Set code';

  @override
  String get setNotRead => 'Not read';

  @override
  String get errImage =>
      'This image could not be opened. Try taking the photo again.';

  @override
  String get errMarkers =>
      'Couldn\'t find the four black corner squares. Keep the whole sheet in the photo and avoid strong shadows.';

  @override
  String get errBlurry =>
      'The photo is blurred. Hold the phone still, let it focus, and take it again.';

  @override
  String get errGlare =>
      'Light is reflecting off the sheet. Tilt the sheet or move away from the lamp, then take it again.';

  @override
  String get errSheetSettings => 'The sheet settings are not valid.';

  @override
  String get couldNotRead => 'Couldn\'t read the sheet';

  @override
  String get retake => 'Retake';

  @override
  String get couldNotOpenCamera => 'The camera could not be opened.';

  @override
  String get couldNotOpenPhotos => 'Your photos could not be opened.';

  @override
  String get couldNotOpenFile => 'The file could not be opened.';

  @override
  String get pdfBroken =>
      'This PDF could not be opened. It may be damaged or protected with a password.';

  @override
  String nNotRead(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$n of $total could not be read',
      one: 'The sheet could not be read',
    );
    return '$_temp0';
  }

  @override
  String pageN(int n) {
    return 'Page $n';
  }

  @override
  String photoN(int n) {
    return 'Photo $n';
  }

  @override
  String get markSheets => 'Mark sheets';

  @override
  String get scanAdvice =>
      'Lay the sheet flat in even light. All four black corner squares must be in the photo. Any rotation is fine.';

  @override
  String get checkEachSheet => 'Check each sheet before saving';

  @override
  String get checkEachOn => 'You see every sheet and save it yourself.';

  @override
  String get checkEachOff =>
      'Clear sheets are saved at once. Doubtful ones wait for you to check.';

  @override
  String get sourceCamera => 'Use the camera';

  @override
  String get sourcePhotos => 'Choose photos';

  @override
  String get sourcePhoto => 'Choose a photo';

  @override
  String get sourcePdf => 'Import a PDF';

  @override
  String get onePagePerStudent => 'One page per student';

  @override
  String get readingSheet => 'Reading the sheet…';

  @override
  String get readingPdf => 'Reading the PDF…';

  @override
  String get takingPhoto => 'Taking the photo…';

  @override
  String get fitCorners => 'Fit all four black corner squares in the frame.';

  @override
  String get holdSteady => 'Hold steady.';

  @override
  String get nextSheet => 'Put the next sheet down.';

  @override
  String get takePhotoNow => 'Take the photo now';

  @override
  String get cameraFailed =>
      'The camera could not be started. Check that OMRCheck is allowed to use it.';

  @override
  String get usePhoneCamera => 'Use the phone camera app';

  @override
  String nMarked(int n) {
    return '$n marked';
  }

  @override
  String nToCheck(int n) {
    return '$n to check';
  }

  @override
  String get sameSheetAgain => 'Same sheet as before. Nothing was added.';

  @override
  String batchToCheck(String who) {
    return '$who: saved for checking';
  }

  @override
  String batchSaved(String who, String score) {
    return '$who: $score';
  }

  @override
  String get checkAndSave => 'Check and save';

  @override
  String get saveAndNext => 'Save and next';

  @override
  String get sheet => 'Sheet';

  @override
  String get answers => 'Answers';

  @override
  String nNeedChecking(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n marks need checking. Tap a bubble to change it.',
      one: '1 mark needs checking. Tap a bubble to change it.',
    );
    return '$_temp0';
  }

  @override
  String get rollIncomplete => 'The roll is incomplete';

  @override
  String get rollIncompleteBody =>
      'Some digits could not be read. Type the roll or tap its bubbles, or save it as it is.';

  @override
  String get saveAnyway => 'Save anyway';

  @override
  String get chooseSetBody =>
      'Choose the set (A–D) marked on this sheet, so the right answer key is used.';

  @override
  String duplicateTitle(String roll) {
    return 'Roll $roll is already marked';
  }

  @override
  String get duplicateBody => 'Replace the earlier result with this sheet?';

  @override
  String get duplicateEditBody =>
      'Another sheet in this exam already has this roll. Change or delete that one first.';

  @override
  String savedResult(String who, String score) {
    return '$who saved: $score';
  }

  @override
  String get deleteSheet => 'Delete sheet';

  @override
  String get deleteSheetTitle => 'Delete this sheet?';

  @override
  String get deleteSheetBody =>
      'Exams that already use this sheet keep working.';

  @override
  String get discardTitle => 'Leave without saving?';

  @override
  String get discardBody => 'This sheet has not been saved.';

  @override
  String get discardChangesBody =>
      'Your changes to this sheet have not been saved.';

  @override
  String get discard => 'Leave';

  @override
  String rollNotInClass(String roll, String name) {
    return 'Roll $roll is not on the list for $name.';
  }

  @override
  String get noPhotoTitle => 'No photo of this sheet';

  @override
  String get noPhotoBody =>
      'Photos are not part of a backup, and are not kept for checked sheets in the setting for old phones. Use the Answers tab or the paper itself.';

  @override
  String get reasonRoll => 'Roll not read';

  @override
  String get reasonSet => 'Set code not read';

  @override
  String get reasonAnswers => 'Unclear marks';

  @override
  String get reasonDuplicate => 'Roll already marked';

  @override
  String get reasonNotInClass => 'Roll not on the class list';

  @override
  String get sheetsToCheck => 'Sheets to check';

  @override
  String nSheetsToCheck(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sheets need checking',
      one: '1 sheet needs checking',
    );
    return '$_temp0';
  }

  @override
  String checkNSheets(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Check $n sheets',
      one: 'Check 1 sheet',
    );
    return '$_temp0';
  }

  @override
  String get notCountedYet =>
      'Not counted in the results until you check them.';

  @override
  String get queueEmptyTitle => 'Nothing left to check';

  @override
  String get queueEmptyBody => 'Every sheet counts in the results.';

  @override
  String get reportCard => 'Report card';

  @override
  String get reportCards => 'Report cards';

  @override
  String get editStudent => 'Edit student';

  @override
  String get deleteResult => 'Delete result';

  @override
  String get deleteResultTitle => 'Delete this result?';

  @override
  String get editedByTeacher => 'Corrected by hand';

  @override
  String get exams => 'Exams';

  @override
  String get classes => 'Classes';

  @override
  String get settings => 'Settings';

  @override
  String get backUp => 'Back up data';

  @override
  String get restore => 'Restore from backup';

  @override
  String get howItWorks => 'How it works';

  @override
  String get newExam => 'New exam';

  @override
  String get noExamsTitle => 'No exams yet';

  @override
  String get noExamsBody =>
      'Make an exam to print its answer sheets, then mark them with this phone.';

  @override
  String keyProgress(int n, int total) {
    return 'Answer key: $n of $total set';
  }

  @override
  String nQuestions(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n questions',
      one: '1 question',
    );
    return '$_temp0';
  }

  @override
  String averageShort(String score) {
    return 'avg $score';
  }

  @override
  String get keyIncompleteTitle => 'The answer key is not finished';

  @override
  String keyIncompleteBody(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n questions have no answer and will not be marked. You can finish the key later; saved sheets are marked again by themselves.',
      one: '1 question has no answer and will not be marked. You can finish the key later; saved sheets are marked again by themselves.',
    );
    return '$_temp0';
  }

  @override
  String get markAnyway => 'Mark anyway';

  @override
  String get finishKey => 'Finish the key';

  @override
  String get finishKeyHelp =>
      'Tap to finish the key or read it from a master sheet.';

  @override
  String get keysIncomplete => 'Some sets have no complete answer key';

  @override
  String deleteExamTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get deleteExamBody =>
      'The exam, its answer key and all its results are removed from this phone.';

  @override
  String get examSettings => 'Exam settings';

  @override
  String get questionAnalysis => 'Question analysis';

  @override
  String get classSummaryInWords => 'Class summary in words';

  @override
  String get deleteExam => 'Delete exam';

  @override
  String get figureMarked => 'marked';

  @override
  String get average => 'average';

  @override
  String get highest => 'highest';

  @override
  String get lowest => 'lowest';

  @override
  String get passRate => 'passed';

  @override
  String get answerKey => 'Answer key';

  @override
  String get printSheets => 'Print sheets';

  @override
  String get export => 'Export';

  @override
  String get results => 'Results';

  @override
  String get sort => 'Sort';

  @override
  String get sortRoll => 'By roll';

  @override
  String get sortScore => 'Highest marks first';

  @override
  String get sortRecent => 'Last marked first';

  @override
  String get searchResults => 'Roll or name';

  @override
  String get noSheetsTitle => 'No sheets marked yet';

  @override
  String get noSheetsBody =>
      'Print the answer sheets, then mark the filled ones with the camera, photos or a PDF.';

  @override
  String nMissing(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n students have no sheet',
      one: '1 student has no sheet',
    );
    return '$_temp0';
  }

  @override
  String missingHelp(String name) {
    return 'On the list for $name but not marked yet.';
  }

  @override
  String get missingStudents => 'Missing students';

  @override
  String missingOf(int n, int total, String name) {
    return '$n of $total students in $name have no marked sheet.';
  }

  @override
  String get checkSheetsFirst => 'Check the waiting sheets first.';

  @override
  String get markSheetsFirst => 'Mark some sheets first.';

  @override
  String exportLeavesOut(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n sheets still need checking and are left out.',
      one: '1 sheet still needs checking and is left out.',
    );
    return '$_temp0';
  }

  @override
  String get exportExcelHelp => 'Results and question analysis';

  @override
  String get exportCsvHelp => 'Plain table for other programs';

  @override
  String get exportPdfHelp => 'Results list to print';

  @override
  String get reportCardsHelp => 'PDF with one page per student';

  @override
  String get couldNotExport =>
      'The file could not be made. Check that the phone has free space.';

  @override
  String get couldNotPrint => 'Printing could not be started.';

  @override
  String get analysisEmptyBody =>
      'Mark some sheets to see which questions students missed.';

  @override
  String get scoreDistribution => 'Marks across the class';

  @override
  String get distributionHelp =>
      'Students in each 10% band. Hollow bars are below the pass mark.';

  @override
  String get questions => 'Questions';

  @override
  String get orderByMissed => 'Most missed first';

  @override
  String get orderByNumber => 'In order';

  @override
  String analysisCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'From $n sheets',
      one: 'From 1 sheet',
    );
    return '$_temp0';
  }

  @override
  String questionKey(int n, String answer) {
    return 'Question $n · key $answer';
  }

  @override
  String percentCorrect(int n) {
    return '$n% correct';
  }

  @override
  String get summaryEmptyTitle => 'Not enough sheets yet';

  @override
  String summaryEmptyBody(int n) {
    return 'Mark at least $n sheets and finish the answer key to see how the class did.';
  }

  @override
  String insightOverview(int count, int average, int passed) {
    String _temp0 = intl.Intl.pluralLogic(
      passed,
      locale: localeName,
      other: '$passed students passed',
      one: '1 student passed',
      zero: 'no student passed',
    );
    return '$count sheets are marked. The class average is $average%, and $_temp0.';
  }

  @override
  String insightMiddle(int low, int high) {
    return 'The middle half of the class scored between $low% and $high%.';
  }

  @override
  String insightNearPass(int n, int within) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n students are within $within% of passing.',
      one: '1 student is within $within% of passing.',
    );
    return '$_temp0 A little help could be enough.';
  }

  @override
  String insightSections(
    String best,
    int bestPercent,
    String weakest,
    int weakestPercent,
  ) {
    return '$best went best, with $bestPercent% of answers correct. $weakest went worst, with $weakestPercent%.';
  }

  @override
  String insightHard(int n, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Questions $list were hard: fewer than 40% got each one right.',
      one: 'Question $list was hard: fewer than 40% got it right.',
    );
    return '$_temp0';
  }

  @override
  String insightHardMany(int n, String list) {
    return '$n questions were hard: fewer than 40% got each one right. The hardest were $list.';
  }

  @override
  String insightPopularWrong(
    int question,
    int percent,
    String option,
    String answer,
  ) {
    return 'On question $question, $percent% chose $option, but the key says $answer. Check the key, or go over this question in class.';
  }

  @override
  String insightBlank(int n, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Questions $list were each left blank by at least 3 in 10 students.',
      one: 'Question $list was left blank by at least 3 in 10 students.',
    );
    return '$_temp0';
  }

  @override
  String insightEasy(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n questions were easy: at least 90% got each one right.',
      one: '1 question was easy: at least 90% got it right.',
    );
    return '$_temp0';
  }

  @override
  String get errOneQuestion => 'Enter at least 1 question';

  @override
  String errTooManyQuestions(int n) {
    return 'At most $n questions fit on one A4 page with these settings';
  }

  @override
  String get keyRead => 'Answer key read from the master sheet.';

  @override
  String keyReadUnclear(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Answer key read. $n questions need checking.',
      one: 'Answer key read. 1 question needs checking.',
    );
    return '$_temp0';
  }

  @override
  String get changeLayoutTitle => 'Change the sheet?';

  @override
  String get changeLayoutBody =>
      'Sheets already printed for this exam can no longer be read, and saved results are fitted to the new number of questions.';

  @override
  String get examTitleOptional => 'Exam title (optional)';

  @override
  String get examTitleHint => 'Physics class test 3';

  @override
  String get detailsOptional => 'Details (optional)';

  @override
  String get detailsHint => 'Printed under the title';

  @override
  String get classOptional => 'Class (optional)';

  @override
  String get numberOfQuestions => 'Number of questions';

  @override
  String maxQuestions(int n) {
    return 'Max $n questions with these settings';
  }

  @override
  String get optionsPerQuestion => 'Options per question';

  @override
  String get rollDigits => 'Roll digits';

  @override
  String nDigits(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n digits',
      one: '1 digit',
    );
    return '$_temp0';
  }

  @override
  String get setCodeAtoD => 'Set code (A–D)';

  @override
  String get setCodeHelp => 'One answer key per set';

  @override
  String get nameField => 'Name field';

  @override
  String get dateField => 'Date field';

  @override
  String get preview => 'Preview';

  @override
  String get previewInvalid => 'Correct the settings above to see the sheet.';

  @override
  String get marksPerCorrect => 'Marks per correct';

  @override
  String get errAboveZero => 'Enter a number above 0';

  @override
  String get negativePerWrong => 'Minus per wrong';

  @override
  String get negativeHint => '0.25, or 0 for none';

  @override
  String get errZeroOrMore => 'Enter 0 or more';

  @override
  String get passMark => 'Pass mark (%)';

  @override
  String gradesHelp(String bands) {
    return 'Grades: $bands';
  }

  @override
  String get errPercent => 'Enter 0 to 100';

  @override
  String get sections => 'Sections';

  @override
  String get addSection => 'Add section';

  @override
  String get editSection => 'Edit section';

  @override
  String get removeSection => 'Remove section';

  @override
  String get sectionsHelp =>
      'Every question carries the same marks. Add a section to give a range of questions different marks.';

  @override
  String questionsRange(int from, int to) {
    return 'Questions $from–$to';
  }

  @override
  String sectionLine(int from, int to, String marks) {
    return 'Questions $from–$to, $marks marks each';
  }

  @override
  String errSectionRange(int n) {
    return 'Goes past the last question ($n)';
  }

  @override
  String get fromQuestion => 'From question';

  @override
  String get toQuestion => 'To question';

  @override
  String get keyHelp =>
      'Tap the correct option. Tap more than one to accept several answers. The button at the end cancels a question, so everyone gets its marks.';

  @override
  String get keyUnclear =>
      'The shaded rows were unclear on the master sheet. Please check them.';

  @override
  String get cancelledRow => 'Cancelled, full marks for everyone';

  @override
  String get cancelQuestion => 'Cancel question';

  @override
  String get restoreQuestion => 'Restore question';

  @override
  String get answerSheet => 'Answer sheet';

  @override
  String get marking => 'Marking';

  @override
  String get scanMaster => 'Read a master sheet';

  @override
  String get createExam => 'Create exam';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get printAdvice =>
      'Print on plain white A4 at 100% (“Actual size”), not “Fit to page”. Photocopies work if the four corner squares stay sharp and black.';

  @override
  String get newClass => 'New class';

  @override
  String get renameClass => 'Rename class';

  @override
  String get deleteClass => 'Delete class';

  @override
  String get className => 'Class name';

  @override
  String get classNameHint => 'Class 9, Section A';

  @override
  String get noClassesTitle => 'No classes yet';

  @override
  String get noClassesBody =>
      'Add a class list to see names beside rolls and to find students whose sheet is missing.';

  @override
  String nStudents(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n students',
      one: '1 student',
    );
    return '$_temp0';
  }

  @override
  String deleteClassTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get deleteClassBody =>
      'The student list is removed. Exams and results stay, but show rolls without names from this list.';

  @override
  String get addStudent => 'Add student';

  @override
  String get noStudentsTitle => 'No students yet';

  @override
  String get noStudentsBody =>
      'Import a list from Excel (.xlsx) or CSV with a roll and a name in each row, or add students one by one.';

  @override
  String get noName => 'No name';

  @override
  String get importList => 'Import a list';

  @override
  String get importHelp =>
      'Check that these are the right columns. Students already on the list with the same roll are updated.';

  @override
  String get rollColumn => 'Roll column';

  @override
  String get nameColumn => 'Name column';

  @override
  String columnN(int n) {
    return 'Column $n';
  }

  @override
  String columnSample(int n, String sample) {
    return 'Column $n ($sample)';
  }

  @override
  String andNMore(int n) {
    return 'and $n more';
  }

  @override
  String addNStudents(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Add $n students',
      one: 'Add 1 student',
    );
    return '$_temp0';
  }

  @override
  String importedN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n students imported.',
      one: '1 student imported.',
    );
    return '$_temp0';
  }

  @override
  String get couldNotImport => 'Couldn\'t import the list';

  @override
  String get rosterUnreadable =>
      'This file is not an Excel (.xlsx) or CSV file.';

  @override
  String get rosterOldExcel =>
      'This is an old Excel file (.xls). Open it in Excel or Google Sheets, save it as .xlsx or CSV, and import that.';

  @override
  String get rosterEmpty => 'This file has no rows.';

  @override
  String get rollTaken => 'Already on this list';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Same as the phone';

  @override
  String get lowEndMode => 'Lighter mode for old phones';

  @override
  String get lowEndModeHelp =>
      'Reads sheets faster with less detail, and keeps photos only of sheets waiting to be checked.';

  @override
  String get appLock => 'App lock';

  @override
  String get appLockHelp => 'Ask for a PIN when OMRCheck opens.';

  @override
  String get useBiometric => 'Use fingerprint or face';

  @override
  String get unlockReason => 'Unlock OMRCheck';

  @override
  String get enterPin => 'Enter your PIN to see your exams.';

  @override
  String get unlock => 'Unlock';

  @override
  String get wrongPin => 'That PIN is not right.';

  @override
  String get enterPinToTurnOff => 'Enter your PIN to turn off the lock.';

  @override
  String get turnOff => 'Turn off';

  @override
  String get turnOn => 'Turn on';

  @override
  String choosePin(int min, int max) {
    return 'Choose a PIN of $min to $max digits.';
  }

  @override
  String get repeatPin => 'Type the same PIN again.';

  @override
  String get pinsDiffer => 'The two PINs are different.';

  @override
  String get pin => 'PIN';

  @override
  String get pinWarning =>
      'A forgotten PIN cannot be recovered. Keep a backup of your exams.';

  @override
  String tooManyTries(int n) {
    return 'Too many tries. Wait $n seconds.';
  }

  @override
  String get nothingToBackUp => 'There is nothing to back up yet.';

  @override
  String get couldNotBackUp =>
      'The backup could not be made. Check that the phone has free space.';

  @override
  String get couldNotRestore => 'Couldn\'t restore';

  @override
  String get restoreTitle => 'Restore this backup?';

  @override
  String get restoreAction => 'Restore';

  @override
  String backupContents(int exams, int results, int classes) {
    String _temp0 = intl.Intl.pluralLogic(
      exams,
      locale: localeName,
      other: '$exams exams',
      one: '1 exam',
    );
    String _temp1 = intl.Intl.pluralLogic(
      results,
      locale: localeName,
      other: '$results results',
      one: '1 result',
    );
    String _temp2 = intl.Intl.pluralLogic(
      classes,
      locale: localeName,
      other: '$classes classes',
      one: '1 class',
    );
    return 'It has $_temp0, $_temp1 and $_temp2.';
  }

  @override
  String get restoreChoices =>
      'Add: keeps what is on this phone and updates matching items.\n\nReplace: this phone will have exactly what is in the backup.';

  @override
  String get replaceAllTitle => 'Replace everything on this phone?';

  @override
  String get replaceAllBody =>
      'Exams, classes and results that are not in the backup are removed, along with all saved photos of sheets.';

  @override
  String get restored => 'Backup restored.';

  @override
  String get restoreFailedBody =>
      'Something went wrong. What was on this phone has not changed.';

  @override
  String get backupNotABackup => 'This file is not an OMRCheck backup.';

  @override
  String get backupNewer =>
      'This backup was made by a newer version of OMRCheck. Update the app, then try again.';

  @override
  String get backupDamaged => 'This backup is damaged and could not be read.';

  @override
  String get stepExam => 'Make an exam';

  @override
  String get stepExamBody =>
      'Choose the number of questions, the options, the roll digits and the marks.';

  @override
  String get stepPrint => 'Print the answer sheet';

  @override
  String get stepPrintBody =>
      'Print it on A4 at 100% and give a copy to each student.';

  @override
  String get stepKey => 'Set the answer key';

  @override
  String get stepKeyBody =>
      'Tap the correct answers, or fill in one sheet yourself and read it.';

  @override
  String get stepMark => 'Mark the sheets';

  @override
  String get stepMarkBody =>
      'Photograph each sheet. The page is straightened even if the photo is tilted or upside down.';

  @override
  String get stepCheck => 'Check what is unclear';

  @override
  String get stepCheckBody =>
      'Light marks, erasures and double answers are pointed out. Tap a bubble to correct it.';

  @override
  String get stepExport => 'Share the results';

  @override
  String get stepExportBody =>
      'Export to Excel, CSV or PDF, or print a report card for each student.';

  @override
  String get howReadingWorks => 'How marks are read';

  @override
  String get howReadingWorksBody =>
      'Every bubble is compared with the paper right around it, so shadows do not count as marks. How dark a filled bubble is gets worked out for each sheet, to suit each student’s pen or pencil. Anything doubtful is shown to you and never decided silently.';

  @override
  String get privacy => 'Privacy';

  @override
  String get privacyBody =>
      'Everything happens on this phone. Nothing is uploaded and no account is needed.';

  @override
  String get errPage =>
      'This doesn\'t look like the sheet chosen for this exam. Keep the whole page in the photo, on a darker surface if you can.';

  @override
  String get scanAdvicePage =>
      'Lay the sheet flat in even light, on something darker than the paper. The whole page must be in the photo.';

  @override
  String get fitPage => 'Fit the whole page in the frame.';

  @override
  String get sheetUsed => 'Sheet';

  @override
  String get sheetFromApp => 'Printed from OMRCheck';

  @override
  String get sheetAnother => 'Another printed sheet…';

  @override
  String get printedSheets => 'Other printed sheets';

  @override
  String get printedSheetsHelp => 'Board or school sheets you have set up';

  @override
  String get noPrintedSheets => 'No sheets added';

  @override
  String get noPrintedSheetsBody =>
      'Add a blank board or school sheet once. After that, any exam can use it.';

  @override
  String get addSheet => 'Add a sheet';

  @override
  String get blankSheetAdvice =>
      'Use a blank sheet. Lay it flat in even light, on something darker than the paper.';

  @override
  String get firstPageOnly => 'The first page is used';

  @override
  String get pageCorners => 'Page corners';

  @override
  String get pageCornersHelp => 'Drag each ring to a corner of the page.';

  @override
  String get turnPicture => 'Turn the picture';

  @override
  String get paperSize => 'Paper size';

  @override
  String cornerN(int n) {
    return 'Corner $n';
  }

  @override
  String get placeBubbles => 'Place the bubbles';

  @override
  String get placeHelpStart =>
      'Add each block of bubbles on the sheet: the questions, the roll number and the set code.';

  @override
  String get placeHelpDrag =>
      'Drag the two rings onto the first and the last bubble of the block.';

  @override
  String get placeSnapped => 'Lined up with the printed bubbles.';

  @override
  String get placeNotSnapped =>
      'No printed bubbles found here. Zoom in and move the rings.';

  @override
  String get addBubbles => 'Add bubbles';

  @override
  String get blockQuestions => 'Questions';

  @override
  String get blockQuestionsHelp => 'One column at a time, in order';

  @override
  String get blockRoll => 'Roll number';

  @override
  String blockQuestionsLine(int from, int to) {
    return 'Questions $from–$to';
  }

  @override
  String blockRollLine(int n) {
    return 'Roll number, $n digits';
  }

  @override
  String get questionsInColumn => 'Questions in this column';

  @override
  String errRange(int min, int max) {
    return 'Between $min and $max';
  }

  @override
  String get firstRow => 'Top row';

  @override
  String get firstBubble => 'First bubble';

  @override
  String get lastBubble => 'Last bubble';

  @override
  String get saveSheet => 'Save sheet';

  @override
  String get sheetName => 'Sheet name';

  @override
  String get sheetNameHint => 'Board answer sheet, 60 questions';

  @override
  String get notLinedUpTitle => 'Save without lining up?';

  @override
  String get notLinedUpBody =>
      'Some rings are not on printed bubbles. Marks there may be read wrongly.';

  @override
  String get discardSheetTitle => 'Leave without saving?';

  @override
  String get discardSheetBody => 'The bubbles you placed will be lost.';

  @override
  String get leave => 'Leave';

  @override
  String get welcomeTitle => 'Mark answer sheets with this phone';

  @override
  String get welcomeBody =>
      'Print the sheets, photograph the filled ones, and get every student’s marks. It works without internet.';

  @override
  String get welcomeStep1 => 'Make and print';

  @override
  String get welcomeStep1Body =>
      'Choose the number of questions and print the A4 sheet.';

  @override
  String get welcomeStep2 => 'Mark';

  @override
  String get welcomeStep2Body =>
      'Hold the phone over each sheet. It takes the photo by itself.';

  @override
  String get welcomeStep3 => 'Check and share';

  @override
  String get welcomeStep3Body =>
      'Look at anything unclear, then share the results.';

  @override
  String get trySample => 'Try with a sample sheet';

  @override
  String get startOwn => 'Start with my own exam';

  @override
  String get sampleExamName => 'Practice exam';
}
