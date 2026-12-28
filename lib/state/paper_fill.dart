import '../logic/identity_documents.dart';
import '../logic/paper_reader.dart';
import '../logic/papers.dart';
import '../logic/invoice_match.dart';
import 'items_controller.dart';
import 'papers_controller.dart';
import 'settings_controller.dart';
import 'tax_sheet_apply.dart';

/// Ce qu'un papier rangé a rempli tout seul dans l'appli.
enum PaperFill { tax, payslip, identity, invoice }

/// Reprend ce que dit [pReading] du papier [pPaper] rangé : un avis d'impôt va au suivi des avis,
/// un bulletin au contrôle des bulletins du profil du dossier [pFolders], une pièce d'identité à la
/// liste des pièces du dossier (même sorte : la fin de validité est mise à jour). Renvoie ce qui a été
/// repris ; rien n'est effacé ni écrasé hors du même mois ou de la même année.
Future<Set<PaperFill>> fillFromPaper({
  required SettingsController pSettings,
  required PapersController pPapers,
  required Paper pPaper,
  required PaperReading pReading,
  required List<PaperFolder> pFolders,
  ItemsController? pItems,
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

  final vBill = pReading.invoice;
  if (pItems != null && vBill != null) {
    final vMatch = matchSubscriptionByVendor(pItems.allItems, vBill.vendor!);
    if (vMatch != null && vMatch.amountCents != vBill.amountCents) {
      await pItems.save(vMatch.copyWith(amountCents: vBill.amountCents));
      rDone.add(PaperFill.invoice);
    }
  }
  final vId = pReading.identity;
  if (pPaper.kind == PaperKind.identity && vId != null && vId.expires != null) {
    final vKind = vId.kind ?? IdentityKind.idCard;
    final vKnown = pPapers
        .identitiesFor(pPaper.folderId)
        .where((pDocument) => pDocument.kind == vKind)
        .firstOrNull;
    await pPapers.saveIdentity(
      vKnown == null
          ? IdentityDocument(
              id: pPapers.newId(),
              folderId: pPaper.folderId,
              kind: vKind,
              expires: vId.expires,
            )
          : IdentityDocument(
              id: vKnown.id,
              folderId: vKnown.folderId,
              kind: vKnown.kind,
              expires: vId.expires,
              label: vKnown.label,
            ),
    );
    rDone.add(PaperFill.identity);
  }

  return rDone;
}
