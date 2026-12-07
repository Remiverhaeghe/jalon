/// Famille d'une échéance : ce qui la fait naître.
enum DueFamily { subscription, upkeep, warranty }

/// Nombre de jours calendaires entre [pNow] et [pDate] : positif avant la date, 0 le jour même,
/// négatif après. Seule la date compte, pas l'heure ni le changement d'heure.
int daysUntil(DateTime pDate, DateTime pNow) {
  final vDate = DateTime.utc(pDate.year, pDate.month, pDate.day);
  final vToday = DateTime.utc(pNow.year, pNow.month, pNow.day);
  final rDays = vDate.difference(vToday).inDays;

  return rDays;
}

/// Position d'une échéance sur le cadran, de 0 (aujourd'hui, en haut) à 1 (fin de la fenêtre de
/// [pSpan] jours), ou null quand elle tombe en retard ou au-delà de la fenêtre.
double? wheelFraction(int pDays, {int pSpan = 60}) {
  if (pDays < 0 || pDays > pSpan) {
    return null;
  }
  final rFraction = pDays / pSpan;

  return rFraction;
}
