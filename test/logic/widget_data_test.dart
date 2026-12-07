import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/widget_data.dart';

import '../support/fakes.dart';

void main() {
  test('widgetPayload garde les prochaines échéances avec une date au format ISO', () {
    final vEvents = dueEvents([sampleUpkeep(), sampleSubscription(), sampleWarranty()], fixedNow);

    final vPayload = widgetPayload(vEvents);
    final vLines = vPayload['echeances']! as List<Object?>;

    expect(vPayload['v'], 1);
    expect(vLines, hasLength(vEvents.length));
    expect(vLines.first, {'nom': 'Chaudière test', 'date': '2026-12-01', 'type': 'maintenance'});
    expect(
      vLines.map((pLine) => (pLine! as Map<String, Object?>)['type']),
      containsAll(['renewal', 'expiry']),
    );
  });

  test('widgetPayload se limite au nombre demandé', () {
    final vEvents = dueEvents([
      for (var i = 0; i < 8; i++) sampleSubscription(pId: '$i'),
    ], fixedNow);

    expect(widgetPayload(vEvents)['echeances'], hasLength(widgetMaxLines));
    expect(widgetPayload(vEvents, pMax: 2)['echeances'], hasLength(2));
  });

  test('widgetPayload sans échéance donne une liste vide', () {
    expect(widgetPayload(const [])['echeances'], isEmpty);
  });
}
