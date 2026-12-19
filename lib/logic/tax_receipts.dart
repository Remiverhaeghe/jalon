/// Reçus fiscaux de l'année : dons, emploi à domicile, garde d'enfant. Chaque famille donne droit à
/// une réduction ou à un crédit d'impôt, repris dans la déclaration de revenus. Les taux et plafonds
/// sont les repères courants (66 % des dons, 50 % de l'emploi à domicile jusqu'à 12 000 € et de la
/// garde d'enfant jusqu'à 3 500 €) : une estimation pour savoir à quoi s'attendre, pas un calcul
/// d'impôt (plafond de 20 % du revenu pour les dons, majorations selon la famille non pris en compte).
library;

import 'csv.dart';
import 'due.dart';
import 'item.dart';

enum ReceiptKind {
  donation(rate: 66, ceilingCents: null, box: '7UF'),
  homeHelp(rate: 50, ceilingCents: 1200000, box: '7DB'),
  childcare(rate: 50, ceilingCents: 350000, box: '7GA');

  const ReceiptKind({required this.rate, required this.ceilingCents, required this.box});

  /// Pourcentage du montant retenu.
  final int rate;

  /// Dépense retenue au plus, en centimes ; null sans plafond.
  final int? ceilingCents;

  /// Case de la déclaration 2042 où se reporte le total.
  final String box;

  static ReceiptKind? fromName(Object? pName) {
    for (final vKind in values) {
      if (vKind.name == pName) {
        return vKind;
      }
    }

    return null;
  }
}

class TaxReceipt {
  const TaxReceipt({
    required this.id,
    required this.kind,
    required this.date,
    required this.cents,
    this.label = '',
    this.ownerId = '',
  });

  final String id;
  final ReceiptKind kind;
  final DateTime date;
  final int cents;

  /// Organisme, salarié ou structure de garde : un mot pour retrouver le reçu.
  final String label;
  final String ownerId;

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'date': dateToJson(date),
    'cents': cents,
    if (label.isNotEmpty) 'label': label,
    if (ownerId.isNotEmpty) 'owner': ownerId,
  };

  static TaxReceipt? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vKind = ReceiptKind.fromName(pJson['kind']);
    final vDate = dateFromJson(pJson['date']);
    final vCents = pJson['cents'];
    final vLabel = pJson['label'];
    final vOwner = pJson['owner'];
    if (vId is! String || vKind == null || vDate == null || vCents is! int || vCents <= 0) {
      return null;
    }

    return TaxReceipt(
      id: vId,
      kind: vKind,
      date: vDate,
      cents: vCents,
      label: vLabel is String ? vLabel : '',
      ownerId: vOwner is String ? vOwner : '',
    );
  }
}

List<TaxReceipt> receiptsFromJson(Object? pJson) => pJson is List
    ? [
        for (final vOne in pJson)
          if (TaxReceipt.fromJson(vOne) case final TaxReceipt vReceipt) vReceipt,
      ]
    : const [];

Object receiptsToJson(List<TaxReceipt> pReceipts) => [
  for (final vReceipt in pReceipts) vReceipt.toJson(),
];

/// Total d'une famille de reçus pour une année : dépensé, retenu après plafond, avantage estimé.
class ReceiptTotal {
  const ReceiptTotal(this.kind, this.count, this.spentCents);

  final ReceiptKind kind;
  final int count;
  final int spentCents;

  /// Dépense retenue après plafond.
  int get keptCents {
    final vCeiling = kind.ceilingCents;

    return vCeiling != null && spentCents > vCeiling ? vCeiling : spentCents;
  }

  /// Réduction ou crédit estimé, arrondi au centime inférieur.
  int get benefitCents => keptCents * kind.rate ~/ 100;
}

