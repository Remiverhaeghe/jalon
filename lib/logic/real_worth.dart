/// Ce qu'on a vraiment : la valeur d'un placement moins l'impôt et les frais qu'un retrait
/// coûterait, et si le placement rapporte plus qu'il ne coûte. Estimation sur les repères courants
/// (prélèvements sociaux 17,2 %, prélèvement forfaitaire 30 %, assurance vie après 8 ans à 7,5 %
/// après 4 600 € d'abattement, PEA après 5 ans) : pas un calcul d'impôt.
library;

import 'dart:math' as math;

import 'net_worth.dart';

/// Ce que Rémi sait de ce que coûte un placement : l'organisme, ce qui a été versé et les frais.
class HoldingCosts {
  const HoldingCosts({
    required this.holdingId,
    this.organization = '',
    this.investedCents = 0,
    this.annualFeeBp = 0,
    this.entryFeesCents = 0,
    this.brokerageCents = 0,
    this.euroCents = 0,
    this.unitsCents = 0,
    this.ticker = '',
    this.sharesMilli = 0,
  });

  final String holdingId;

  /// Banque ou organisme qui tient le placement.
  final String organization;

  /// Total versé depuis l'ouverture ; 0 quand on ne le sait pas.
  final int investedCents;

  /// Frais de gestion annuels en points de base : 80 pour 0,8 %.
  final int annualFeeBp;

  /// Frais d'entrée déjà payés, tous versements réunis.
  final int entryFeesCents;

  /// Frais de courtage et droits de garde déjà payés.
  final int brokerageCents;

  /// Répartition du contrat entre fonds en euros et unités de compte ; 0 quand elle n'est pas connue.
  final int euroCents;
  final int unitsCents;

  /// Part du fonds en euros en pour cent ; null sans répartition connue.
  int? get euroPercent =>
      euroCents + unitsCents <= 0 ? null : (euroCents * 100 / (euroCents + unitsCents)).round();

  /// Code du titre pour lire son cours, et nombre de parts en millièmes ; vides sans suivi.
  final String ticker;
  final int sharesMilli;

  Map<String, Object?> toJson() => {
    'id': holdingId,
    if (organization.isNotEmpty) 'org': organization,
    if (investedCents != 0) 'invested': investedCents,
    if (annualFeeBp != 0) 'fee': annualFeeBp,
    if (entryFeesCents != 0) 'entry': entryFeesCents,
    if (brokerageCents != 0) 'broker': brokerageCents,
    if (euroCents != 0) 'euro': euroCents,
    if (unitsCents != 0) 'units': unitsCents,
    if (ticker.isNotEmpty) 'ticker': ticker,
    if (sharesMilli != 0) 'shares': sharesMilli,
  };

  static HoldingCosts? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?> || pJson['id'] is! String) {
      return null;
    }
    int number(String pKey) => pJson[pKey] is int ? pJson[pKey]! as int : 0;

    return HoldingCosts(
      holdingId: pJson['id']! as String,
      organization: pJson['org'] is String ? pJson['org']! as String : '',
      investedCents: number('invested'),
      annualFeeBp: number('fee'),
      entryFeesCents: number('entry'),
      brokerageCents: number('broker'),
      euroCents: number('euro'),
      unitsCents: number('units'),
      ticker: pJson['ticker'] is String ? pJson['ticker']! as String : '',
      sharesMilli: number('shares'),
    );
  }
}

List<HoldingCosts> costsFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (HoldingCosts.fromJson(vRaw) case final HoldingCosts vOne) vOne,
];

List<Object?> costsToJson(List<HoldingCosts> pCosts) => [for (final vOne in pCosts) vOne.toJson()];

/// Est-ce que le placement rapporte plus qu'il ne coûte ?
enum Profitability { unknown, good, watch, bad }

class RealWorth {
  const RealWorth({
    required this.valueCents,
    required this.gainCents,
    required this.taxCents,
    required this.costsCents,
    required this.profitability,
    required this.known,
  });

  final int valueCents;

  /// Gain brut : valeur moins versements ; 0 sans versements connus.
  final int gainCents;

