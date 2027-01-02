import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/contract_links.dart';

import '../support/fakes.dart';

void main() {
  test('les liens ne gardent que des identifiants de papier non vides', () {
    expect(contractLinksFromJson({'a': 'p1', 'b': '', 'c': 3}), {'a': 'p1'});
    expect(contractLinksFromJson(null), isEmpty);
    expect(contractLinksFromJson(['x']), isEmpty);
  });

  test('un contrat est gardé quand son papier existe, les manquants passent en premier', () {
    final vStates = contractStates(
      [
        sampleSubscription(pId: 'a', pName: 'Streaming'),
        sampleSubscription(pId: 'b', pName: 'Mobile'),
        sampleSubscription(pId: 'c', pName: 'Arrêté', pStopped: true),
        sampleUpkeep(),
      ],
      {'a': 'p1', 'b': 'p-supprime'},
      {'p1'},
    );

    expect(vStates.map((pOne) => pOne.item.id), ['b', 'a']);
    expect(vStates.map((pOne) => pOne.kept), [false, true]);
  });

  test('sans abonnement en cours, aucun état', () {
    expect(contractStates([sampleUpkeep()], const {}, const {}), isEmpty);
  });
}