/// Les trois familles pour l'année [pYear], toujours dans le même ordre, même sans reçu.
List<ReceiptTotal> receiptTotals(Iterable<TaxReceipt> pReceipts, int pYear) => [
  for (final vKind in ReceiptKind.values)
    ReceiptTotal(
      vKind,
      pReceipts.where((v) => v.kind == vKind && v.date.year == pYear).length,
      pReceipts
          .where((v) => v.kind == vKind && v.date.year == pYear)
          .fold(0, (pSum, v) => pSum + v.cents),
    ),
];

/// Les reçus de l'année [pYear] en CSV pour un tableur ou le comptable (séparateur point-virgule,
/// montants à la virgule, du plus ancien au plus récent) : date, famille, case, organisme, montant,
/// puis, après une ligne vide, le total de chaque famille (dépensé, retenu, avantage estimé).
String exportReceiptsCsv(Iterable<TaxReceipt> pReceipts, int pYear) {
  final vYear = [
    for (final vReceipt in pReceipts)
      if (vReceipt.date.year == pYear) vReceipt,
  ]..sort((pA, pB) => pA.date.compareTo(pB.date));
  final rLines = <String>['date;famille;case;organisme;montant'];
  for (final vReceipt in vYear) {
    rLines.add(
      [
        dateToJson(vReceipt.date),
        vReceipt.kind.name,
        vReceipt.kind.box,
        csvCell(vReceipt.label),
        _euros(vReceipt.cents),
      ].join(';'),
    );
  }
  final vTotals = [
    for (final vTotal in receiptTotals(vYear, pYear))
      if (vTotal.count > 0) vTotal,
  ];
  if (vTotals.isNotEmpty) {
    rLines
      ..add('')
      ..add('famille;case;depense;retenu;avantage');
    for (final vTotal in vTotals) {
      rLines.add(
        [
          vTotal.kind.name,
          vTotal.kind.box,
          _euros(vTotal.spentCents),
          _euros(vTotal.keptCents),
          _euros(vTotal.benefitCents),
        ].join(';'),
      );
    }
  }

  return '${rLines.join('\n')}\n';
}

String _euros(int pCents) => '${pCents ~/ 100},${(pCents % 100).toString().padLeft(2, '0')}';

/// Familles qui avaient des reçus l'année d'avant et aucun cette année : un oubli probable avant
/// la déclaration.
List<ReceiptKind> missingReceiptKinds(Iterable<TaxReceipt> pReceipts, int pYear) => [
  for (final vKind in ReceiptKind.values)
    if (pReceipts.any((v) => v.kind == vKind && v.date.year == pYear - 1) &&
        !pReceipts.any((v) => v.kind == vKind && v.date.year == pYear))
      vKind,
];

/// Jour du rappel annuel pour rassembler les reçus : le 15 décembre, avant la fin de l'année.
const receiptsReminderMonth = 12;
const receiptsReminderDay = 15;

/// Prochain 15 décembre à partir de [pNow] (le jour même compris).
DateTime nextReceiptsReminder(DateTime pNow) {
  final vThisYear = DateTime(pNow.year, receiptsReminderMonth, receiptsReminderDay);
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);

  return vToday.isAfter(vThisYear) ? DateTime(pNow.year + 1, 12, 15) : vThisYear;
}

/// Rappel annuel dans les échéances : un entretien tous les 12 mois dont le dernier passage est
/// placé un an avant le prochain 15 décembre, pour que l'échéance tombe dessus ; prévenu 30 et
/// 7 jours avant. Marquer « fait » le recale sur l'année suivante.
JalonItem receiptsReminder({
  required String pId,
  required String pName,
  required String pNote,
  required DateTime pNow,
}) {
  final vNext = nextReceiptsReminder(pNow);

  return JalonItem(
    id: pId,
    family: DueFamily.upkeep,
    name: pName,
    note: pNote,
    everyMonths: 12,
    remindDays: const [30, 7],
    history: [DoneEntry(date: DateTime(vNext.year - 1, vNext.month, vNext.day))],
  );
}
