/// Où placer l'argent qui dort sur le compte courant : ce qu'il faut garder de côté pour vivre, ce
/// qui peut être placé, et ce que rapporterait chaque placement selon son taux et son plafond.
/// C'est une simulation chiffrée, pas un conseil en investissement : les taux se règlent à la main.
library;

/// Les placements comparés, du plus accessible au plus long.
enum SavingsProduct { livretA, ldds, lep, pel, lifeInsurance }

/// Un placement : [rateBp] en points de base (1 % = 100), [ceilingCents] plafond de versement
/// (null sans plafond), [lockedYears] durée avant de pouvoir reprendre l'argent sans pénalité.
class RateOption {
  const RateOption({
    required this.product,
    required this.rateBp,
    this.ceilingCents,
    this.lockedYears = 0,
  });

  final SavingsProduct product;
  final int rateBp;
  final int? ceilingCents;
  final int lockedYears;

  RateOption withRate(int pRateBp) => RateOption(
    product: product,
    rateBp: pRateBp,
    ceilingCents: ceilingCents,
    lockedYears: lockedYears,
  );
}

/// Taux relevés en décembre 2026 (Livret A, LDDS, LEP, PEL ouvert en 2026, fonds euros moyens) ;
/// ils changent le 1er février, d'où le réglage à la main.
const defaultRates = [
  RateOption(product: SavingsProduct.livretA, rateBp: 170, ceilingCents: 2295000),
  RateOption(product: SavingsProduct.ldds, rateBp: 170, ceilingCents: 1200000),
  RateOption(product: SavingsProduct.lep, rateBp: 250, ceilingCents: 1000000),
  RateOption(product: SavingsProduct.pel, rateBp: 200, ceilingCents: 6120000, lockedYears: 4),
  RateOption(product: SavingsProduct.lifeInsurance, rateBp: 260, lockedYears: 8),
];

/// Le produit que le nom d'un compte annonce (« Livret A », « LDDS », « LEP », « PEL », « assurance
/// vie ») ; null pour un autre compte.
SavingsProduct? productOfName(String pName) {
  final vName = ' ${pName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9àâçéèêëîïôûùü]+'), ' ')} ';
  if (vName.contains(' livret a ')) {
    return SavingsProduct.livretA;
  }
  if (vName.contains(' ldds ') || vName.contains(' ldd ')) {
    return SavingsProduct.ldds;
  }
  if (vName.contains(' lep ')) {
    return SavingsProduct.lep;
  }
  if (vName.contains(' pel ')) {
    return SavingsProduct.pel;
  }
  if (vName.contains(' assurance vie ')) {
    return SavingsProduct.lifeInsurance;
  }

  return null;
}

/// Une ligne du plan : [putCents] à placer dans [product], [yearlyGainCents] d'intérêts par an.
typedef PlacementLine = ({SavingsProduct product, int putCents, int yearlyGainCents});

/// Le plan : le solde, ce qu'on garde, ce qui est à placer, les lignes et le gain annuel.
class PlacementPlan {
  const PlacementPlan({
    required this.balanceCents,
    required this.keepCents,
    required this.idleCents,
    required this.lines,
    required this.leftCents,
  });

  final int balanceCents;

  /// À garder sur le compte courant.
  final int keepCents;

  /// Ce qui peut être placé : solde moins ce qu'on garde.
  final int idleCents;

  final List<PlacementLine> lines;

  /// Ce qui ne trouve pas de place (plafonds atteints).
  final int leftCents;

  int get yearlyGainCents => lines.fold(0, (pSum, pLine) => pSum + pLine.yearlyGainCents);
}

/// Le plan pour [pBalanceCents] sur le compte courant en gardant [pBufferMonths] mois de dépenses
/// ([pMonthlySpentCents]). Les placements disponibles (Livret A, LDDS, LEP si [pLepEligible]) se
/// remplissent d'abord, du meilleur taux au moins bon, dans la limite de leur plafond moins ce qui
/// y est déjà ([pHeld]) ; le reste va au long terme (PEL, assurance vie) quand [pLongTerm].
PlacementPlan placementPlan({
  required int pBalanceCents,
  required int pMonthlySpentCents,
  required Map<SavingsProduct, int> pHeld,
  List<RateOption> pRates = defaultRates,
  bool pLepEligible = false,
  bool pLongTerm = false,
  int pBufferMonths = 2,
}) {
  final vKeep = (pMonthlySpentCents * pBufferMonths).clamp(
    0,
    pBalanceCents < 0 ? 0 : pBalanceCents,
  );
  final vIdle = pBalanceCents - vKeep > 0 ? pBalanceCents - vKeep : 0;
  final vOrdered = [
    for (final vRate in pRates)
      if ((vRate.lockedYears == 0 && (vRate.product != SavingsProduct.lep || pLepEligible)) ||
          (pLongTerm && vRate.lockedYears > 0))
        vRate,
  ]..sort((pA, pB) => pB.rateBp.compareTo(pA.rateBp));
  var vLeft = vIdle;
  final vLines = <PlacementLine>[];
  for (final vRate in vOrdered) {
    if (vLeft <= 0) {
      break;
    }
    final vRoom = vRate.ceilingCents == null
        ? vLeft
        : (vRate.ceilingCents! - (pHeld[vRate.product] ?? 0)).clamp(0, vLeft);
    if (vRoom <= 0) {
      continue;
    }
    vLines.add((
      product: vRate.product,
      putCents: vRoom,
      yearlyGainCents: (vRoom * vRate.rateBp / 10000).round(),
    ));
    vLeft -= vRoom;
  }

  return PlacementPlan(
    balanceCents: pBalanceCents,
    keepCents: vKeep,
    idleCents: vIdle,
    lines: vLines,
    leftCents: vLeft,
  );
}

/// Ce que devient [pCents] placé à [pRateBp] au bout de [pYears] ans, intérêts réinvestis chaque
/// année, arrondi au centime.
int compoundedCents(int pCents, int pRateBp, int pYears) {
  var rValue = pCents.toDouble();
  for (var vYear = 0; vYear < pYears; vYear++) {
    rValue *= 1 + pRateBp / 10000;
  }

  return rValue.round();
}
