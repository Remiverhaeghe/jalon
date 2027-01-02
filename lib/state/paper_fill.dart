import '../logic/bill_coherence.dart';
import '../logic/energy_cheque.dart';
import '../logic/contract_links.dart';
import '../logic/contract_reader.dart';
import '../logic/item.dart';
import '../logic/due.dart';
import '../logic/payslip_job.dart';
import '../logic/identity_documents.dart';
import '../logic/life_insurance_costs_reader.dart';
import '../logic/account_holding.dart';
import '../logic/net_worth.dart';
import '../logic/real_worth.dart';
import '../logic/property_tax_reader.dart';
import 'energy_cheque_store.dart';
import 'holding_costs_store.dart';
import 'holdings_store.dart';
import '../logic/paper_reader.dart';
import '../logic/statement_findings.dart';
import '../logic/papers.dart';
import '../logic/income_tax_settlement.dart';
import '../logic/invoice_match.dart';
import 'items_controller.dart';
import 'job_activity_store.dart';
import 'leave_reminder.dart';
import 'work_contract_store.dart';
import 'papers_controller.dart';
import 'search_reminder.dart';
import 'settings_controller.dart';
import 'car_savings_fill.dart';
import 'loan_fill.dart';
import 'tax_sheet_apply.dart';
import 'product_sheets_store.dart';
import 'job_store.dart';
import '../logic/rent_receipt_reader.dart';
import '../logic/rental_payments.dart';
import 'retirement_store.dart';
import '../logic/retirement.dart';

