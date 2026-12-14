import 'agenda.dart';
import 'item.dart';
import 'money.dart';

/// Résumé à partager : coûts des abonnements, entretien, économies et prochaines échéances.
class Recap {
  const Recap({
    required this.monthlyCents,
    required this.yearlyCents,
    required this.upkeepYearlyCents,
    required this.savedYearlyCents,
    required this.next,
  });

  final int monthlyCents;
  final int yearlyCents;
  final int upkeepYearlyCents;
  final int savedYearlyCents;
  final List<DueEvent> next;
}

/// Construit le récapitulatif des éléments au jour [pNow] : [pNext] échéances à venir au plus.
Recap buildRecap(Iterable<JalonItem> pItems, DateTime pNow, {int pNext = 8}) => Recap(
  monthlyCents: monthlyCents(pItems, pNow: pNow),
  yearlyCents: yearlyCents(pItems, pNow: pNow),
  upkeepYearlyCents: upkeepYearlyCents(pItems),
  savedYearlyCents: savedYearlyCents(pItems),
  next: dueEvents(pItems, pNow).take(pNext).toList(),
);
