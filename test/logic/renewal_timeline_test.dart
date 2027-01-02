import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/renewal_timeline.dart';

import '../support/fakes.dart';

void main() {
  test('la frise classe renouvellements et fins de garantie par urgence', () {
    final vEntries = renewalTimeline([sampleSubscription(), sampleWarranty()], fixedNow);

    expect(vEntries, isNotEmpty);
    final vKinds = {for (final vOne in vEntries) vOne.event.kind};
    expect(vKinds, containsAll([DueKind.renewal, DueKind.expiry]));
    expect(vEntries.first.tier, RenewalTier.urgent);
    expect(vEntries.every((pOne) => pOne.event.kind != DueKind.maintenance), isTrue);
    expect(vEntries.first.days, lessThanOrEqualTo(renewalUrgentDays));
  });

  test('un horizon court écarte ce qui est plus loin, un mensuel revient chaque mois', () {
    final vShort = renewalTimeline([sampleSubscription()], fixedNow, pDays: 5);

    expect(vShort, isEmpty);
    final vLong = renewalTimeline([sampleSubscription()], fixedNow, pDays: 365);

    expect(vLong.single.tier, RenewalTier.urgent);
  });
}
