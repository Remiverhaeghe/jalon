import 'agenda.dart';

/// Nombre d'échéances que le widget d'écran d'accueil peut afficher.
const widgetMaxLines = 5;

/// Contenu de `widget.json`, lu par le widget Android : les prochaines échéances, avec leur date.
/// Le widget calcule lui-même « J-3 » à chaque rafraîchissement, donc il reste juste même quand
/// l'appli n'a pas été ouverte depuis plusieurs jours.
Map<String, Object?> widgetPayload(List<DueEvent> pEvents, {int pMax = widgetMaxLines}) {
  final rPayload = <String, Object?>{
    'v': 1,
    'echeances': [
      for (final vEvent in pEvents.take(pMax))
        {'nom': vEvent.item.name, 'date': _day(vEvent.date), 'type': vEvent.kind.name},
    ],
  };

  return rPayload;
}

String _day(DateTime pDate) {
  final vMonth = pDate.month.toString().padLeft(2, '0');
  final vDay = pDate.day.toString().padLeft(2, '0');

  return '${pDate.year}-$vMonth-$vDay';
}