  /// Impôt et prélèvements d'un retrait total aujourd'hui.
  final int taxCents;

  /// Frais payés (entrée, courtage) et frais de gestion de la durée de détention.
  final int costsCents;
  final Profitability profitability;

  /// Faux quand les versements ne sont pas donnés : l'impôt n'est alors pas estimé.
  final bool known;

  int get netCents => valueCents - taxCents;
}

int _bp(int pCents, int pBp) => (pCents * pBp / 10000).round();

int _years(DateTime? pFrom, DateTime pNow) {
  if (pFrom == null) {
    return 0;
  }
  var vYears = pNow.year - pFrom.year;
  if (pNow.month < pFrom.month || (pNow.month == pFrom.month && pNow.day < pFrom.day)) {
    vYears--;
  }

  return vYears < 0 ? 0 : vYears;
}

/// Impôt d'un retrait total du placement [pHolding] de gain [pGainCents], ouvert le [pOpenedOn].
int withdrawalTaxCents(Holding pHolding, int pGainCents, DateTime? pOpenedOn, DateTime pNow) {
  if (pGainCents <= 0) {
    return 0;
  }
  final vYears = _years(pOpenedOn, pNow);

  return switch (placeOf(pHolding)) {
    HoldingPlace.bank => 0,
    HoldingPlace.employeeSavings => _bp(pGainCents, 1720),
    HoldingPlace.lifeInsurance =>
      vYears >= 8
          ? _bp(pGainCents, 1720) + _bp((pGainCents - 460000).clamp(0, pGainCents), 750)
          : _bp(pGainCents, 3000),
    HoldingPlace.stocks =>
      pHolding.name.toLowerCase().contains('pea') && vYears >= 5
          ? _bp(pGainCents, 1720)
          : _bp(pGainCents, 3000),
  };
}

/// Ce que vaut vraiment [pHolding] avec les coûts [pCosts] connus (null : rien de saisi).
RealWorth realWorth(Holding pHolding, HoldingCosts? pCosts, DateTime? pOpenedOn, DateTime pNow) {
  final vInvested = pCosts?.investedCents ?? 0;
  final vKnown = vInvested > 0;
  final vGain = vKnown ? pHolding.cents - vInvested : 0;
  final vTax = vKnown ? withdrawalTaxCents(pHolding, vGain, pOpenedOn, pNow) : 0;
  final vYears = _years(pOpenedOn, pNow);
  final vCosts = pCosts == null
      ? 0
      : pCosts.entryFeesCents +
            pCosts.brokerageCents +
            _bp(pHolding.cents, pCosts.annualFeeBp) * (vYears < 1 ? 1 : vYears);
  final Profitability vLevel;
  if (!vKnown || pCosts == null || vCosts == 0) {
    vLevel = Profitability.unknown;
  } else if (vGain <= 0) {
    vLevel = Profitability.bad;
  } else if (vCosts * 4 < vGain) {
    vLevel = Profitability.good;
  } else if (vCosts * 2 < vGain) {
    vLevel = Profitability.watch;
  } else {
    vLevel = Profitability.bad;
  }

  return RealWorth(
    valueCents: pHolding.cents,
    gainCents: vGain,
    taxCents: vTax,
    costsCents: vCosts,
    profitability: vLevel,
    known: vKnown,
  );
}

/// Les placements d'un même organisme réunis.
class OrganizationWorth {
  const OrganizationWorth({
    required this.name,
    required this.valueCents,
    required this.taxCents,
    required this.costsCents,
    required this.gainCents,
    required this.holdingIds,
  });

  /// Vide pour les placements sans organisme donné.
  final String name;
  final int valueCents;
  final int taxCents;
  final int costsCents;
  final int gainCents;
  final List<String> holdingIds;

  int get netCents => valueCents - taxCents;
}

