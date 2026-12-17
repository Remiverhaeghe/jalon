/// Impôts du foyer : le calendrier fiscal d'une année et les avis d'impôt attendus dans les dossiers.
///
/// Dates de 2026 (impots.gouv.fr, MoneyVox) : avis d'impôt sur le revenu en ligne le 24 juillet ;
/// solde de plus de 300 € payé en quatre fois, du 25 septembre au 28 décembre ; avis de taxe
/// foncière en ligne fin août ; taxe foncière à payer le 15 octobre (papier) ou le 20 octobre (en
/// ligne) ; acompte du prélèvement à la source (loyers, indépendants) le 15 de chaque mois. Les
/// règles ci-dessous reprennent ce calendrier, à vérifier chaque année sur impots.gouv.fr.
library;

import 'papers.dart';
import 'rental_reminder.dart';

/// Sortes de dates du calendrier fiscal.
enum TaxEventKind {
  /// Date limite de la déclaration en ligne, selon la zone du département.
  declaration,

  /// Avis d'impôt sur le revenu disponible dans l'espace en ligne.
  incomeNotice,

  /// Échéance du solde d'impôt sur le revenu (au-delà de 300 €, en quatre fois).
  incomeBalance,

  /// Avis de taxe foncière disponible en ligne.
  propertyNotice,

  /// Date limite de paiement en ligne de la taxe foncière.
  propertyDeadline,
}

/// Une date du calendrier fiscal.
class TaxEvent {
  const TaxEvent(this.date, this.kind, {this.part});

  final DateTime date;
  final TaxEventKind kind;

  /// Numéro de l'échéance du solde (1 à 4), null pour les autres dates.
  final int? part;
}

/// Jour ouvré le plus proche à partir de [pDay] : un samedi ou un dimanche passe au lundi.
DateTime _workday(DateTime pDay) => switch (pDay.weekday) {
  DateTime.saturday => DateTime(pDay.year, pDay.month, pDay.day + 2),
  DateTime.sunday => DateTime(pDay.year, pDay.month, pDay.day + 1),
  _ => pDay,
};

/// Calendrier fiscal de l'année [pYear] pour la zone [pZone], dans l'ordre des dates.
List<TaxEvent> taxCalendar(int pYear, DeclarationZone pZone) {
  final rEvents = <TaxEvent>[
    TaxEvent(declarationDeadline(pYear, pZone), TaxEventKind.declaration),
    TaxEvent(_workday(DateTime(pYear, 7, 24)), TaxEventKind.incomeNotice),
    TaxEvent(_workday(DateTime(pYear, 8, 27)), TaxEventKind.propertyNotice),
    for (final (vIndex, vMonth) in [9, 10, 11, 12].indexed)
      TaxEvent(
        _workday(DateTime(pYear, vMonth, vMonth == 12 ? 28 : 25)),
        TaxEventKind.incomeBalance,
        part: vIndex + 1,
      ),
    TaxEvent(_workday(DateTime(pYear, 10, 20)), TaxEventKind.propertyDeadline),
  ]..sort((pA, pB) => pA.date.compareTo(pB.date));

  return rEvents;
}

/// Prochaine date du calendrier à partir de [pNow] (le jour même compris) ; la première de l'an
/// prochain quand l'année est finie.
TaxEvent nextTaxEvent(DateTime pNow, DeclarationZone pZone) {
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  for (final vEvent in taxCalendar(pNow.year, pZone)) {
    if (!vEvent.date.isBefore(vToday)) {
      return vEvent;
    }
  }

  return taxCalendar(pNow.year + 1, pZone).first;
}

/// Dossiers de papiers à qui manque l'avis d'impôt de l'année : une fois l'avis paru (calendrier
/// de [pZone] pour l'année de [pNow]), chaque dossier sans papier « avis d'impôt » de l'année est
/// rendu. Avant sa parution, aucun.
List<PaperFolder> missingTaxNotices(
  List<PaperFolder> pFolders,
  List<Paper> pPapers,
  DateTime pNow,
  DeclarationZone pZone,
) {
  final vNotice = taxCalendar(
    pNow.year,
    pZone,
  ).firstWhere((pEvent) => pEvent.kind == TaxEventKind.incomeNotice);
  if (pNow.isBefore(vNotice.date)) {
    return const [];
  }

  return [
    for (final vFolder in pFolders)
      if (!pPapers.any(
        (pPaper) =>
            pPaper.folderId == vFolder.id &&
            pPaper.kind == PaperKind.taxNotice &&
            pPaper.period.year == pNow.year,
      ))
        vFolder,
  ];
}
