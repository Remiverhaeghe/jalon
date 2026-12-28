import '../logic/paper_reader.dart';
import '../logic/papers.dart';
import 'settings_controller.dart';
import 'tax_sheet_apply.dart';

/// Ce qu'un papier rangé a rempli tout seul dans l'appli.
enum PaperFill { tax, payslip }

/// Reprend ce que dit [pReading] du papier [pPaper] rangé : un avis d'impôt va au suivi des avis,
/// un bulletin au contrôle des bulletins du profil du dossier [pFolders]. Renvoie ce qui a été
/// repris ; rien n'est effacé ni écrasé hors du même mois ou de la même année.
Future<Set<PaperFill>> fillFromPaper({
  required SettingsController pSettings,
  required Paper pPaper,
  required PaperReading pReading,
  required List<PaperFolder> pFolders,
}) async {
  final rDone = <PaperFill>{};
  final vTax = pReading.tax;
  if (pPaper.kind == PaperKind.taxNotice && vTax != null && await applyTaxSheet(pSettings, vTax)) {
    rDone.add(PaperFill.tax);
  }
  final vSlip = pReading.payslip;
  if (pPaper.kind == PaperKind.payslip && vSlip != null) {
    final vOwner = pFolders
        .where((pFolder) => pFolder.id == pPaper.folderId)
        .map((pFolder) => pFolder.ownerId)
        .firstOrNull;
    await pSettings.setPayslip(vSlip.withOwner(vOwner ?? ''));
    rDone.add(PaperFill.payslip);
  }

  return rDone;
}