/// Les organismes, du plus gros au plus petit ; [pOpened] donne la date d'ouverture d'un placement.
List<OrganizationWorth> byOrganization(
  Iterable<Holding> pHoldings,
  List<HoldingCosts> pCosts,
  DateTime? Function(Holding) pOpened,
  DateTime pNow,
) {
  final vGroups = <String, List<(Holding, RealWorth)>>{};
  for (final vHolding in pHoldings) {
    final vCost = pCosts.where((pOne) => pOne.holdingId == vHolding.id).firstOrNull;
    final vWorth = realWorth(vHolding, vCost, pOpened(vHolding), pNow);
    (vGroups[vCost?.organization ?? ''] ??= []).add((vHolding, vWorth));
  }
  final vOut = [
    for (final vEntry in vGroups.entries)
      OrganizationWorth(
        name: vEntry.key,
        valueCents: vEntry.value.fold(0, (pSum, pOne) => pSum + pOne.$2.valueCents),
        taxCents: vEntry.value.fold(0, (pSum, pOne) => pSum + pOne.$2.taxCents),
        costsCents: vEntry.value.fold(0, (pSum, pOne) => pSum + pOne.$2.costsCents),
        gainCents: vEntry.value.fold(0, (pSum, pOne) => pSum + pOne.$2.gainCents),
        holdingIds: [for (final vOne in vEntry.value) vOne.$1.id],
      ),
  ]..sort((pA, pB) => pB.valueCents.compareTo(pA.valueCents));

  return vOut;
}

/// Frais de gestion d'une année sur la valeur d'aujourd'hui ; 0 sans frais connus.
int yearlyFeeCents(Holding pHolding, HoldingCosts? pCosts) =>
    pCosts == null ? 0 : _bp(pHolding.cents, pCosts.annualFeeBp);

/// Frais de gestion à partir desquels le placement est signalé : 1 % par an.
const highFeeBp = 100;

/// Rendement moyen par an en points de base depuis l'ouverture, d'après le total versé et la valeur
/// d'aujourd'hui ; null sans versements, sans date d'ouverture ou avec moins d'un an.
int? annualReturnBp(Holding pHolding, HoldingCosts? pCosts, DateTime? pOpenedOn, DateTime pNow) {
  final vInvested = pCosts?.investedCents ?? 0;
  if (vInvested <= 0 || pOpenedOn == null) {
    return null;
  }
  final vYears = pNow.difference(pOpenedOn).inDays / 365.25;
  if (vYears < 1 || pHolding.cents <= 0) {
    return null;
  }

  return ((math.pow(pHolding.cents / vInvested, 1 / vYears) - 1) * 10000).round();
}

/// Un retrait partiel de [pAmountCents] : la part de gain qu'il contient, l'impôt qui s'y applique et
/// ce qui reste en main. Le gain d'un retrait est au prorata du gain du placement.
({int gainCents, int taxCents, int netCents})? partialWithdrawal(
  Holding pHolding,
  HoldingCosts? pCosts,
  DateTime? pOpenedOn,
  DateTime pNow,
  int pAmountCents,
) {
  final vInvested = pCosts?.investedCents ?? 0;
  if (vInvested <= 0 || pAmountCents <= 0 || pAmountCents > pHolding.cents) {
    return null;
  }
  final vTotalGain = pHolding.cents - vInvested;
  final vGain = vTotalGain <= 0 ? 0 : (pAmountCents * vTotalGain / pHolding.cents).round();
  final vTax = withdrawalTaxCents(pHolding, vGain, pOpenedOn, pNow);

  return (gainCents: vGain, taxCents: vTax, netCents: pAmountCents - vTax);
}

/// Frais de gestion annuels d'un ETF ordinaire, en points de base (0,2 %), pour comparer.
const etfFeeBp = 20;

/// Ce qu'on économiserait par an en passant à un ETF à [etfFeeBp] ; 0 quand les frais sont déjà
/// aussi bas, inconnus, ou que le placement n'est ni une assurance vie ni de la bourse.
int etfSavingCents(Holding pHolding, HoldingCosts? pCosts) {
  final vFee = pCosts?.annualFeeBp ?? 0;
  final vPlace = placeOf(pHolding);
  if (vFee <= etfFeeBp || (vPlace != HoldingPlace.lifeInsurance && vPlace != HoldingPlace.stocks)) {
    return 0;
  }

  return _bp(pHolding.cents, vFee - etfFeeBp);
}
