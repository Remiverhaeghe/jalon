import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/invoice_match.dart';

import '../support/fakes.dart';

void main() {
  final vItems = [
    sampleSubscription(pName: 'Électricité Test'),
    sampleSubscription(pId: 'b', pName: 'Mobile Exemple'),
  ];

  test('le fournisseur retrouve l\'abonnement qui porte son nom', () {
    expect(matchSubscriptionByVendor(vItems, 'ELECTRICITE TEST SA')!.id, 'a');
    expect(matchSubscriptionByVendor(vItems, 'mobile exemple')!.id, 'b');
  });

  test('un fournisseur inconnu, trop court ou ambigu ne donne rien', () {
    expect(matchSubscriptionByVendor(vItems, 'Autre'), isNull);
    expect(matchSubscriptionByVendor(vItems, 'ab'), isNull);
    expect(
      matchSubscriptionByVendor([
        sampleSubscription(pName: 'Test A'),
        sampleSubscription(pId: 'b', pName: 'Test A bis'),
      ], 'test a'),
      isNull,
    );
  });

  test('un abonnement arrêté n\'est pas retenu', () {
    expect(
      matchSubscriptionByVendor([
        sampleSubscription(pName: 'Gaz Test', pStopped: true),
      ], 'gaz test'),
      isNull,
    );
  });
}