/// Ce qu'un papier rangé a rempli tout seul dans l'appli.
enum PaperFill {
  tax,
  payslip,
  identity,
  invoice,
  invoiceItem,
  holding,
  holdingCosts,
  bill,
  settlement,
  loan,
  loanContract,
  homeInsurance,
  productSheet,
  contract,
  subscriptionContract,
  workContract,
  rentPayment,
  pension,
  energyCheque,
  billChecked,
  balanceChecked,
  statementDebits,
  statementEmployer,
  accountHolding,
  car,
  savings,
}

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
  String Function(AccountReading)? pAccountName,
  String Function(PropertyTaxBill)? pBillTitle,
  String? pHomeInsuranceName,
  String Function(String)? pLoanInsuranceEndName,
  String Function(IncomeTaxSettlement)? pSettlementTitle,
  String Function(String now, String before)? pCoefficientTitle,
  String Function(int cents)? pEnergyChequeTitle,
  String Function()? pBillIncoherentTitle,
  String Function(int cents)? pChequeMissingTitle,
  String Function(int cents)? pChequeReminderName,
  String Function()? pBalanceTitle,
  String Function(DateTime end)? pLeaveReminderName,
  String Function()? pSearchReminderName,
  String Function(String vendor, int before, int after, int percent)? pPriceRiseTitle,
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
    final vKnown = pSettings.jobOf(vOwnerId)?.coefficient;
    final vRead = pReading.payslipJob?.coefficient;
    await _fillJob(pSettings, vOwnerId, pReading.payslipJob, pUndo);
    if (pItems != null && pLeaveReminderName != null) {
      await fillLeaveReminder(
        pItems: pItems,
        pOwnerId: vOwnerId,
        pSlip: vSlip,
        pName: pLeaveReminderName,
        pUndo: pUndo,
      );
    }
    if (pItems != null && pSearchReminderName != null) {
      await fillSearchReminder(
        pItems: pItems,
        pOwnerId: vOwnerId,
        pSlips: [
          for (final vOne in pSettings.payslips)
            if (vOne.ownerId == vOwnerId) vOne,
        ],
        pJob: pSettings.jobOf(vOwnerId),
        pActivityPercent: pSettings.activityOf(vOwnerId),
        pNow: pItems.now,
        pName: pSearchReminderName,
        pUndo: pUndo,
      );
    }
    if (pCoefficientTitle != null && coefficientDiffers(vKnown, vRead)) {
      final vTitle = pCoefficientTitle(vRead!, vKnown!);
      await pPapers.addTodo(pPaper.folderId, TodoKind.other, vTitle);
      pUndo?.add(() async {
        for (final vTodo
            in pPapers.todosFor(pPaper.folderId).where((pTodo) => pTodo.title == vTitle)) {
          await pPapers.removeTodo(vTodo.id);
        }
      });
    }
  }
  final vStatement = pReading.statement;
  if (pPaper.kind == PaperKind.bankStatement && vStatement != null) {
    final vOwner = pFolders
        .where((pFolder) => pFolder.id == pPaper.folderId)
        .map((pFolder) => pFolder.ownerId)
        .firstOrNull;
    if (pItems != null) {
      final vNew = untrackedDebits(vStatement, pItems.items);
      for (final vDebit in vNew) {
        final vItem = itemFromDebit(vDebit, pItems.newId());
        await pItems.save(vItem);
        pUndo?.add(() => pItems.remove(vItem.id));
      }
      if (vNew.isNotEmpty) {
        rDone.add(PaperFill.statementDebits);
      }
    }
    final vEmployer = vStatement.employer;
    if (vEmployer != null &&
        pSettings.jobOf(vOwner ?? '') == null &&
        await _fillJob(
          pSettings,
          vOwner ?? '',
          JobFacts(asOf: vStatement.salaryDate ?? DateTime(2000), employer: vEmployer),
          pUndo,
        )) {
      rDone.add(PaperFill.statementEmployer);
    }
  }
  if (pPaper.kind == PaperKind.employmentContract && pReading.payslipJob != null) {
    final vOwner = pFolders
        .where((pFolder) => pFolder.id == pPaper.folderId)
        .map((pFolder) => pFolder.ownerId)
        .firstOrNull;
    if (await _fillJob(pSettings, vOwner ?? '', pReading.payslipJob, pUndo)) {
      rDone.add(PaperFill.contract);
    }
  }

  final vWorkContract = pReading.workContract;
  if (pPaper.kind == PaperKind.employmentContract && vWorkContract != null) {
    final vOwner = pFolders
        .where((pFolder) => pFolder.id == pPaper.folderId)
        .map((pFolder) => pFolder.ownerId)
        .firstOrNull;
    final vUndoWork = await setWorkContract(pSettings, vOwner ?? '', vWorkContract);
    pUndo?.add(vUndoWork);
    rDone.add(PaperFill.workContract);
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
  final vLifeCosts = pReading.lifeCosts;
  if (pPaper.kind == PaperKind.lifeInsurance && vLifeCosts != null) {
    final vOwnerId = pFolders
        .where((pFolder) => pFolder.id == pPaper.folderId)
        .map((pFolder) => pFolder.ownerId)
        .firstOrNull;
    if (await _fillCosts(pSettings, vLifeCosts, vOwnerId ?? '', pUndo)) {
      rDone.add(PaperFill.holdingCosts);
    }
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
  final vCarPaper = pReading.carPaper;
  final vSavings = pReading.savings;
  if ((vCarPaper != null && pPaper.kind == PaperKind.carPaper) ||
      (vSavings != null && pPaper.kind == PaperKind.savingsStatement)) {
    final vOwner =
        pFolders
            .where((pFolder) => pFolder.id == pPaper.folderId)
            .map((pFolder) => pFolder.ownerId)
            .firstOrNull ??
        '';
    if (vCarPaper != null &&
        pPaper.kind == PaperKind.carPaper &&
        await fillCar(pSettings, vCarPaper, vOwner, pPapers.newId(), pUndo)) {
      rDone.add(PaperFill.car);
    }
    if (vSavings != null &&
        pPaper.kind == PaperKind.savingsStatement &&
        await fillSavings(pSettings, vSavings, vOwner, pPapers.newId(), pPapers.now, pUndo)) {
      rDone.add(PaperFill.savings);
    }
  }
  final vSchedule = pReading.loan;
  if (vSchedule != null) {
    final vOwner = pFolders
        .where((pFolder) => pFolder.id == pPaper.folderId)
        .map((pFolder) => pFolder.ownerId)
        .firstOrNull;
    if (await fillLoan(pSettings, vSchedule, vOwner ?? '', pPapers.newId(), pUndo)) {
      rDone.add(PaperFill.loan);
    }
  }
  final vContract = pReading.loanContract;
  if (vContract != null &&
      await fillLoanContract(
        pSettings,
        vContract,
        pUndo,
        pItems: pItems,
        pEndName: pLoanInsuranceEndName,
      )) {
    rDone.add(PaperFill.loanContract);
  }
  final vHome = pReading.homeInsurance;
  if (pItems != null && vHome != null && pHomeInsuranceName != null) {
    if (await fillHomeInsurance(pItems, vHome, pHomeInsuranceName, pUndo)) {
      rDone.add(PaperFill.homeInsurance);
    }
  }
  final vProduct = pReading.productSheet;
  if (vProduct != null && vProduct.name.isNotEmpty) {
    final vBefore = pSettings.productSheets.where((pOne) => pOne.id == vProduct.id).firstOrNull;
    await pSettings.setProductSheet(vProduct);
    pUndo?.add(
      () => vBefore == null
          ? pSettings.removeProductSheet(vProduct.id)
          : pSettings.setProductSheet(vBefore),
    );
    rDone.add(PaperFill.productSheet);
  }
  final vSettlement = pReading.settlement;
  if (pPaper.kind == PaperKind.taxNotice && vSettlement != null && pSettlementTitle != null) {
    final vTitle = pSettlementTitle(vSettlement);
    final vOpen = pPapers.todosFor(pPaper.folderId).any((pTodo) => pTodo.title == vTitle);
    if (!vOpen) {
      await pPapers.addTodo(
        pPaper.folderId,
        vSettlement.refund ? TodoKind.other : TodoKind.pay,
        vTitle,
        pDue: vSettlement.date,
      );
      pUndo?.add(() async {
        for (final vTodo
            in pPapers.todosFor(pPaper.folderId).where((pTodo) => pTodo.title == vTitle)) {
          await pPapers.removeTodo(vTodo.id);
        }
      });
      rDone.add(PaperFill.settlement);
    }
  }
  final vReceipt = pReading.rentReceipt;
  if (pPaper.kind == PaperKind.rentReceipt && vReceipt != null) {
    final vData = pSettings.rental;
    final vLease = leaseForReceipt(pReading.leaseText, vData.leases);
    final vMonth = DateTime(pPaper.period.year, pPaper.period.month);
    final vKnown =
        vLease != null &&
        vData.payments.any((pPay) => pPay.unitId == vLease.unitId && pPay.month == vMonth);
    if (vLease != null && !vKnown) {
      await pSettings.setRental(
        vData.withPayment(
          RentPayment(
            unitId: vLease.unitId,
            month: vMonth,
            receivedOn: DateTime(vMonth.year, vMonth.month + 1, 0),
            rentCents: vReceipt.rentCents,
            chargesCents: vReceipt.chargesCents,
          ),
        ),
      );
      pUndo?.add(() => pSettings.setRental(vData));
      rDone.add(PaperFill.rentPayment);
    }
  }
  final vCheque = pReading.energyCheque;
  if (pEnergyChequeTitle != null && pPaper.kind == PaperKind.energyCheque && vCheque != null) {
    final vTitle = pEnergyChequeTitle(vCheque.amountCents);
    final vHas = pPapers.todosFor(pPaper.folderId).any((pTodo) => pTodo.title == vTitle);
    final vBook = pSettings.chequeBook;
    if (vBook.amounts[pPaper.id] != vCheque.amountCents) {
      await pSettings.setChequeBook(vBook.withAmount(pPaper.id, vCheque.amountCents));
      pUndo?.add(() => pSettings.setChequeBook(vBook));
    }
    if (!vHas) {
      await pPapers.addTodo(pPaper.folderId, TodoKind.other, vTitle);
      pUndo?.add(() async {
        for (final vTodo
            in pPapers.todosFor(pPaper.folderId).where((pTodo) => pTodo.title == vTitle)) {
          await pPapers.removeTodo(vTodo.id);
        }
      });
      rDone.add(PaperFill.energyCheque);
    }
    final vDeadline = vCheque.deadline ?? DateTime(pPaper.period.year + 1, 3, 31);
    final vReminderId = 'cheque-${pPaper.id}';
    if (pItems != null &&
        pChequeReminderName != null &&
        !pPapers.now.isAfter(vDeadline) &&
        !pItems.allItems.any((pOne) => pOne.id == vReminderId)) {
      // Une garantie d'un an qui finit le 31 mars suivant : l'échéance se voit dans l'agenda
      final vReminder = JalonItem(
        id: vReminderId,
        family: DueFamily.warranty,
        name: pChequeReminderName(vCheque.amountCents),
        purchased: DateTime(vDeadline.year - 1, vDeadline.month, vDeadline.day),
        warrantyMonths: 12,
        remindDays: JalonItem.warrantyRemindDays,
      );
      await pItems.save(vReminder);
      pUndo?.add(() => pItems.remove(vReminderId));
      rDone.add(PaperFill.energyCheque);
    }
  }
  final vAccount = pReading.account;
  if (pPaper.kind == PaperKind.bankStatement && vAccount != null && pAccountName != null) {
    final vOwner = pFolders
        .where((pFolder) => pFolder.id == pPaper.folderId)
        .map((pFolder) => pFolder.ownerId)
        .firstOrNull;
    if (await _fillAccount(
      pSettings,
      pPapers,
      vAccount,
      vOwner ?? '',
      pAccountName(vAccount),
      pUndo,
    )) {
      rDone.add(PaperFill.accountHolding);
    }
  }
  final vBalance = pReading.balanceCheck;
  if (vBalance != null && pPaper.kind == PaperKind.bankStatement) {
    final vBook = pSettings.chequeBook;
    await pSettings.setChequeBook(vBook.withCheck(pPaper.id, vBalance.ok));
    pUndo?.add(() => pSettings.setChequeBook(vBook));
    if (vBalance.ok) {
      rDone.add(PaperFill.balanceChecked);
    } else if (pBalanceTitle != null) {
      final vTitle = pBalanceTitle();
      if (!pPapers.todosFor(pPaper.folderId).any((pTodo) => pTodo.title == vTitle)) {
        await pPapers.addTodo(pPaper.folderId, TodoKind.other, vTitle);
        pUndo?.add(() async {
          for (final vTodo
              in pPapers.todosFor(pPaper.folderId).where((pOne) => pOne.title == vTitle)) {
            await pPapers.removeTodo(vTodo.id);
          }
        });
      }
    }
  }
  final vCoherence = pReading.billCoherence;
  if (vCoherence != null && _checkedKinds.contains(pPaper.kind)) {
    await _checkBill(
      pItems,
      pSettings,
      pPapers,
      pPaper,
      vCoherence,
      pBillIncoherentTitle,
      pChequeMissingTitle,
      pUndo,
      rDone,
    );
  }
  final vPension = pReading.pension;
  final vPlan = pSettings.retirementPlan;
  if (vPension != null && vPlan != null) {
    final vYears = vPension.departYear == null
        ? vPlan.yearsLeft
        : (vPension.departYear! - pPapers.now.year).clamp(0, 60);
    final vNext = RetirementPlan(
      incomeCents: vPlan.incomeCents,
      pensionCents: vPension.monthlyCents ?? vPlan.pensionCents,
      yearsLeft: vYears,
      savedCents: vPlan.savedCents,
      rateBp: vPlan.rateBp,
      targetPercent: vPlan.targetPercent,
    );
    if (vNext.pensionCents != vPlan.pensionCents || vNext.yearsLeft != vPlan.yearsLeft) {
      await pSettings.setRetirementPlan(vNext);
      pUndo?.add(() => pSettings.setRetirementPlan(vPlan));
      rDone.add(PaperFill.pension);
    }
  }
  if (vPension != null && vPlan == null && vPension.monthlyCents != null) {
    final vOwnerOfPaper = pFolders
        .where((pFolder) => pFolder.id == pPaper.folderId)
        .map((pFolder) => pFolder.ownerId)
        .firstOrNull;
    final vSlips = [
      for (final vSlip in pSettings.payslips)
        if (vSlip.ownerId == (vOwnerOfPaper ?? '') && (vSlip.netCents ?? 0) > 0) vSlip,
    ]..sort((pA, pB) => pB.period.compareTo(pA.period));
    final vYear = vPension.departYear;
    if (vSlips.isNotEmpty && vYear != null) {
      await pSettings.setRetirementPlan(
        RetirementPlan(
          incomeCents: vSlips.first.netCents!,
          pensionCents: vPension.monthlyCents!,
          yearsLeft: (vYear - pPapers.now.year).clamp(0, 60),
        ),
      );
      pUndo?.add(() => pSettings.setRetirementPlan(null));
      rDone.add(PaperFill.pension);
    }
  }
  if (vPension?.quarters case final int vQuarters) {
    final vOldQuarters = pSettings.retirementQuarters;
    if (vQuarters != vOldQuarters) {
      await pSettings.setRetirementQuarters(vQuarters);
      pUndo?.add(() => pSettings.setRetirementQuarters(vOldQuarters));
      rDone.add(PaperFill.pension);
    }
  }
  final vSubscription = pReading.subscriptionContract;
  if (pItems != null && pPaper.kind == PaperKind.subscriptionContract && vSubscription != null) {
    final vMatch = matchSubscriptionByVendor(pItems.allItems, vSubscription.vendor);
    if (vMatch != null) {
      final vUpdated = _withContract(vMatch, vSubscription.guess);
      if (vUpdated != null) {
        await pItems.save(vUpdated);
        pUndo?.add(() => pItems.save(vMatch));
        rDone.add(PaperFill.subscriptionContract);
      }
      final vLinks = contractLinksFromJson(pSettings.rawSetting(contractLinksKey));
      if (vLinks[vMatch.id] != pPaper.id) {
        final vBefore = pSettings.rawSetting(contractLinksKey);
        await pSettings.setRawSetting(contractLinksKey, {...vLinks, vMatch.id: pPaper.id});
        pUndo?.add(() => pSettings.setRawSetting(contractLinksKey, vBefore));
        rDone.add(PaperFill.subscriptionContract);
      }
    }
  }
  final vBill = pReading.invoice;
  if (pItems != null && vBill != null && pReading.homeInsurance == null) {
    final vMatch = matchSubscriptionByVendor(pItems.allItems, vBill.vendor!);
    if (vMatch != null && vMatch.amountCents != vBill.amountCents) {
      await pItems.save(vMatch.copyWith(amountCents: vBill.amountCents));
      pUndo?.add(() => pItems.save(vMatch));
      rDone.add(PaperFill.invoice);
      final vRise = vMatch.amountCents == null || vBill.amountCents == null
          ? null
          : priceRisePercent(vMatch.amountCents!, vBill.amountCents!);
      if (vRise != null && pPriceRiseTitle != null) {
        final vTitle = pPriceRiseTitle(
          vBill.vendor!,
          vMatch.amountCents!,
          vBill.amountCents!,
          vRise,
        );
        if (!pPapers.todosFor(pPaper.folderId).any((pTodo) => pTodo.title == vTitle)) {
          await pPapers.addTodo(pPaper.folderId, TodoKind.other, vTitle);
          pUndo?.add(() async {
            for (final vTodo
                in pPapers.todosFor(pPaper.folderId).where((pOne) => pOne.title == vTitle)) {
              await pPapers.removeTodo(vTodo.id);
            }
          });
        }
      }
    }
    if (vMatch == null && vBill.date != null) {
      final vYearly = pPaper.kind == PaperKind.insuranceCertificate;
      final vDate = vBill.date!;
      final vNext = vYearly
          ? DateTime(vDate.year + 1, vDate.month, vDate.day)
          : DateTime(vDate.year, vDate.month + 1, vDate.day);
      final vNew = JalonItem(
        id: pItems.newId(),
        family: DueFamily.subscription,
        name: vBill.vendor!,
        amountCents: vBill.amountCents!,
        period: vYearly ? BillingPeriod.yearly : BillingPeriod.monthly,
        renewal: vNext,
      );
      await pItems.save(vNew);
      pUndo?.add(() => pItems.remove(vNew.id));
      rDone.add(PaperFill.invoiceItem);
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
      Holding(
        id: vOld.id,
        name: vOld.name,
        kind: vOld.kind,
        cents: pCents,
        ownerId: vOld.ownerId,
        place: vOld.place,
        openedOn: vOld.openedOn,
        beneficiaryOn: vOld.beneficiaryOn,
      ),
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
    place: HoldingPlace.lifeInsurance,
  );
  await pSettings.setHolding(vNew);
  pUndo?.add(() => pSettings.removeHolding(vNew.id));

  return true;
}

/// Le compte d'un relevé de banque se range au patrimoine : créé à son premier relevé, puis son
/// solde suit les relevés plus récents. Le compte se reconnaît à ses quatre derniers chiffres.
Future<bool> _fillAccount(
  SettingsController pSettings,
  PapersController pPapers,
  AccountReading pRead,
  String pOwnerId,
  String pName,
  List<Future<void> Function()>? pUndo,
) async {
  final vCents = pRead.closingCents;
  if (vCents == null) {
    return false;
  }
  final vDay = pRead.closingOn ?? pPapers.now;
  final vOld = pSettings.holdings
      .where((pOne) => pOne.ownerId == pOwnerId && pOne.reference == pRead.reference)
      .firstOrNull;
  if (vOld != null) {
    final vSeen = vOld.updatedOn;
    if (vOld.cents == vCents || (vSeen != null && vDay.isBefore(vSeen))) {
      return false;
    }
    await pSettings.setHolding(vOld.withCents(vCents, vDay));
    pUndo?.add(() => pSettings.setHolding(vOld));

    return true;
  }
  final vNew = Holding(
    id: pPapers.newId(),
    name: pName,
    kind: HoldingKind.available,
    cents: vCents,
    ownerId: pOwnerId,
    place: HoldingPlace.bank,
    updatedOn: DateTime(vDay.year, vDay.month, vDay.day),
    reference: pRead.reference,
  );
  await pSettings.setHolding(vNew);
  pUndo?.add(() => pSettings.removeHolding(vNew.id));

  return true;
}

/// Reprend le total versé, les frais et la date d'effet lus dans l'assurance vie de cette personne :
/// seulement quand elle n'en a qu'une, et sans écraser ce qui a déjà été saisi à la main (frais),
/// le total versé lu étant, lui, le plus récent. Renvoie vrai quand quelque chose a changé.
Future<bool> _fillCosts(
  SettingsController pSettings,
  LifeInsuranceCosts pRead,
  String pOwnerId,
  List<Future<void> Function()>? pUndo,
) async {
  final vMine = pSettings.holdings
      .where((pHolding) => _isLifeInsurance(pHolding.name) && pHolding.ownerId == pOwnerId)
      .toList();
  if (vMine.length != 1) {
    return false;
  }
  final vHolding = vMine.single;
  final vOld = pSettings.holdingCosts.where((pOne) => pOne.holdingId == vHolding.id).firstOrNull;
  final vBase = vOld ?? HoldingCosts(holdingId: vHolding.id);
  final vInvested = pRead.investedCents ?? vBase.investedCents;
  final vEntry = vBase.entryFeesCents > 0 || pRead.entryFeeBp == null
      ? vBase.entryFeesCents
      : (vInvested * pRead.entryFeeBp! / 10000).round();
  final vNew = HoldingCosts(
    holdingId: vBase.holdingId,
    organization: vBase.organization,
    investedCents: vInvested,
    annualFeeBp: vBase.annualFeeBp > 0 ? vBase.annualFeeBp : (pRead.annualFeeBp ?? 0),
    entryFeesCents: vEntry,
    brokerageCents: vBase.brokerageCents,
    euroCents: pRead.euroCents ?? vBase.euroCents,
    unitsCents: pRead.unitsCents ?? vBase.unitsCents,
    ticker: vBase.ticker,
    sharesMilli: vBase.sharesMilli,
  );
  var vChanged = vOld == null || vNew.toJson().toString() != vOld.toJson().toString();
  if (vChanged) {
    await pSettings.setHoldingCosts(vNew);
    pUndo?.add(() async {
      if (vOld != null) {
        await pSettings.setHoldingCosts(vOld);
      }
    });
  }
  final vOpened = pRead.openedOn;
  if (vHolding.openedOn == null && vOpened != null) {
    await pSettings.setHolding(
      Holding(
        id: vHolding.id,
        name: vHolding.name,
        kind: vHolding.kind,
        cents: vHolding.cents,
        ownerId: vHolding.ownerId,
        place: vHolding.place,
        updatedOn: vHolding.updatedOn,
        openedOn: vOpened,
        beneficiaryOn: vHolding.beneficiaryOn,
      ),
    );
    pUndo?.add(() => pSettings.setHolding(vHolding));
    vChanged = true;
  }

  return vChanged;
}

/// Range le poste lu sur un papier [pJob] pour la personne [pOwnerId], avec son geste d'annulation.
/// Renvoie vrai quand le poste a changé.
Future<bool> _fillJob(
  SettingsController pSettings,
  String pOwnerId,
  JobFacts? pJob,
  List<Future<void> Function()>? pUndo,
) async {
  if (pJob == null) {
    return false;
  }
  final vJobBefore = pSettings.jobOf(pOwnerId);
  if (!await pSettings.setJob(pOwnerId, pJob)) {
    return false;
  }
  pUndo?.add(() async {
    final vRaw = pSettings.rawSetting('jobs');
    final vAll = <String, Object?>{if (vRaw is Map<String, Object?>) ...vRaw};
    if (vJobBefore == null) {
      vAll.remove(pOwnerId);
    } else {
      vAll[pOwnerId] = vJobBefore.toJson();
    }
    await pSettings.setRawSetting('jobs', vAll);
  });

  return true;
}

const _checkedKinds = {PaperKind.energyBill, PaperKind.phoneBill, PaperKind.insuranceCertificate};

/// Une facture d'énergie rangée : la déduction du chèque énergie s'ajoute au suivi, un chèque
/// attendu mais absent ou un total faux ouvre un à-faire, et une facture sans défaut le dit.
Future<void> _checkBill(
  ItemsController? pItems,
  SettingsController pSettings,
  PapersController pPapers,
  Paper pPaper,
  BillCoherence pCoherence,
  String Function()? pIncoherentTitle,
  String Function(int cents)? pMissingTitle,
  List<Future<void> Function()>? pUndo,
  Set<PaperFill> pDone,
) async {
  final vBook = pSettings.chequeBook;
  final vCents = pCoherence.chequeCents;
  final vEnergy = pPaper.kind == PaperKind.energyBill;
  var vNext = vBook;
  if (vEnergy && vCents != null && vCents > 0) {
    vNext = vNext.withDeduction(
      ChequeDeduction(
        paperId: pPaper.id,
        month: DateTime(pPaper.period.year, pPaper.period.month),
        cents: vCents,
      ),
    );
  }
  if (pCoherence.checked > 0) {
    vNext = vNext.withCheck(pPaper.id, pCoherence.failed == 0);
  }
  if (!identical(vNext, vBook)) {
    await pSettings.setChequeBook(vNext);
    pUndo?.add(() => pSettings.setChequeBook(vBook));
  }
  if (vEnergy && pItems != null) {
    // Un chèque dont tout le montant est déduit n'a plus d'échéance à suivre
    for (final vCheque in pPapers.papersFor(pPaper.folderId)) {
      final vAmount = vNext.amounts[vCheque.id];
      final vReminder = pItems.allItems.where((pOne) => pOne.id == 'cheque-${vCheque.id}');
      if (vCheque.kind != PaperKind.energyCheque || vAmount == null || vReminder.isEmpty) {
        continue;
      }
      final vStatus = chequeStatus(
        pPaperId: vCheque.id,
        pYear: vCheque.period.year,
        pAmountCents: vAmount,
        pBook: vNext,
      );
      final vOne = vReminder.first;
      if (vStatus.light == ChequeLight.used && !vOne.stopped) {
        await pItems.save(vOne.copyWith(stopped: true));
        pUndo?.add(() => pItems.save(vOne));
      }
    }
  }
  Future<void> todo(String pTitle) async {
    if (pPapers.todosFor(pPaper.folderId).any((pTodo) => pTodo.title == pTitle)) {
      return;
    }
    await pPapers.addTodo(pPaper.folderId, TodoKind.other, pTitle);
    pUndo?.add(() async {
      for (final vTodo in pPapers.todosFor(pPaper.folderId).where((pOne) => pOne.title == pTitle)) {
        await pPapers.removeTodo(vTodo.id);
      }
    });
  }

  if (pCoherence.failed > 0 && pIncoherentTitle != null) {
    await todo(pIncoherentTitle());
  } else if (pCoherence.ok) {
    pDone.add(PaperFill.billChecked);
  }
  if (vEnergy && vCents == null && pMissingTitle != null) {
    // Un chèque envoyé au fournisseur et encore sans déduction : cette facture devait le montrer
    for (final vCheque in pPapers.papersFor(pPaper.folderId)) {
      final vAmount = vBook.amounts[vCheque.id];
      final vSent = vBook.sent[vCheque.id];
      if (vCheque.kind != PaperKind.energyCheque || vAmount == null || vSent == null) {
        continue;
      }
      final vStatus = chequeStatus(
        pPaperId: vCheque.id,
        pYear: vCheque.period.year,
        pAmountCents: vAmount,
        pBook: vBook,
      );
      final vInWindow =
          pPaper.period.year == vCheque.period.year ||
          pPaper.period.year == vCheque.period.year + 1;
      if (vInWindow &&
          pPaper.period.isAfter(DateTime(vSent.on.year, vSent.on.month)) &&
          (vStatus.light == ChequeLight.waiting || vStatus.light == ChequeLight.partial)) {
        await todo(pMissingTitle(vAmount - vStatus.usedCents));
        break;
      }
    }
  }
}

/// L'abonnement [pItem] complété par ce que dit son contrat : le préavis et le rythme s'ajoutent,
/// la référence seulement quand l'abonnement n'en a pas. Ce qui est déjà saisi reste. Null quand
/// le contrat n'apporte rien de nouveau.
JalonItem? _withContract(JalonItem pItem, ContractGuess pGuess) {
  BillingPeriod? vPeriod;
  for (final vOne in BillingPeriod.values) {
    if (vOne.months == pGuess.periodMonths) {
      vPeriod = vOne;
    }
  }
  final vNotice = pItem.noticeDays == null ? pGuess.noticeDays : null;
  final vNewPeriod = pItem.period == null ? vPeriod : null;
  final vReference = pItem.reference.isEmpty ? pGuess.reference : null;
  if (vNotice == null && vNewPeriod == null && vReference == null) {
    return null;
  }

  return pItem.copyWith(noticeDays: vNotice, period: vNewPeriod, reference: vReference);
}
