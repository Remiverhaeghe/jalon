/// Crédits suivis à la main : capital restant, intérêts déjà payés, date de fin, et deux simulations
/// (remboursement anticipé, rachat à un autre taux). Tout en centimes, taux en points de base
/// (1 % = 100) ; les assurances et frais du contrat ne sont pas comptés.
library;

import 'dart:math' as math;

import 'item.dart';

class Loan {
  const Loan({
    required this.id,
    required this.name,
    required this.principalCents,
    required this.rateBp,
    required this.months,
    required this.firstPayment,
    this.ownerId = '',
    this.rentalUnitId = '',
    this.insuranceCents = 0,
    this.fileFeesCents = 0,
    this.insuranceEnd,
  });

  final String id;
  final String name;

  /// Capital emprunté.
  final int principalCents;

  /// Taux annuel en points de base : 350 pour 3,5 %.
  final int rateBp;

  /// Durée totale en mois.
  final int months;

  /// Date de la première mensualité ; les suivantes tombent le même jour de chaque mois.
  final DateTime firstPayment;

  /// Profil à qui appartient le crédit ; vide pour « moi ».
  final String ownerId;

  /// Logement loué que ce crédit a financé ; vide sans lien. Ses intérêts se reprennent dans ses
  /// dépenses.
  final String rentalUnitId;

  /// Total de l'assurance et des frais du prêt sur toute sa durée, lu du tableau d'amortissement ;
  /// 0 quand il n'est pas connu.
  final int insuranceCents;

  /// Frais de dossier payés à la mise en place du prêt, lus de l'offre ; 0 quand ils ne sont pas connus.
  final int fileFeesCents;

  /// Date où l'assurance emprunteur s'arrête, lue de l'offre ; null quand elle n'est pas connue.
  final DateTime? insuranceEnd;

  Loan withRentalUnit(String pUnitId) => Loan(
    id: id,
    name: name,
    principalCents: principalCents,
    rateBp: rateBp,
    months: months,
    firstPayment: firstPayment,
    ownerId: ownerId,
    rentalUnitId: pUnitId,
    insuranceCents: insuranceCents,
    fileFeesCents: fileFeesCents,
    insuranceEnd: insuranceEnd,
  );

  /// Ce crédit avec les frais de dossier et la fin d'assurance lus de son offre de prêt.
  Loan withContract({int? pFileFeesCents, DateTime? pInsuranceEnd}) => Loan(
    id: id,
    name: name,
    principalCents: principalCents,
    rateBp: rateBp,
    months: months,
    firstPayment: firstPayment,
    ownerId: ownerId,
    rentalUnitId: rentalUnitId,
    insuranceCents: insuranceCents,
    fileFeesCents: pFileFeesCents ?? fileFeesCents,
    insuranceEnd: pInsuranceEnd ?? insuranceEnd,
  );

  /// Mensualité, arrondie au centime ; le dernier mois absorbe l'écart d'arrondi.
  int get paymentCents => paymentFor(principalCents, rateBp, months);

  /// Mois de la dernière mensualité, ramené au premier du mois.
  DateTime get endMonth => DateTime(firstPayment.year, firstPayment.month + months - 1);

  /// Nombre de mensualités déjà passées au jour [pNow].
  int paidCount(DateTime pNow) {
    final vMonths = (pNow.year * 12 + pNow.month) - (firstPayment.year * 12 + firstPayment.month);
    final vPaid = vMonths + (pNow.day >= firstPayment.day ? 1 : 0);

    return vPaid.clamp(0, months);
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'principal': principalCents,
    'rate': rateBp,
    'months': months,
    'first': dateToJson(firstPayment),
    if (ownerId.isNotEmpty) 'owner': ownerId,
    if (rentalUnitId.isNotEmpty) 'unit': rentalUnitId,
    if (insuranceCents > 0) 'ins': insuranceCents,
    if (fileFeesCents > 0) 'file': fileFeesCents,
    if (insuranceEnd != null) 'insend': dateToJson(insuranceEnd!),
  };

  static Loan? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vName = pJson['name'];
    final vPrincipal = pJson['principal'];
    final vRate = pJson['rate'];
    final vMonths = pJson['months'];
    final vFirst = dateFromJson(pJson['first']);
    if (vId is! String ||
        vName is! String ||
        vPrincipal is! int ||
        vPrincipal <= 0 ||
        vRate is! int ||
        vRate < 0 ||
        vMonths is! int ||
        vMonths <= 0 ||
        vFirst == null) {
      return null;
    }

    return Loan(
      id: vId,
      name: vName,
      principalCents: vPrincipal,
      rateBp: vRate,
      months: vMonths,
      firstPayment: vFirst,
      ownerId: pJson['owner'] is String ? (pJson['owner']! as String) : '',
      rentalUnitId: pJson['unit'] is String ? (pJson['unit']! as String) : '',
      insuranceCents: pJson['ins'] is int ? pJson['ins']! as int : 0,
      fileFeesCents: pJson['file'] is int ? pJson['file']! as int : 0,
      insuranceEnd: dateFromJson(pJson['insend']),
    );
  }
}

List<Loan> loansFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (Loan.fromJson(vRaw) case final Loan vOne) vOne,
];

List<Object?> loansToJson(List<Loan> pLoans) => [for (final vOne in pLoans) vOne.toJson()];

