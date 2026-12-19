/// Congé donné par le locataire : durée du préavis et fin du bail, et pénalité quand le dépôt de
/// garantie est rendu en retard.
///
/// Règles (service-public.gouv.fr) : préavis de 3 mois pour un logement vide, ramené à 1 mois en
/// zone tendue ou pour certains motifs justifiés (premier emploi, mutation, perte d'emploi, RSA ou
/// AAH, logement social, santé…) ; 1 mois pour un logement meublé. Le préavis court du jour où le
/// congé est reçu, week-ends et jours fériés compris ; un jour qui n'existe pas dans le mois
/// d'arrivée donne le dernier jour de ce mois. Dépôt rendu en retard : 10 % du loyer mensuel hors
/// charges par mois de retard commencé.
library;

import 'agenda.dart';
import 'rental.dart';

/// Durée du préavis du locataire, en mois : 1 pour un meublé ou un préavis réduit, 3 sinon.
int noticeMonths(RentalKind pKind, {required bool pReduced}) =>
    pKind == RentalKind.furnished || pReduced ? 1 : 3;

/// Dernier jour du préavis d'un congé reçu le [pReceived], de [pMonths] mois ; la fin tombe à la
/// date anniversaire (ou au dernier jour du mois quand elle n'existe pas).
DateTime noticeEnd(DateTime pReceived, int pMonths) => addMonths(pReceived, pMonths);

/// Pénalité due par le bailleur qui rend le dépôt le [pReturnedOn] alors que la date limite était
/// [pDeadline] : 10 % du loyer hors charges par mois de retard commencé ; zéro dans les délais.
int depositLatePenaltyCents(int pRentCents, DateTime pDeadline, DateTime pReturnedOn) {
  final vDeadline = DateTime(pDeadline.year, pDeadline.month, pDeadline.day);
  final vReturned = DateTime(pReturnedOn.year, pReturnedOn.month, pReturnedOn.day);
  var vMonths = 0;
  while (vReturned.isAfter(addMonths(vDeadline, vMonths))) {
    vMonths++;
  }

  return (pRentCents * vMonths / 10).round();
}
