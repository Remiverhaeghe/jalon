/// Capacité d'emprunt : ce qu'on peut emprunter sans dépasser le taux d'endettement usuel, d'après les
/// revenus et les crédits en cours. Une estimation ; la banque décide.
library;

import 'dart:math' as math;

/// Part des revenus que les mensualités ne doivent pas dépasser, en pour cent (règle des 35 %).
const debtRatioPercent = 35;

/// Mensualité encore possible : [debtRatioPercent] % de [pIncomeCents] moins [pLoansCents] déjà dus
/// chaque mois, jamais négative.
int borrowingPayment(int pIncomeCents, int pLoansCents) =>
    math.max(0, pIncomeCents * debtRatioPercent ~/ 100 - pLoansCents);

/// Capital empruntable avec la mensualité [pPaymentCents] au taux [pRateBp] sur [pMonths] mois.
int borrowingCapital(int pPaymentCents, int pRateBp, int pMonths) {
  if (pPaymentCents <= 0 || pMonths <= 0) {
    return 0;
  }
  final vRate = pRateBp / 10000 / 12;
  if (vRate == 0) {
    return pPaymentCents * pMonths;
  }

  return (pPaymentCents * (1 - math.pow(1 + vRate, -pMonths)) / vRate).round();
}
