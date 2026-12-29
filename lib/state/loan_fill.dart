import '../logic/due.dart';
import '../logic/home_insurance_reader.dart';
import '../logic/item.dart';
import '../logic/loan_contract_reader.dart';
import '../logic/loan_schedule_reader.dart';
import '../logic/loans.dart';
import 'items_controller.dart';
import 'loans_store.dart';
import 'settings_controller.dart';

/// Met un tableau d'amortissement dans les crédits : le crédit de même nom et de même mois de fin
/// est mis à jour, sinon un nouveau est créé. Renvoie faux quand rien ne change. L'annulation est
/// ajoutée à [pUndo].
Future<bool> fillLoan(
  SettingsController pSettings,
  LoanSchedule pSchedule,
  String pOwnerId,
  String pNewId,
  List<Future<void> Function()>? pUndo,
) async {
  final vEnd = DateTime(
    pSchedule.firstPayment.year,
    pSchedule.firstPayment.month + pSchedule.months - 1,
  );
  final vOld = pSettings.loans
      .where((pLoan) => pLoan.name == pSchedule.name && pLoan.endMonth == vEnd)
      .firstOrNull;
  if (vOld != null &&
      vOld.principalCents == pSchedule.principalCents &&
      vOld.rateBp == pSchedule.rateBp &&
      vOld.months == pSchedule.months &&
      vOld.firstPayment == pSchedule.firstPayment &&
      vOld.insuranceCents == pSchedule.insuranceCents) {
    return false;
  }
  final vLoan = Loan(
    id: vOld?.id ?? pNewId,
    name: pSchedule.name,
    principalCents: pSchedule.principalCents,
    rateBp: pSchedule.rateBp,
    months: pSchedule.months,
    firstPayment: pSchedule.firstPayment,
    ownerId: vOld?.ownerId ?? pOwnerId,
    rentalUnitId: vOld?.rentalUnitId ?? '',
    insuranceCents: pSchedule.insuranceCents,
    fileFeesCents: vOld?.fileFeesCents ?? 0,
    insuranceEnd: vOld?.insuranceEnd,
  );
  await pSettings.setLoan(vLoan);
  pUndo?.add(() => vOld == null ? pSettings.removeLoan(vLoan.id) : pSettings.setLoan(vOld));

  return true;
}

/// Reprend les frais de dossier et la fin d'assurance lus d'une offre de prêt dans le crédit de même
/// capital (ou le seul crédit quand le capital n'est pas lu). Rien n'est créé : sans crédit sûr, rien
/// ne change. Renvoie faux quand rien ne change.
Future<bool> fillLoanContract(
  SettingsController pSettings,
  LoanContract pContract,
  List<Future<void> Function()>? pUndo, {
  ItemsController? pItems,
  String Function(String)? pEndName,
}) async {
  final vPrincipal = pContract.principalCents;
  final vCandidates = vPrincipal == null
      ? pSettings.loans.toList()
      : pSettings.loans.where((pLoan) => pLoan.principalCents == vPrincipal).toList();
  if (vCandidates.length != 1) {
    return false;
  }
  final vOld = vCandidates.single;
  final vNew = vOld.withContract(
    pFileFeesCents: pContract.fileFeesCents,
    pInsuranceEnd: pContract.insuranceEnd,
  );
  if (vNew.fileFeesCents == vOld.fileFeesCents && vNew.insuranceEnd == vOld.insuranceEnd) {
    return false;
  }
  await pSettings.setLoan(vNew);
  pUndo?.add(() => pSettings.setLoan(vOld));
  final vEnd = vNew.insuranceEnd;
  if (pItems != null && pEndName != null && vEnd != null && vEnd != vOld.insuranceEnd) {
    await _addInsuranceEnd(pItems, pEndName(vNew.name), vEnd, pUndo);
  }

  return true;
}

/// Un rappel de fin d'assurance emprunteur : une garantie qui finit à [pEnd], rappelée trois mois et
/// un mois avant. Rien quand la date est passée ou qu'un rappel du même nom existe déjà.
Future<void> _addInsuranceEnd(
  ItemsController pItems,
  String pName,
  DateTime pEnd,
  List<Future<void> Function()>? pUndo,
) async {
  if (daysUntil(pEnd, pItems.now) < 0 || pItems.allItems.any((pOne) => pOne.name == pName)) {
    return;
  }
  final vItem = JalonItem(
    id: pItems.newId(),
    family: DueFamily.warranty,
    name: pName,
    remindDays: const [90, 30],
    purchased: DateTime(pEnd.year - 1, pEnd.month, pEnd.day),
    warrantyMonths: 12,
  );
  await pItems.save(vItem);
  pUndo?.add(() => pItems.remove(vItem.id));
}

/// La prochaine échéance annuelle à partir de [pNow] (aujourd'hui compris).
DateTime nextAnnualDate(int pMonth, int pDay, DateTime pNow) {
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  final vThisYear = DateTime(pNow.year, pMonth, pDay);

  return vThisYear.isBefore(vToday) ? DateTime(pNow.year + 1, pMonth, pDay) : vThisYear;
}

/// Met l'assurance habitation lue dans les abonnements : l'abonnement dont le nom parle d'habitation
/// est mis à jour (cotisation annuelle, échéance), sinon un abonnement [pName] est créé. Renvoie
/// faux quand rien ne change.
/// Préavis proposé pour une assurance habitation lue sur un contrat : deux mois avant l'échéance,
/// pour penser à la résiliation ou à la mise en concurrence.
const homeInsuranceNoticeDays = 60;

Future<bool> fillHomeInsurance(
  ItemsController pItems,
  HomeInsurance pInsurance,
  String pName,
  List<Future<void> Function()>? pUndo,
) async {
  final vRenewal = nextAnnualDate(pInsurance.month, pInsurance.day, pItems.now);
  final vFound = [
    for (final vItem in pItems.allItems)
      if (vItem.family == DueFamily.subscription &&
          !vItem.stopped &&
          vItem.name.toLowerCase().contains('habitation'))
        vItem,
  ];
  if (vFound.length > 1) {
    return false;
  }
  if (vFound.length == 1) {
    final vOld = vFound.single;
    if (vOld.amountCents == pInsurance.annualCents &&
        vOld.period == BillingPeriod.yearly &&
        vOld.renewal == vRenewal &&
        vOld.noticeDays != null) {
      return false;
    }
    await pItems.save(
      vOld.copyWith(
        amountCents: pInsurance.annualCents,
        period: BillingPeriod.yearly,
        renewal: vRenewal,
        noticeDays: vOld.noticeDays ?? homeInsuranceNoticeDays,
      ),
    );
    pUndo?.add(() => pItems.save(vOld));

    return true;
  }
  final vNew = JalonItem(
    id: pItems.newId(),
    family: DueFamily.subscription,
    name: pName,
    amountCents: pInsurance.annualCents,
    period: BillingPeriod.yearly,
    renewal: vRenewal,
    noticeDays: homeInsuranceNoticeDays,
  );
  await pItems.save(vNew);
  pUndo?.add(() => pItems.remove(vNew.id));

  return true;
}
