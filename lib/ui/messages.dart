import '../core/omr/omr_exception.dart';
import '../core/omr/sheet_config.dart';
import '../data/exam_repository.dart';
import '../data/files/roster_import.dart';
import '../data/models/exam.dart';
import '../l10n/app_localizations.dart';

/// Wording for errors and labels that come from the engine and data layers,
/// which know nothing about the interface language.
extension EngineMessages on AppLocalizations {
  String omrError(OmrException e) => switch (e.code) {
    OmrErrorCode.unreadableImage => errImage,
    OmrErrorCode.markersNotFound => errMarkers,
    OmrErrorCode.pageNotFound => errPage,
    OmrErrorCode.blurry => errBlurry,
    OmrErrorCode.glare => errGlare,
    OmrErrorCode.invalidConfig => errSheetSettings,
  };

  String rosterError(RosterProblem p) => switch (p) {
    RosterProblem.unreadable => rosterUnreadable,
    RosterProblem.oldExcel => rosterOldExcel,
    RosterProblem.empty => rosterEmpty,
  };

  String reviewReason(ReviewReason r) => switch (r) {
    ReviewReason.rollUnreadable => reasonRoll,
    ReviewReason.setUnreadable => reasonSet,
    ReviewReason.unclearAnswers => reasonAnswers,
    ReviewReason.duplicateRoll => reasonDuplicate,
    ReviewReason.notInClass => reasonNotInClass,
  };

  String examName(Exam e) => e.hasName ? e.name : untitledExam;

  String passFail(bool passed) => passed ? pass : fail;

  String setName(int index) => setLabel(setLabels[index]);

  /// Roll as shown in lists: "Roll 12", or a plain note when there is none.
  String rollName(String roll) => roll.isEmpty ? noRoll : rollLabel(roll);
}
