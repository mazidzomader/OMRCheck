// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get cancel => 'বাতিল';

  @override
  String get ok => 'ঠিক আছে';

  @override
  String get save => 'সংরক্ষণ';

  @override
  String get done => 'শেষ';

  @override
  String get delete => 'মুছুন';

  @override
  String get remove => 'বাদ দিন';

  @override
  String get add => 'যোগ করুন';

  @override
  String get replace => 'বদলান';

  @override
  String get change => 'পরিবর্তন করুন';

  @override
  String get share => 'শেয়ার';

  @override
  String get print => 'প্রিন্ট';

  @override
  String get none => 'নেই';

  @override
  String get stop => 'থামান';

  @override
  String get stopping => 'থামানো হচ্ছে…';

  @override
  String get name => 'নাম';

  @override
  String get nameOptional => 'নাম (ঐচ্ছিক)';

  @override
  String get roll => 'রোল';

  @override
  String get continueLabel => 'এগিয়ে যান';

  @override
  String nOfTotal(int n, int total) {
    return '$totalটির মধ্যে $n';
  }

  @override
  String listAnd(String items, String last) {
    return '$items ও $last';
  }

  @override
  String get correct => 'সঠিক';

  @override
  String get wrong => 'ভুল';

  @override
  String get blank => 'ফাঁকা';

  @override
  String get cancelled => 'বাতিল';

  @override
  String get noKey => 'উত্তর নেই';

  @override
  String get check => 'দেখুন';

  @override
  String get twoMarks => 'একাধিক দাগ';

  @override
  String get pass => 'পাস';

  @override
  String get fail => 'ফেল';

  @override
  String nCorrect(int n) {
    return '$nটি সঠিক';
  }

  @override
  String nWrong(int n) {
    return '$nটি ভুল';
  }

  @override
  String nBlank(int n) {
    return '$nটি ফাঁকা';
  }

  @override
  String nTwoMarks(int n) {
    return '$nটিতে একাধিক দাগ';
  }

  @override
  String countsLine(int correct, int wrong, int blank) {
    return '$correctটি সঠিক, $wrongটি ভুল, $blankটি ফাঁকা';
  }

  @override
  String get untitledExam => 'নামহীন পরীক্ষা';

  @override
  String get noRoll => 'রোল নেই';

  @override
  String rollLabel(String roll) {
    return 'রোল $roll';
  }

  @override
  String setLabel(String letter) {
    return 'সেট $letter';
  }

  @override
  String get setCode => 'সেট কোড';

  @override
  String get setNotRead => 'পড়া যায়নি';

  @override
  String get errImage => 'ছবিটি খোলা যায়নি। আবার ছবি তুলে দেখুন।';

  @override
  String get errMarkers =>
      'চার কোণার কালো ঘর পাওয়া যায়নি। পুরো শিটটি ছবির মধ্যে রাখুন এবং গাঢ় ছায়া এড়িয়ে চলুন।';

  @override
  String get errBlurry =>
      'ছবিটি ঝাপসা। ফোন স্থির রেখে ফোকাস হতে দিন, তারপর আবার তুলুন।';

  @override
  String get errGlare =>
      'শিটে আলো প্রতিফলিত হচ্ছে। শিটটি একটু কাত করুন বা বাতি থেকে সরে গিয়ে আবার তুলুন।';

  @override
  String get errSheetSettings => 'শিটের সেটিংস সঠিক নয়।';

  @override
  String get couldNotRead => 'শিট পড়া যায়নি';

  @override
  String get retake => 'আবার তুলুন';

  @override
  String get couldNotOpenCamera => 'ক্যামেরা খোলা যায়নি।';

  @override
  String get couldNotOpenPhotos => 'ছবি খোলা যায়নি।';

  @override
  String get couldNotOpenFile => 'ফাইলটি খোলা যায়নি।';

  @override
  String get pdfBroken =>
      'PDF-টি খোলা যায়নি। এটি নষ্ট বা পাসওয়ার্ড দেওয়া হতে পারে।';

  @override
  String nNotRead(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalটির মধ্যে $nটি পড়া যায়নি',
      one: 'শিটটি পড়া যায়নি',
    );
    return '$_temp0';
  }

  @override
  String pageN(int n) {
    return 'পৃষ্ঠা $n';
  }

  @override
  String photoN(int n) {
    return 'ছবি $n';
  }

  @override
  String get markSheets => 'শিট দেখুন';

  @override
  String get scanAdvice =>
      'সমান আলোতে শিটটি সমতল করে রাখুন। চার কোণার কালো ঘর ছবিতে থাকতে হবে। শিট ঘোরানো থাকলেও সমস্যা নেই।';

  @override
  String get checkEachSheet => 'সংরক্ষণের আগে প্রতিটি শিট দেখব';

  @override
  String get checkEachOn => 'প্রতিটি শিট দেখে আপনি নিজে সংরক্ষণ করবেন।';

  @override
  String get checkEachOff =>
      'স্পষ্ট শিট সঙ্গে সঙ্গে সংরক্ষণ হয়। সন্দেহজনকগুলো আপনার দেখার জন্য থাকে।';

  @override
  String get sourceCamera => 'ক্যামেরা ব্যবহার করুন';

  @override
  String get sourcePhotos => 'ছবি বাছুন';

  @override
  String get sourcePhoto => 'একটি ছবি বাছুন';

  @override
  String get sourcePdf => 'PDF আনুন';

  @override
  String get onePagePerStudent => 'প্রতি শিক্ষার্থীর এক পৃষ্ঠা';

  @override
  String get readingSheet => 'শিট পড়া হচ্ছে…';

  @override
  String get readingPdf => 'PDF পড়া হচ্ছে…';

  @override
  String get takingPhoto => 'ছবি তোলা হচ্ছে…';

  @override
  String get fitCorners => 'চার কোণার কালো ঘর ফ্রেমের মধ্যে আনুন।';

  @override
  String get holdSteady => 'স্থির রাখুন।';

  @override
  String get nextSheet => 'পরের শিটটি রাখুন।';

  @override
  String get takePhotoNow => 'এখনই ছবি তুলুন';

  @override
  String get cameraFailed =>
      'ক্যামেরা চালু করা যায়নি। OMRCheck-এর ক্যামেরা ব্যবহারের অনুমতি আছে কি না দেখুন।';

  @override
  String get usePhoneCamera => 'ফোনের ক্যামেরা অ্যাপ ব্যবহার করুন';

  @override
  String nMarked(int n) {
    return '$nটি দেখা হয়েছে';
  }

  @override
  String nToCheck(int n) {
    return '$nটি যাচাই বাকি';
  }

  @override
  String get sameSheetAgain => 'আগের শিটটিই আছে। নতুন কিছু যোগ হয়নি।';

  @override
  String batchToCheck(String who) {
    return '$who: যাচাইয়ের জন্য রাখা হলো';
  }

  @override
  String batchSaved(String who, String score) {
    return '$who: $score';
  }

  @override
  String get checkAndSave => 'দেখে সংরক্ষণ করুন';

  @override
  String get saveAndNext => 'সংরক্ষণ করে পরেরটি';

  @override
  String get sheet => 'শিট';

  @override
  String get answers => 'উত্তর';

  @override
  String nNeedChecking(int n) {
    return '$nটি দাগ যাচাই করা দরকার। বদলাতে বৃত্তে চাপুন।';
  }

  @override
  String get rollIncomplete => 'রোল অসম্পূর্ণ';

  @override
  String get rollIncompleteBody =>
      'কিছু অঙ্ক পড়া যায়নি। রোল লিখুন বা বৃত্তে চাপুন, অথবা এভাবেই সংরক্ষণ করুন।';

  @override
  String get saveAnyway => 'তবুও সংরক্ষণ';

  @override
  String get chooseSetBody =>
      'এই শিটের সেট (A–D) বেছে দিন, যাতে সঠিক উত্তরমালা ব্যবহার হয়।';

  @override
  String duplicateTitle(String roll) {
    return 'রোল $roll আগেই দেখা হয়েছে';
  }

  @override
  String get duplicateBody => 'আগের ফলের বদলে এই শিটটি রাখবেন?';

  @override
  String get duplicateEditBody =>
      'এই পরীক্ষার আরেকটি শিটে এই রোল আছে। আগে সেটি বদলান বা মুছুন।';

  @override
  String savedResult(String who, String score) {
    return '$who সংরক্ষিত: $score';
  }

  @override
  String get deleteSheet => 'শিট মুছুন';

  @override
  String get deleteSheetTitle => 'এই শিটটি মুছবেন?';

  @override
  String get deleteSheetBody =>
      'যেসব পরীক্ষায় এই শিট আছে সেগুলো আগের মতোই চলবে।';

  @override
  String get discardTitle => 'সংরক্ষণ না করে বের হবেন?';

  @override
  String get discardBody => 'শিটটি এখনও সংরক্ষণ হয়নি।';

  @override
  String get discardChangesBody => 'এই শিটে আপনার পরিবর্তন সংরক্ষণ হয়নি।';

  @override
  String get discard => 'বের হন';

  @override
  String rollNotInClass(String roll, String name) {
    return '$name-এর তালিকায় রোল $roll নেই।';
  }

  @override
  String get noPhotoTitle => 'এই শিটের ছবি নেই';

  @override
  String get noPhotoBody =>
      'ব্যাকআপে ছবি থাকে না, আর পুরোনো ফোনের সেটিংয়ে যাচাই করা শিটের ছবি রাখা হয় না। উত্তর ট্যাব বা মূল কাগজ দেখুন।';

  @override
  String get reasonRoll => 'রোল পড়া যায়নি';

  @override
  String get reasonSet => 'সেট কোড পড়া যায়নি';

  @override
  String get reasonAnswers => 'অস্পষ্ট দাগ';

  @override
  String get reasonDuplicate => 'এই রোল আগেই দেখা হয়েছে';

  @override
  String get reasonNotInClass => 'শ্রেণির তালিকায় রোল নেই';

  @override
  String get sheetsToCheck => 'যাচাইয়ের শিট';

  @override
  String nSheetsToCheck(int n) {
    return '$nটি শিট যাচাই করা দরকার';
  }

  @override
  String checkNSheets(int n) {
    return '$nটি শিট যাচাই করুন';
  }

  @override
  String get notCountedYet => 'যাচাই না করা পর্যন্ত ফলাফলে ধরা হবে না।';

  @override
  String get queueEmptyTitle => 'যাচাইয়ের কিছু বাকি নেই';

  @override
  String get queueEmptyBody => 'সব শিট ফলাফলে ধরা হয়েছে।';

  @override
  String get reportCard => 'ফলাফল পত্র';

  @override
  String get reportCards => 'ফলাফল পত্র';

  @override
  String get editStudent => 'শিক্ষার্থীর তথ্য বদলান';

  @override
  String get deleteResult => 'ফল মুছুন';

  @override
  String get deleteResultTitle => 'এই ফলটি মুছবেন?';

  @override
  String get editedByTeacher => 'হাতে সংশোধিত';

  @override
  String get exams => 'পরীক্ষা';

  @override
  String get classes => 'শ্রেণি';

  @override
  String get settings => 'সেটিংস';

  @override
  String get backUp => 'ব্যাকআপ রাখুন';

  @override
  String get restore => 'ব্যাকআপ ফিরিয়ে আনুন';

  @override
  String get howItWorks => 'যেভাবে কাজ করে';

  @override
  String get newExam => 'নতুন পরীক্ষা';

  @override
  String get noExamsTitle => 'এখনও কোনো পরীক্ষা নেই';

  @override
  String get noExamsBody =>
      'একটি পরীক্ষা তৈরি করে উত্তরপত্র প্রিন্ট করুন, তারপর এই ফোন দিয়েই দেখুন।';

  @override
  String keyProgress(int n, int total) {
    return 'উত্তরমালা: $totalটির মধ্যে $nটি দেওয়া';
  }

  @override
  String nQuestions(int n) {
    return '$nটি প্রশ্ন';
  }

  @override
  String averageShort(String score) {
    return 'গড় $score';
  }

  @override
  String get keyIncompleteTitle => 'উত্তরমালা শেষ হয়নি';

  @override
  String keyIncompleteBody(int n) {
    return '$nটি প্রশ্নের উত্তর দেওয়া নেই, তাই নম্বর হবে না। পরে উত্তরমালা শেষ করলে সংরক্ষিত শিটের নম্বর নিজে থেকেই ঠিক হবে।';
  }

  @override
  String get markAnyway => 'তবুও দেখুন';

  @override
  String get finishKey => 'উত্তরমালা শেষ করুন';

  @override
  String get finishKeyHelp =>
      'উত্তরমালা শেষ করতে বা মাস্টার শিট থেকে নিতে চাপুন।';

  @override
  String get keysIncomplete => 'কিছু সেটের উত্তরমালা অসম্পূর্ণ';

  @override
  String deleteExamTitle(String name) {
    return '“$name” মুছবেন?';
  }

  @override
  String get deleteExamBody =>
      'পরীক্ষা, উত্তরমালা ও সব ফলাফল এই ফোন থেকে মুছে যাবে।';

  @override
  String get examSettings => 'পরীক্ষার সেটিংস';

  @override
  String get questionAnalysis => 'প্রশ্ন বিশ্লেষণ';

  @override
  String get classSummaryInWords => 'কথায় শ্রেণির ফলাফল';

  @override
  String get deleteExam => 'পরীক্ষা মুছুন';

  @override
  String get figureMarked => 'দেখা হয়েছে';

  @override
  String get average => 'গড়';

  @override
  String get highest => 'সর্বোচ্চ';

  @override
  String get lowest => 'সর্বনিম্ন';

  @override
  String get passRate => 'পাস';

  @override
  String get answerKey => 'উত্তরমালা';

  @override
  String get printSheets => 'উত্তরপত্র প্রিন্ট';

  @override
  String get export => 'এক্সপোর্ট';

  @override
  String get results => 'ফলাফল';

  @override
  String get sort => 'সাজান';

  @override
  String get sortRoll => 'রোল অনুযায়ী';

  @override
  String get sortScore => 'বেশি নম্বর আগে';

  @override
  String get sortRecent => 'শেষে দেখা আগে';

  @override
  String get searchResults => 'রোল বা নাম';

  @override
  String get noSheetsTitle => 'এখনও কোনো শিট দেখা হয়নি';

  @override
  String get noSheetsBody =>
      'উত্তরপত্র প্রিন্ট করুন, তারপর পূরণ করা শিট ক্যামেরা, ছবি বা PDF দিয়ে দেখুন।';

  @override
  String nMissing(int n) {
    return '$n জন শিক্ষার্থীর শিট নেই';
  }

  @override
  String missingHelp(String name) {
    return '$name-এর তালিকায় আছে, কিন্তু শিট দেখা হয়নি।';
  }

  @override
  String get missingStudents => 'অনুপস্থিত শিক্ষার্থী';

  @override
  String missingOf(int n, int total, String name) {
    return '$name-এর $total জনের মধ্যে $n জনের শিট দেখা হয়নি।';
  }

  @override
  String get checkSheetsFirst => 'আগে বাকি শিটগুলো যাচাই করুন।';

  @override
  String get markSheetsFirst => 'আগে কিছু শিট দেখুন।';

  @override
  String exportLeavesOut(int n) {
    return '$nটি শিট যাচাই বাকি, তাই এগুলো বাদ থাকবে।';
  }

  @override
  String get exportExcelHelp => 'ফলাফল ও প্রশ্ন বিশ্লেষণ';

  @override
  String get exportCsvHelp => 'অন্য প্রোগ্রামের জন্য সাধারণ টেবিল';

  @override
  String get exportPdfHelp => 'প্রিন্টের জন্য ফলাফলের তালিকা';

  @override
  String get reportCardsHelp => 'প্রতি শিক্ষার্থীর এক পৃষ্ঠার PDF';

  @override
  String get couldNotExport =>
      'ফাইল তৈরি করা যায়নি। ফোনে জায়গা আছে কি না দেখুন।';

  @override
  String get couldNotPrint => 'প্রিন্ট শুরু করা যায়নি।';

  @override
  String get analysisEmptyBody =>
      'শিক্ষার্থীরা কোন প্রশ্ন ভুল করেছে দেখতে কিছু শিট দেখুন।';

  @override
  String get scoreDistribution => 'শ্রেণিতে নম্বরের বিন্যাস';

  @override
  String get distributionHelp =>
      'প্রতি ১০% ধাপে শিক্ষার্থীর সংখ্যা। ফাঁকা দণ্ড পাস নম্বরের নিচে।';

  @override
  String get questions => 'প্রশ্ন';

  @override
  String get orderByMissed => 'বেশি ভুল আগে';

  @override
  String get orderByNumber => 'ক্রম অনুযায়ী';

  @override
  String analysisCount(int n) {
    return '$nটি শিট থেকে';
  }

  @override
  String questionKey(int n, String answer) {
    return 'প্রশ্ন $n · উত্তর $answer';
  }

  @override
  String percentCorrect(int n) {
    return '$n% সঠিক';
  }

  @override
  String get summaryEmptyTitle => 'এখনও যথেষ্ট শিট হয়নি';

  @override
  String summaryEmptyBody(int n) {
    return 'শ্রেণির ফল দেখতে কমপক্ষে $nটি শিট দেখুন এবং উত্তরমালা শেষ করুন।';
  }

  @override
  String insightOverview(int count, int average, int passed) {
    String _temp0 = intl.Intl.pluralLogic(
      passed,
      locale: localeName,
      other: '$passed জন পাস করেছে',
      zero: 'কেউ পাস করেনি',
    );
    return '$countটি শিট দেখা হয়েছে। শ্রেণির গড় $average%, আর $_temp0।';
  }

  @override
  String insightMiddle(int low, int high) {
    return 'শ্রেণির মাঝের অর্ধেক শিক্ষার্থী $low% থেকে $high% পেয়েছে।';
  }

  @override
  String insightNearPass(int n, int within) {
    return '$n জন শিক্ষার্থী পাস নম্বর থেকে $within%-এর মধ্যে আছে। একটু সাহায্যই যথেষ্ট হতে পারে।';
  }

  @override
  String insightSections(
    String best,
    int bestPercent,
    String weakest,
    int weakestPercent,
  ) {
    return '$best অংশে সবচেয়ে ভালো হয়েছে, $bestPercent% উত্তর সঠিক। $weakest অংশে সবচেয়ে খারাপ, $weakestPercent%।';
  }

  @override
  String insightHard(int n, String list) {
    return 'প্রশ্ন $list কঠিন ছিল: ৪০%-এর কম শিক্ষার্থী সঠিক উত্তর দিয়েছে।';
  }

  @override
  String insightHardMany(int n, String list) {
    return '$nটি প্রশ্ন কঠিন ছিল: ৪০%-এর কম শিক্ষার্থী সঠিক উত্তর দিয়েছে। সবচেয়ে কঠিন ছিল প্রশ্ন $list।';
  }

  @override
  String insightPopularWrong(
    int question,
    int percent,
    String option,
    String answer,
  ) {
    return 'প্রশ্ন $question-এ $percent% শিক্ষার্থী $option বেছেছে, কিন্তু উত্তরমালায় আছে $answer। উত্তরমালা মিলিয়ে দেখুন, অথবা ক্লাসে প্রশ্নটি আলোচনা করুন।';
  }

  @override
  String insightBlank(int n, String list) {
    return 'প্রশ্ন $list প্রতি ১০ জনে অন্তত ৩ জন ফাঁকা রেখেছে।';
  }

  @override
  String insightEasy(int n) {
    return '$nটি প্রশ্ন সহজ ছিল: কমপক্ষে ৯০% শিক্ষার্থী সঠিক উত্তর দিয়েছে।';
  }

  @override
  String get errOneQuestion => 'কমপক্ষে ১টি প্রশ্ন দিন';

  @override
  String errTooManyQuestions(int n) {
    return 'এই সেটিংসে এক A4 পৃষ্ঠায় সর্বোচ্চ $nটি প্রশ্ন ধরে';
  }

  @override
  String get keyRead => 'মাস্টার শিট থেকে উত্তরমালা নেওয়া হয়েছে।';

  @override
  String keyReadUnclear(int n) {
    return 'উত্তরমালা নেওয়া হয়েছে। $nটি প্রশ্ন যাচাই করা দরকার।';
  }

  @override
  String get changeLayoutTitle => 'শিট বদলাবেন?';

  @override
  String get changeLayoutBody =>
      'এই পরীক্ষার আগে প্রিন্ট করা শিট আর পড়া যাবে না, আর সংরক্ষিত ফল নতুন প্রশ্নসংখ্যায় মিলিয়ে নেওয়া হবে।';

  @override
  String get examTitleOptional => 'পরীক্ষার নাম (ঐচ্ছিক)';

  @override
  String get examTitleHint => 'পদার্থবিজ্ঞান ক্লাস টেস্ট ৩';

  @override
  String get detailsOptional => 'বিবরণ (ঐচ্ছিক)';

  @override
  String get detailsHint => 'নামের নিচে প্রিন্ট হবে';

  @override
  String get classOptional => 'শ্রেণি (ঐচ্ছিক)';

  @override
  String get numberOfQuestions => 'প্রশ্নসংখ্যা';

  @override
  String maxQuestions(int n) {
    return 'এই সেটিংসে সর্বোচ্চ $nটি প্রশ্ন';
  }

  @override
  String get optionsPerQuestion => 'প্রতি প্রশ্নে বিকল্প';

  @override
  String get rollDigits => 'রোলের অঙ্ক';

  @override
  String nDigits(int n) {
    return '$n অঙ্ক';
  }

  @override
  String get setCodeAtoD => 'সেট কোড (A–D)';

  @override
  String get setCodeHelp => 'প্রতি সেটের আলাদা উত্তরমালা';

  @override
  String get nameField => 'নামের ঘর';

  @override
  String get dateField => 'তারিখের ঘর';

  @override
  String get preview => 'প্রিভিউ';

  @override
  String get previewInvalid => 'শিট দেখতে উপরের সেটিংস ঠিক করুন।';

  @override
  String get marksPerCorrect => 'প্রতি সঠিকে নম্বর';

  @override
  String get errAboveZero => '০-এর বেশি সংখ্যা দিন';

  @override
  String get negativePerWrong => 'প্রতি ভুলে কাটা';

  @override
  String get negativeHint => 'যেমন 0.25, না কাটলে 0';

  @override
  String get errZeroOrMore => '০ বা তার বেশি দিন';

  @override
  String get passMark => 'পাস নম্বর (%)';

  @override
  String gradesHelp(String bands) {
    return 'গ্রেড: $bands';
  }

  @override
  String get errPercent => '০ থেকে ১০০ দিন';

  @override
  String get sections => 'অংশ';

  @override
  String get addSection => 'অংশ যোগ করুন';

  @override
  String get editSection => 'অংশ বদলান';

  @override
  String get removeSection => 'অংশ বাদ দিন';

  @override
  String get sectionsHelp =>
      'সব প্রশ্নের নম্বর সমান। কিছু প্রশ্নে আলাদা নম্বর দিতে একটি অংশ যোগ করুন।';

  @override
  String questionsRange(int from, int to) {
    return 'প্রশ্ন $from–$to';
  }

  @override
  String sectionLine(int from, int to, String marks) {
    return 'প্রশ্ন $from–$to, প্রতিটি $marks নম্বর';
  }

  @override
  String errSectionRange(int n) {
    return 'শেষ প্রশ্ন ($n) ছাড়িয়ে গেছে';
  }

  @override
  String get fromQuestion => 'প্রশ্ন থেকে';

  @override
  String get toQuestion => 'প্রশ্ন পর্যন্ত';

  @override
  String get keyHelp =>
      'সঠিক বিকল্পে চাপুন। একাধিক উত্তর গ্রহণ করতে একাধিক বিকল্পে চাপুন। শেষের বোতামে প্রশ্ন বাতিল হয়, তখন সবাই নম্বর পায়।';

  @override
  String get keyUnclear =>
      'ছায়া দেওয়া সারিগুলো মাস্টার শিটে অস্পষ্ট ছিল। দয়া করে মিলিয়ে নিন।';

  @override
  String get cancelledRow => 'বাতিল, সবাই পূর্ণ নম্বর পাবে';

  @override
  String get cancelQuestion => 'প্রশ্ন বাতিল করুন';

  @override
  String get restoreQuestion => 'প্রশ্ন ফিরিয়ে আনুন';

  @override
  String get answerSheet => 'উত্তরপত্র';

  @override
  String get marking => 'নম্বর দেওয়া';

  @override
  String get scanMaster => 'মাস্টার শিট পড়ুন';

  @override
  String get createExam => 'পরীক্ষা তৈরি করুন';

  @override
  String get saveChanges => 'পরিবর্তন সংরক্ষণ';

  @override
  String get printAdvice =>
      'সাদা A4 কাগজে ১০০% (“Actual size”) মাপে প্রিন্ট করুন, “Fit to page” নয়। চার কোণার ঘর স্পষ্ট ও কালো থাকলে ফটোকপিও চলবে।';

  @override
  String get newClass => 'নতুন শ্রেণি';

  @override
  String get renameClass => 'শ্রেণির নাম বদলান';

  @override
  String get deleteClass => 'শ্রেণি মুছুন';

  @override
  String get className => 'শ্রেণির নাম';

  @override
  String get classNameHint => 'নবম শ্রেণি, ক শাখা';

  @override
  String get noClassesTitle => 'এখনও কোনো শ্রেণি নেই';

  @override
  String get noClassesBody =>
      'শ্রেণির তালিকা যোগ করলে রোলের পাশে নাম দেখা যাবে এবং কার শিট নেই বোঝা যাবে।';

  @override
  String nStudents(int n) {
    return '$n জন শিক্ষার্থী';
  }

  @override
  String deleteClassTitle(String name) {
    return '“$name” মুছবেন?';
  }

  @override
  String get deleteClassBody =>
      'শিক্ষার্থীর তালিকা মুছে যাবে। পরীক্ষা ও ফলাফল থাকবে, তবে এই তালিকার নাম দেখা যাবে না।';

  @override
  String get addStudent => 'শিক্ষার্থী যোগ করুন';

  @override
  String get noStudentsTitle => 'এখনও কোনো শিক্ষার্থী নেই';

  @override
  String get noStudentsBody =>
      'প্রতি সারিতে রোল ও নাম আছে এমন Excel (.xlsx) বা CSV তালিকা আনুন, অথবা একজন করে যোগ করুন।';

  @override
  String get noName => 'নাম নেই';

  @override
  String get importList => 'তালিকা আনুন';

  @override
  String get importHelp =>
      'কলামগুলো ঠিক আছে কি না দেখুন। একই রোলের শিক্ষার্থী আগে থেকে থাকলে তার তথ্য বদলে যাবে।';

  @override
  String get rollColumn => 'রোলের কলাম';

  @override
  String get nameColumn => 'নামের কলাম';

  @override
  String columnN(int n) {
    return 'কলাম $n';
  }

  @override
  String columnSample(int n, String sample) {
    return 'কলাম $n ($sample)';
  }

  @override
  String andNMore(int n) {
    return 'এবং আরও $n জন';
  }

  @override
  String addNStudents(int n) {
    return '$n জন শিক্ষার্থী যোগ করুন';
  }

  @override
  String importedN(int n) {
    return '$n জন শিক্ষার্থী আনা হয়েছে।';
  }

  @override
  String get couldNotImport => 'তালিকা আনা যায়নি';

  @override
  String get rosterUnreadable => 'ফাইলটি Excel (.xlsx) বা CSV নয়।';

  @override
  String get rosterOldExcel =>
      'এটি পুরোনো Excel ফাইল (.xls)। Excel বা Google Sheets-এ খুলে .xlsx বা CSV হিসেবে সংরক্ষণ করে সেটি আনুন।';

  @override
  String get rosterEmpty => 'ফাইলে কোনো সারি নেই।';

  @override
  String get rollTaken => 'এই তালিকায় আগেই আছে';

  @override
  String get language => 'ভাষা';

  @override
  String get languageSystem => 'ফোনের মতো';

  @override
  String get lowEndMode => 'পুরোনো ফোনের জন্য হালকা মোড';

  @override
  String get lowEndModeHelp =>
      'কম খুঁটিনাটিতে শিট দ্রুত পড়ে, আর শুধু যাচাই বাকি শিটের ছবি রাখে।';

  @override
  String get appLock => 'অ্যাপ লক';

  @override
  String get appLockHelp => 'OMRCheck খুললে পিন চাইবে।';

  @override
  String get useBiometric => 'আঙুলের ছাপ বা মুখ ব্যবহার করুন';

  @override
  String get unlockReason => 'OMRCheck খুলুন';

  @override
  String get enterPin => 'পরীক্ষা দেখতে পিন দিন।';

  @override
  String get unlock => 'খুলুন';

  @override
  String get wrongPin => 'পিনটি সঠিক নয়।';

  @override
  String get enterPinToTurnOff => 'লক বন্ধ করতে পিন দিন।';

  @override
  String get turnOff => 'বন্ধ করুন';

  @override
  String get turnOn => 'চালু করুন';

  @override
  String choosePin(int min, int max) {
    return '$min থেকে $max অঙ্কের একটি পিন বেছে নিন।';
  }

  @override
  String get repeatPin => 'একই পিন আবার লিখুন।';

  @override
  String get pinsDiffer => 'পিন দুটি মেলেনি।';

  @override
  String get pin => 'পিন';

  @override
  String get pinWarning =>
      'পিন ভুলে গেলে ফেরত পাওয়া যায় না। পরীক্ষার ব্যাকআপ রাখুন।';

  @override
  String tooManyTries(int n) {
    return 'অনেকবার ভুল হয়েছে। $n সেকেন্ড অপেক্ষা করুন।';
  }

  @override
  String get nothingToBackUp => 'ব্যাকআপ রাখার মতো কিছু নেই।';

  @override
  String get couldNotBackUp =>
      'ব্যাকআপ তৈরি করা যায়নি। ফোনে জায়গা আছে কি না দেখুন।';

  @override
  String get couldNotRestore => 'ফিরিয়ে আনা যায়নি';

  @override
  String get restoreTitle => 'এই ব্যাকআপ ফিরিয়ে আনবেন?';

  @override
  String get restoreAction => 'ফিরিয়ে আনুন';

  @override
  String backupContents(int exams, int results, int classes) {
    return 'এতে আছে $examsটি পরীক্ষা, $resultsটি ফল ও $classesটি শ্রেণি।';
  }

  @override
  String get restoreChoices =>
      'যোগ করুন: এই ফোনের সব থাকবে, মিলে যাওয়া তথ্য হালনাগাদ হবে।\n\nবদলান: ফোনে শুধু ব্যাকআপের তথ্যই থাকবে।';

  @override
  String get replaceAllTitle => 'এই ফোনের সবকিছু বদলে ফেলবেন?';

  @override
  String get replaceAllBody =>
      'ব্যাকআপে নেই এমন পরীক্ষা, শ্রেণি ও ফল মুছে যাবে, সঙ্গে শিটের সব ছবিও।';

  @override
  String get restored => 'ব্যাকআপ ফিরিয়ে আনা হয়েছে।';

  @override
  String get restoreFailedBody => 'কোনো সমস্যা হয়েছে। এই ফোনের তথ্য বদলায়নি।';

  @override
  String get backupNotABackup => 'ফাইলটি OMRCheck-এর ব্যাকআপ নয়।';

  @override
  String get backupNewer =>
      'ব্যাকআপটি OMRCheck-এর নতুন সংস্করণে তৈরি। অ্যাপ আপডেট করে আবার চেষ্টা করুন।';

  @override
  String get backupDamaged => 'ব্যাকআপটি নষ্ট, পড়া যায়নি।';

  @override
  String get stepExam => 'পরীক্ষা তৈরি করুন';

  @override
  String get stepExamBody =>
      'প্রশ্নসংখ্যা, বিকল্প, রোলের অঙ্ক ও নম্বর ঠিক করুন।';

  @override
  String get stepPrint => 'উত্তরপত্র প্রিন্ট করুন';

  @override
  String get stepPrintBody =>
      'A4 কাগজে ১০০% মাপে প্রিন্ট করে প্রত্যেক শিক্ষার্থীকে দিন।';

  @override
  String get stepKey => 'উত্তরমালা দিন';

  @override
  String get stepKeyBody =>
      'সঠিক উত্তরে চাপুন, অথবা নিজে একটি শিট পূরণ করে সেটি পড়ান।';

  @override
  String get stepMark => 'শিট দেখুন';

  @override
  String get stepMarkBody =>
      'প্রতিটি শিটের ছবি তুলুন। ছবি বাঁকা বা উল্টো হলেও পৃষ্ঠা সোজা করে নেওয়া হয়।';

  @override
  String get stepCheck => 'অস্পষ্টগুলো যাচাই করুন';

  @override
  String get stepCheckBody =>
      'হালকা দাগ, মোছা দাগ ও একাধিক উত্তর দেখিয়ে দেওয়া হয়। ঠিক করতে বৃত্তে চাপুন।';

  @override
  String get stepExport => 'ফলাফল শেয়ার করুন';

  @override
  String get stepExportBody =>
      'Excel, CSV বা PDF-এ নিন, অথবা প্রত্যেকের ফলাফল পত্র প্রিন্ট করুন।';

  @override
  String get howReadingWorks => 'যেভাবে দাগ পড়া হয়';

  @override
  String get howReadingWorksBody =>
      'প্রতিটি বৃত্ত তার চারপাশের কাগজের সঙ্গে মেলানো হয়, তাই ছায়াকে দাগ ধরা হয় না। কতটা গাঢ় হলে বৃত্ত পূরণ ধরা হবে তা প্রতিটি শিটের কলম বা পেন্সিল অনুযায়ী ঠিক হয়। সন্দেহজনক কিছু থাকলে আপনাকে দেখানো হয়, চুপচাপ ঠিক করা হয় না।';

  @override
  String get privacy => 'গোপনীয়তা';

  @override
  String get privacyBody =>
      'সবকিছু এই ফোনেই হয়। কিছু আপলোড হয় না, কোনো অ্যাকাউন্টও লাগে না।';

  @override
  String get errPage =>
      'এটি এই পরীক্ষার জন্য বাছাই করা শিটের মতো নয়। পুরো পৃষ্ঠাটি ছবির মধ্যে রাখুন, সম্ভব হলে গাঢ় কিছুর ওপর।';

  @override
  String get scanAdvicePage =>
      'সমান আলোতে শিটটি কাগজের চেয়ে গাঢ় কিছুর ওপর সমতল করে রাখুন। পুরো পৃষ্ঠাটি ছবিতে থাকতে হবে।';

  @override
  String get fitPage => 'পুরো পৃষ্ঠাটি ফ্রেমের মধ্যে আনুন।';

  @override
  String get sheetUsed => 'শিট';

  @override
  String get sheetFromApp => 'OMRCheck থেকে প্রিন্ট করা';

  @override
  String get sheetAnother => 'অন্য ছাপা শিট…';

  @override
  String get printedSheets => 'অন্য ছাপা শিট';

  @override
  String get printedSheetsHelp => 'বোর্ড বা স্কুলের যেসব শিট আপনি যোগ করেছেন';

  @override
  String get noPrintedSheets => 'কোনো শিট যোগ করা হয়নি';

  @override
  String get noPrintedSheetsBody =>
      'বোর্ড বা স্কুলের একটি ফাঁকা শিট একবার যোগ করুন। এরপর যেকোনো পরীক্ষায় তা ব্যবহার করা যাবে।';

  @override
  String get addSheet => 'শিট যোগ করুন';

  @override
  String get blankSheetAdvice =>
      'একটি ফাঁকা শিট নিন। সমান আলোতে কাগজের চেয়ে গাঢ় কিছুর ওপর সমতল করে রাখুন।';

  @override
  String get firstPageOnly => 'প্রথম পৃষ্ঠা নেওয়া হবে';

  @override
  String get pageCorners => 'পৃষ্ঠার কোণা';

  @override
  String get pageCornersHelp => 'প্রতিটি রিং টেনে পৃষ্ঠার কোণায় বসান।';

  @override
  String get turnPicture => 'ছবি ঘোরান';

  @override
  String get paperSize => 'কাগজের মাপ';

  @override
  String cornerN(int n) {
    return 'কোণা $n';
  }

  @override
  String get placeBubbles => 'বৃত্ত বসান';

  @override
  String get placeHelpStart =>
      'শিটের প্রতিটি অংশ যোগ করুন: প্রশ্ন, রোল নম্বর ও সেট কোড।';

  @override
  String get placeHelpDrag =>
      'রিং দুটি টেনে এই অংশের প্রথম ও শেষ বৃত্তের ওপর বসান।';

  @override
  String get placeSnapped => 'ছাপা বৃত্তের সঙ্গে মিলেছে।';

  @override
  String get placeNotSnapped =>
      'এখানে ছাপা বৃত্ত পাওয়া যায়নি। বড় করে দেখে রিং সরান।';

  @override
  String get addBubbles => 'বৃত্ত যোগ করুন';

  @override
  String get blockQuestions => 'প্রশ্ন';

  @override
  String get blockQuestionsHelp => 'একবারে একটি কলাম, ক্রম অনুযায়ী';

  @override
  String get blockRoll => 'রোল নম্বর';

  @override
  String blockQuestionsLine(int from, int to) {
    return 'প্রশ্ন $from–$to';
  }

  @override
  String blockRollLine(int n) {
    return 'রোল নম্বর, $n অঙ্ক';
  }

  @override
  String get questionsInColumn => 'এই কলামে প্রশ্ন';

  @override
  String errRange(int min, int max) {
    return '$min থেকে $max-এর মধ্যে';
  }

  @override
  String get firstRow => 'ওপরের সারি';

  @override
  String get firstBubble => 'প্রথম বৃত্ত';

  @override
  String get lastBubble => 'শেষ বৃত্ত';

  @override
  String get saveSheet => 'শিট সংরক্ষণ';

  @override
  String get sheetName => 'শিটের নাম';

  @override
  String get sheetNameHint => 'বোর্ডের উত্তরপত্র, ৬০ প্রশ্ন';

  @override
  String get notLinedUpTitle => 'না মিলিয়েই সংরক্ষণ করবেন?';

  @override
  String get notLinedUpBody =>
      'কিছু রিং ছাপা বৃত্তের ওপর নেই। সেখানকার দাগ ভুল পড়া হতে পারে।';

  @override
  String get discardSheetTitle => 'সংরক্ষণ না করে চলে যাবেন?';

  @override
  String get discardSheetBody => 'বসানো বৃত্তগুলো হারিয়ে যাবে।';

  @override
  String get leave => 'চলে যান';

  @override
  String get welcomeTitle => 'এই ফোন দিয়েই উত্তরপত্র দেখুন';

  @override
  String get welcomeBody =>
      'শিট প্রিন্ট করুন, পূরণ করা শিটের ছবি তুলুন, আর প্রত্যেক শিক্ষার্থীর নম্বর পান। ইন্টারনেট লাগে না।';

  @override
  String get welcomeStep1 => 'তৈরি ও প্রিন্ট';

  @override
  String get welcomeStep1Body => 'প্রশ্নসংখ্যা ঠিক করে A4 শিট প্রিন্ট করুন।';

  @override
  String get welcomeStep2 => 'দেখুন';

  @override
  String get welcomeStep2Body =>
      'প্রতিটি শিটের ওপর ফোন ধরুন। ছবি নিজে থেকেই ওঠে।';

  @override
  String get welcomeStep3 => 'যাচাই ও শেয়ার';

  @override
  String get welcomeStep3Body =>
      'অস্পষ্ট কিছু থাকলে দেখে নিন, তারপর ফলাফল শেয়ার করুন।';

  @override
  String get trySample => 'একটি নমুনা শিট দিয়ে দেখুন';

  @override
  String get startOwn => 'নিজের পরীক্ষা দিয়ে শুরু করুন';

  @override
  String get sampleExamName => 'অনুশীলনী পরীক্ষা';
}
