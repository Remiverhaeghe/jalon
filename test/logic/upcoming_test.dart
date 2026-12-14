import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/upcoming.dart';

import '../support/fakes.dart';

void main() {
  test('seules les échéances des prochains jours ressortent, la plus proche d\'abord', () {
    final vEvents = upcomingWithin([sampleSubscription(), sampleUpkeep()], fixedNow, 30);

    expect(vEvents, isNotEmpty);
    expect(vEvents.first.date.isAfter(vEvents.last.date), isFalse);
    expect(vEvents.every((pEvent) => pEvent.date.difference(fixedNow).inDays <= 30), isTrue);
  });

  test('une fenêtre courte écarte le renouvellement du 20 décembre', () {
    final vShort = upcomingWithin([sampleSubscription()], fixedNow, 3);
    final vLong = upcomingWithin([sampleSubscription()], fixedNow, 30);

    expect(vShort, isEmpty);
    expect(vLong, isNotEmpty);
  });
}
