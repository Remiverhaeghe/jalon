import 'item.dart';
import 'payslips.dart';

/// Un bulletin saisi, rangé dans les réglages sous forme de JSON.
Map<String, Object?> payslipToJson(PayslipFacts pSlip) => {
  'period': dateToJson(pSlip.period),
  if (pSlip.baseCents != null) 'base': pSlip.baseCents,
  if (pSlip.rateTenThousandths != null) 'rate': pSlip.rateTenThousandths,
  if (pSlip.ownerId.isNotEmpty) 'owner': pSlip.ownerId,
  if (pSlip.bonusCents != 0) 'bonus': pSlip.bonusCents,
  if (pSlip.profitShareCents != 0) 'profitShare': pSlip.profitShareCents,
  if (pSlip.leavePrevAcquired != null) 'prevAcquired': pSlip.leavePrevAcquired,
  if (pSlip.leavePrevTaken != null) 'prevTaken': pSlip.leavePrevTaken,
  if (pSlip.leavePrevBalance != null) 'prevBalance': pSlip.leavePrevBalance,
  if (pSlip.leaveCurAcquired != null) 'curAcquired': pSlip.leaveCurAcquired,
  if (pSlip.leaveCurTaken != null) 'curTaken': pSlip.leaveCurTaken,
  if (pSlip.leaveCurBalance != null) 'curBalance': pSlip.leaveCurBalance,
  if (pSlip.netCents != null) 'net': pSlip.netCents,
  if (pSlip.grossCents != null) 'gross': pSlip.grossCents,
  if (pSlip.taxableCents != null) 'taxable': pSlip.taxableCents,
  if (pSlip.employerCostCents != null) 'cost': pSlip.employerCostCents,
  if (pSlip.yearGrossCents != null) 'yearGross': pSlip.yearGrossCents,
  if (pSlip.yearTaxableCents != null) 'yearTaxable': pSlip.yearTaxableCents,
  if (pSlip.netBeforeTaxCents != null) 'netBeforeTax': pSlip.netBeforeTaxCents,
  if (pSlip.activityPercent != null) 'activity': pSlip.activityPercent,
  if (pSlip.withholdingPermille != null) 'withholding': pSlip.withholdingPermille,
  if (pSlip.smicPercent != null) 'smic': pSlip.smicPercent,
};

/// Relit un bulletin ; null quand le mois est illisible.
PayslipFacts? payslipFromJson(Object? pJson) {
  if (pJson is! Map<String, Object?>) {
    return null;
  }
  final vPeriod = dateFromJson(pJson['period']);
  if (vPeriod == null) {
    return null;
  }
  int? number(String pKey) => pJson[pKey] is int ? pJson[pKey]! as int : null;

  return PayslipFacts(
    period: DateTime(vPeriod.year, vPeriod.month),
    baseCents: number('base'),
    rateTenThousandths: number('rate'),
    bonusCents: number('bonus') ?? 0,
    profitShareCents: number('profitShare') ?? 0,
    leavePrevAcquired: number('prevAcquired'),
    leavePrevTaken: number('prevTaken'),
    leavePrevBalance: number('prevBalance'),
    leaveCurAcquired: number('curAcquired'),
    leaveCurTaken: number('curTaken'),
    leaveCurBalance: number('curBalance'),
    netCents: number('net'),
    grossCents: number('gross'),
    taxableCents: number('taxable'),
    employerCostCents: number('cost'),
    yearGrossCents: number('yearGross'),
    yearTaxableCents: number('yearTaxable'),
    netBeforeTaxCents: number('netBeforeTax'),
    activityPercent: number('activity'),
    withholdingPermille: number('withholding'),
    smicPercent: number('smic'),
    ownerId: pJson['owner'] is String ? pJson['owner']! as String : '',
  );
}

/// Liste de bulletins relue d'un réglage ; ce qui est abîmé est laissé de côté, un mois n'est
/// gardé qu'une fois par profil (le dernier lu).
List<PayslipFacts> payslipsFromJson(Object? pJson) {
  final vByMonth = <(DateTime, String), PayslipFacts>{};
  if (pJson is List) {
    for (final vRaw in pJson) {
      if (payslipFromJson(vRaw) case final PayslipFacts vSlip) {
        vByMonth[(vSlip.period, vSlip.ownerId)] = vSlip;
      }
    }
  }

  return vByMonth.values.toList()..sort((pA, pB) {
    final vByPeriod = pA.period.compareTo(pB.period);

    return vByPeriod != 0 ? vByPeriod : pA.ownerId.compareTo(pB.ownerId);
  });
}

List<Object?> payslipsToJson(List<PayslipFacts> pSlips) => [
  for (final vSlip in pSlips) payslipToJson(vSlip),
];

/// Valeur décimale saisie « 14,58 » ou « 14.58 » en centièmes (1458) ; null quand ce n'est pas un
/// nombre positif ou nul.
int? parseCenti(String pText) => _scaled(pText, 100);

/// Taux horaire saisi en euros (« 14,3562 ») en dix-millièmes d'euro.
int? parseTenThousandths(String pText) => _scaled(pText, 10000);

int? _scaled(String pText, int pFactor) {
  final vText = pText.trim().replaceAll(',', '.').replaceAll(RegExp(r'\s'), '');
  final vValue = double.tryParse(vText);
  if (vValue == null || vValue < 0 || !vValue.isFinite) {
    return null;
  }

  return (vValue * pFactor).round();
}

/// Centièmes de jour en texte : 1458 devient « 14,58 » en français, « 14.58 » sinon.
String formatDays(int pCenti, {String pLanguage = 'fr'}) {
  final vText = (pCenti / 100).toStringAsFixed(2);

  return pLanguage == 'fr' ? vText.replaceAll('.', ',') : vText;
}

/// Écart en centièmes de pour cent en texte : 518 devient « 5,18 » en français.
String formatPercent(int pHundredths, {String pLanguage = 'fr'}) =>
    formatDays(pHundredths, pLanguage: pLanguage);
