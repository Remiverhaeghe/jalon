import 'due.dart';
import 'item.dart';

/// Horizon des projections de coût et d'économie, en années.
const costHorizonYears = 10;

/// Coût d'une année d'un abonnement, en centimes, qu'il soit en cours ou résilié ; 0 sans montant.
int subscriptionYearlyCents(JalonItem pItem) {
  final vAmount = pItem.amountCents;
  final vPeriod = pItem.period;
  if (pItem.family != DueFamily.subscription || vAmount == null || vPeriod == null) {
    return 0;
  }

  return vAmount * (12 ~/ vPeriod.months);
}

/// Ce que les abonnements résiliés ne coûtent plus, par an, en centimes.
int savedYearlyCents(Iterable<JalonItem> pItems) {
  var rTotal = 0;
  for (final vItem in pItems) {
    if (vItem.stopped) {
      rTotal += subscriptionYearlyCents(vItem);
    }
  }

  return rTotal;
}

/// Un mois moyen d'un total annuel, arrondi au centime.
int perMonthCents(int pYearlyCents) => (pYearlyCents / 12).round();

/// Un total annuel projeté sur [costHorizonYears] ans, sans hausse de prix.
int overHorizonCents(int pYearlyCents) => pYearlyCents * costHorizonYears;

/// Coût d'une année des abonnements en cours, en centimes : chaque paiement multiplié par le
/// nombre de paiements dans l'année. Avec [pNow], les abonnements suspendus ce jour-là sont écartés.
int yearlyCents(Iterable<JalonItem> pItems, {DateTime? pNow}) {
  var rTotal = 0;
  for (final vItem in pItems) {
    if (vItem.stopped || (pNow != null && vItem.isPaused(pNow))) {
      continue;
    }
    rTotal += subscriptionYearlyCents(vItem);
  }

  return rTotal;
}

/// Coût d'un mois moyen, arrondi au centime : le total de l'année divisé par douze.
int monthlyCents(Iterable<JalonItem> pItems, {DateTime? pNow}) =>
    perMonthCents(yearlyCents(pItems, pNow: pNow));

/// Coût annuel estimé des entretiens en cours : le coût moyen d'un passage, d'après l'historique,
/// ramené à un an selon le rythme. Un entretien sans coût noté ne compte pas.
int upkeepYearlyCents(Iterable<JalonItem> pItems) {
  var rTotal = 0.0;
  for (final vItem in pItems) {
    final vEvery = vItem.everyMonths;
    if (vItem.stopped || vItem.family != DueFamily.upkeep || vEvery == null || vEvery <= 0) {
      continue;
    }
    final vCosts = [
      for (final vEntry in vItem.history)
        if (vEntry.costCents != null) vEntry.costCents!,
    ];
    if (vCosts.isEmpty) {
      continue;
    }
    rTotal += vCosts.reduce((pA, pB) => pA + pB) / vCosts.length * 12 / vEvery;
  }

  return rTotal.round();
}

/// Quand c'est vrai, tous les montants s'affichent masqués (« ••• € »), pour montrer l'écran sans
/// dévoiler ses comptes.
bool hideAmounts = false;

/// Montant lisible : « 1 138,44 € » en français, « €1,138.44 » sinon ; « ••• € » quand les montants
/// sont masqués.
String formatMoney(int pCents, {String pLanguage = 'fr'}) {
  if (hideAmounts) {
    return pLanguage == 'fr' ? '••• €' : '€•••';
  }
  final vAbs = pCents.abs();
  final vFrench = pLanguage == 'fr';
  final vDigits = (vAbs ~/ 100).toString();
  final vGrouped = StringBuffer();
  for (var vIndex = 0; vIndex < vDigits.length; vIndex++) {
    if (vIndex > 0 && (vDigits.length - vIndex) % 3 == 0) {
      vGrouped.write(vFrench ? ' ' : ',');
    }
    vGrouped.write(vDigits[vIndex]);
  }
  final vDecimals = (vAbs % 100).toString().padLeft(2, '0');
  final vNumber = '$vGrouped${vFrench ? ',' : '.'}$vDecimals';
  final vSign = pCents < 0 ? '-' : '';

  return vFrench ? '$vSign$vNumber €' : '$vSign€$vNumber';
}

/// Lit un montant saisi (« 38,40 », « 38.4 », « 38 ») en centimes ; null quand ce n'en est pas un.
int? parseCents(String pText) {
  final vMatch = RegExp(r'^(\d+)(?:[.,](\d{1,2}))?$').firstMatch(pText.trim());
  if (vMatch == null) {
    return null;
  }
  final vDecimals = (vMatch[2] ?? '').padRight(2, '0');

  return int.parse(vMatch[1]!) * 100 + int.parse(vDecimals.isEmpty ? '0' : vDecimals);
}

/// Coût d'une année par groupe (une voiture, la maison) : abonnements en cours et entretien estimé
/// d'après l'historique, du plus cher au moins cher. Les éléments sans groupe ne comptent pas.
Map<String, int> yearlyByGroup(Iterable<JalonItem> pItems, {DateTime? pNow}) {
  final vTotals = <String, int>{};
  for (final vItem in pItems) {
    if (vItem.group.isEmpty) {
      continue;
    }
    final vCost = yearlyCents([vItem], pNow: pNow) + upkeepYearlyCents([vItem]);
    vTotals[vItem.group] = (vTotals[vItem.group] ?? 0) + vCost;
  }
  final vKeys = vTotals.keys.toList()..sort((pA, pB) => vTotals[pB]!.compareTo(vTotals[pA]!));

  return {for (final vKey in vKeys) vKey: vTotals[vKey]!};
}
