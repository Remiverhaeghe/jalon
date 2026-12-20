/// Pause des rappels (vacances) : aucune notification ne sonne jusqu'à la fin du jour choisi.
library;

/// Vrai quand une notification prévue à [pAt] tombe pendant la pause qui court jusqu'à [pUntil]
/// (ce jour compris). Sans pause, rien n'est suspendu.
bool isPausedAt(DateTime pAt, DateTime? pUntil) =>
    pUntil != null && pAt.isBefore(DateTime(pUntil.year, pUntil.month, pUntil.day + 1));
