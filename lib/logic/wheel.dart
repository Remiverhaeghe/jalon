import 'agenda.dart';
import 'due.dart';

/// Un point sur le cadran : la famille donne la forme, la fraction la place sur l'anneau, la
/// couche l'éloigne de ses voisines quand plusieurs échéances se touchent.
class WheelDot {
  const WheelDot({required this.family, required this.fraction, required this.layer});

  final DueFamily family;

  /// De 0 (aujourd'hui, en haut) à 1 (fin de la fenêtre).
  final double fraction;

  /// 0 sur l'anneau, 1 et 2 plus près du centre.
  final int layer;

  @override
  bool operator ==(Object pOther) =>
      pOther is WheelDot &&
      pOther.family == family &&
      pOther.fraction == fraction &&
      pOther.layer == layer;

  @override
  int get hashCode => Object.hash(family, fraction, layer);
}

/// Points du cadran pour [pEvents], classées par date : celles qui tombent hors de la fenêtre de
/// [pSpan] jours sont laissées de côté, et deux échéances à moins de 5 % d'écart changent de
/// couche (jusqu'à [pLayers]) pour ne pas se recouvrir.
List<WheelDot> wheelDots(
  Iterable<DueEvent> pEvents,
  DateTime pNow, {
  int pSpan = 60,
  int pLayers = 3,
}) {
  final rDots = <WheelDot>[];
  double? vLast;
  var vLayer = 0;
  for (final vEvent in pEvents) {
    final vFraction = wheelFraction(daysUntil(vEvent.date, pNow), pSpan: pSpan);
    if (vFraction == null) {
      continue;
    }
    vLayer = (vLast != null && vFraction - vLast < 0.05) ? (vLayer + 1) % pLayers : 0;
    vLast = vFraction;
    rDots.add(WheelDot(family: vEvent.item.family, fraction: vFraction, layer: vLayer));
  }

  return rDots;
}