/// Mensualité d'un capital [pPrincipalCents] au taux [pRateBp] sur [pMonths] mois.
int paymentFor(int pPrincipalCents, int pRateBp, int pMonths) {
  if (pMonths <= 0) {
    return pPrincipalCents;
  }
  final vRate = pRateBp / 10000 / 12;
  if (vRate == 0) {
    return (pPrincipalCents / pMonths).round();
  }

  return (pPrincipalCents * vRate / (1 - math.pow(1 + vRate, -pMonths))).round();
}

/// Où en est un crédit : capital restant dû, intérêts déjà payés, intérêts à venir et mensualités
/// restantes.
class LoanState {
  const LoanState({
    required this.remainingCents,
    required this.interestPaidCents,
    required this.interestLeftCents,
    required this.paymentsLeft,
  });

  final int remainingCents;
  final int interestPaidCents;
  final int interestLeftCents;
  final int paymentsLeft;

  bool get finished => paymentsLeft == 0;
}

/// Passe [pCount] mensualités sur un capital et cumule les intérêts : (capital restant, intérêts).
(int, int) _run(int pBalance, int pRateBp, int pPayment, int pCount) {
  var vBalance = pBalance;
  var vInterest = 0;
  for (var vIndex = 0; vIndex < pCount && vBalance > 0; vIndex++) {
    final vMonthInterest = (vBalance * pRateBp / 10000 / 12).round();
    vInterest += vMonthInterest;
    vBalance = vBalance + vMonthInterest - pPayment;
    if (vBalance < 0) {
      vBalance = 0;
    }
  }

  return (vBalance, vInterest);
}

/// L'état de [pLoan] au jour [pNow]. Au terme, le capital restant est nul.
LoanState loanState(Loan pLoan, DateTime pNow) {
  final vPaid = pLoan.paidCount(pNow);
  final vNow = _run(pLoan.principalCents, pLoan.rateBp, pLoan.paymentCents, vPaid);
  final vLeft = pLoan.months - vPaid;
  final vRest = _run(vNow.$1, pLoan.rateBp, pLoan.paymentCents, vLeft);

  return LoanState(
    remainingCents: vLeft == 0 ? 0 : vNow.$1,
    interestPaidCents: vNow.$2,
    interestLeftCents: vRest.$2,
    paymentsLeft: vLeft,
  );
}

/// Les intérêts payés par [pLoan] pendant l'année [pYear] : ce qu'il y a à reporter sur la déclaration
/// des revenus fonciers pour un logement loué (ligne 250 de la 2044).
int loanInterestInYear(Loan pLoan, int pYear) =>
    loanState(pLoan, DateTime(pYear, 12, 31)).interestPaidCents -
    loanState(pLoan, DateTime(pYear - 1, 12, 31)).interestPaidCents;

/// Résultat d'un remboursement anticipé en gardant la même mensualité.
class EarlyRepayment {
  const EarlyRepayment({
    required this.monthsSaved,
    required this.interestSavedCents,
    required this.newPaymentsLeft,
  });

  final int monthsSaved;
  final int interestSavedCents;
  final int newPaymentsLeft;
}

/// Ce que donne le versement de [pLumpCents] au jour [pNow], en gardant la mensualité : mois en
/// moins et intérêts économisés. Null quand le crédit est fini ou la somme nulle.
EarlyRepayment? earlyRepayment(Loan pLoan, DateTime pNow, int pLumpCents) {
  final vState = loanState(pLoan, pNow);
  if (vState.finished || pLumpCents <= 0) {
    return null;
  }
  final vBalance = vState.remainingCents - pLumpCents;
  if (vBalance <= 0) {
    return EarlyRepayment(
      monthsSaved: vState.paymentsLeft,
      interestSavedCents: vState.interestLeftCents,
      newPaymentsLeft: 0,
    );
  }
  var vCount = 0;
  var vLeft = vBalance;
  var vInterest = 0;
  while (vLeft > 0 && vCount < vState.paymentsLeft) {
    final vStep = _run(vLeft, pLoan.rateBp, pLoan.paymentCents, 1);
    vInterest += vStep.$2;
    vLeft = vStep.$1;
    vCount++;
  }

  return EarlyRepayment(
    monthsSaved: vState.paymentsLeft - vCount,
    interestSavedCents: vState.interestLeftCents - vInterest,
    newPaymentsLeft: vCount,
  );
}

/// Résultat d'un rachat au taux [newRateBp] sur la durée restante.
class Refinance {
  const Refinance({
    required this.newPaymentCents,
    required this.gainCents,
    required this.paymentDeltaCents,
  });

  final int newPaymentCents;

  /// Intérêts économisés moins les frais ; négatif quand le rachat coûte plus qu'il ne rapporte.
  final int gainCents;

  /// Nouvelle mensualité moins l'ancienne (négatif : on paie moins chaque mois).
  final int paymentDeltaCents;
}

/// Ce que donnerait un rachat de ce qui reste dû à [pNewRateBp] sur la durée restante, avec
/// [pFeesCents] de frais. Null quand le crédit est fini.
Refinance? refinance(Loan pLoan, DateTime pNow, int pNewRateBp, {int pFeesCents = 0}) {
  final vState = loanState(pLoan, pNow);
  if (vState.finished) {
    return null;
  }
  final vPayment = paymentFor(vState.remainingCents, pNewRateBp, vState.paymentsLeft);
  final vNewInterest = _run(vState.remainingCents, pNewRateBp, vPayment, vState.paymentsLeft).$2;

  return Refinance(
    newPaymentCents: vPayment,
    gainCents: vState.interestLeftCents - vNewInterest - pFeesCents,
    paymentDeltaCents: vPayment - pLoan.paymentCents,
  );
}
