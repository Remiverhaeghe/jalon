import '../logic/identity_documents.dart';
import '../logic/net_worth.dart';
import '../logic/property_tax_reader.dart';
import '../logic/pension_reader.dart';
import 'career_store.dart';
import 'holdings_store.dart';
import 'pension_store.dart';
import '../logic/paper_reader.dart';
import '../logic/papers.dart';
import '../logic/invoice_match.dart';
import 'items_controller.dart';
import 'papers_controller.dart';
import 'settings_controller.dart';
import 'tax_sheet_apply.dart';

/// Ce qu'un papier rangé a rempli tout seul dans l'appli.
enum PaperFill { tax, payslip, identity, invoice, holding, bill, career, pension }

/// Reprend ce que dit [pReading] du papier [pPaper] rangé : un avis d'impôt va au suivi des avis,
/// un bulletin au contrôle des bulletins du profil du dossier [pFolders], une pièce d'identité à la
/// liste des pièces du dossier (même sorte : la fin de validité est mise à jour). Renvoie ce qui a été
/// repris ; chaque reprise annulable ajoute son geste d'annulation à [pUndo] ; rien n'est effacé ni écrasé hors du même mois ou de la même année.
Future<Set<PaperFill>> fillFromPaper({
  required SettingsController pSettings,
  required PapersController pPapers,
  required Paper pPaper,
  required PaperReading pReading,
  required List<PaperFolder> pFolders,
  ItemsController? pItems,
  List<Future<void> Function()>? pUndo,
  String? pHoldingName,
  String Function(PropertyTaxBill)? pBillTitle,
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
    final vOwnerId = vOwner ?? '';
    final vBefore = pSettings.payslips
        .where((pOld) => pOld.period == vSlip.period && pOld.ownerId == vOwnerId)
        .firstOrNull;
    await pSettings.setPayslip(vSlip.withOwner(vOwnerId));
    pUndo?.add(
      () => vBefore == null
          ? pSettings.removePayslip(vSlip.period, pOwnerId: vOwnerId)
          : pSettings.setPayslip(vBefore),
    );
    rDone.add(PaperFill.payslip);
  }

  final vLife = pReading.lifeInsurance;
  if (pPaper.kind == PaperKind.lifeInsurance && vLife != null) {
    final vOwnerId = pFolders
        .where((pFolder) => pFolder.id == pPaper.folderId)
        .map((pFolder) => pFolder.ownerId)
        .firstOrNull;
    if (await _fillHolding(pSettings, pPapers, vLife.cents, vOwnerId ?? '', pHoldingName, pUndo)) {
      rDone.add(PaperFill.holding);
    }
  }
  final vCareer = pReading.career;
  if (pPaper.kind == PaperKind.pensionStatement && vCareer != null) {
    final vOld = pSettings.careerStatement;
    await pSettings.setCareerStatement(vCareer);
    pUndo?.add(() => pSettings.setCareerStatement(vOld));
    rDone.add(PaperFill.career);
  }
  if (pPaper.kind == PaperKind.pensionStatement && pReading.pension.isNotEmpty) {
    final vOldScenarios = pSettings.pensionScenarios;
    final vOwner = pFolders
        .where((pFolder) => pFolder.id == pPaper.folderId)
        .map((pFolder) => pFolder.ownerId)
        .firstOrNull;
    final vBirth = pSettings.people.where((pPerson) => pPerson.id == vOwner).firstOrNull?.birthDate;
    await pSettings.setPensionScenarios([
      for (final vOne in pReading.pension)
        (
          age: vOne.age,
          quarters: vOne.quarters,
          grossCents: vOne.grossCents,
          yearsLeft: vBirth == null ? null : yearsUntilAge(vBirth, vOne.age, pPapers.now),
        ),
    ]);
    pUndo?.add(() => pSettings.setPensionScenarios(vOldScenarios));
    rDone.add(PaperFill.pension);
  }
  final vTaxBill = pReading.propertyTax;
  if (pPaper.kind == PaperKind.taxNotice && vTaxBill != null && pBillTitle != null) {
    final vTitle = pBillTitle(vTaxBill);
    final vOpen = pPapers.todosFor(pPaper.folderId).any((pTodo) => pTodo.title == vTitle);
    if (!vOpen) {
      await pPapers.addTodo(pPaper.folderId, TodoKind.pay, vTitle, pDue: vTaxBill.due);
      pUndo?.add(() async {
        for (final vTodo
            in pPapers.todosFor(pPaper.folderId).where((pTodo) => pTodo.title == vTitle)) {
          await pPapers.removeTodo(vTodo.id);
        }
      });
      rDone.add(PaperFill.bill);
    }
  }
  final vBill = pReading.invoice;
  if (pItems != null && vBill != null) {
    final vMatch = matchSubscriptionByVendor(pItems.allItems, vBill.vendor!);
    if (vMatch != null && vMatch.amountCents != vBill.amountCents) {
      await pItems.save(vMatch.copyWith(amountCents: vBill.amountCents));
      pUndo?.add(() => pItems.save(vMatch));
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
    final vNew = IdentityDocument(
      id: pPapers.newId(),
      folderId: pPaper.folderId,
      kind: vKind,
      expires: vId.expires,
    );
    pUndo?.add(
      () => vKnown == null ? pPapers.removeIdentity(vNew.id) : pPapers.saveIdentity(vKnown),
    );
    await pPapers.saveIdentity(
      vKnown == null
          ? vNew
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

/// Défait les reprises dans l'ordre inverse où elles ont été faites.
Future<void> runUndo(List<Future<void> Function()> pUndo) async {
  for (final vStep in pUndo.reversed) {
    await vStep();
  }
}

bool _isLifeInsurance(String pName) {
  final vName = pName.toLowerCase();

  return vName.contains('assurance vie') || vName.contains('assurance-vie');
}

/// Met la valeur lue dans l'assurance vie du patrimoine : l'unique placement de ce nom pour cette
/// personne est mis à jour, un nouveau est créé (bloqué) s'il n'y en a pas et que [pName] est
/// donné, rien n'est touché s'il y en a plusieurs.
Future<bool> _fillHolding(
  SettingsController pSettings,
  PapersController pPapers,
  int pCents,
  String pOwnerId,
  String? pName,
  List<Future<void> Function()>? pUndo,
) async {
  final vMine = pSettings.holdings
      .where((pHolding) => _isLifeInsurance(pHolding.name) && pHolding.ownerId == pOwnerId)
      .toList();
  if (vMine.length > 1) {
    return false;
  }
  if (vMine.length == 1) {
    final vOld = vMine.single;
    if (vOld.cents == pCents) {
      return false;
    }
    await pSettings.setHolding(
      Holding(id: vOld.id, name: vOld.name, kind: vOld.kind, cents: pCents, ownerId: vOld.ownerId),
    );
    pUndo?.add(() => pSettings.setHolding(vOld));

    return true;
  }
  if (pName == null) {
    return false;
  }
  final vNew = Holding(
    id: pPapers.newId(),
    name: pName,
    kind: HoldingKind.blocked,
    cents: pCents,
    ownerId: pOwnerId,
  );
  await pSettings.setHolding(vNew);
  pUndo?.add(() => pSettings.removeHolding(vNew.id));

  return true;
}
