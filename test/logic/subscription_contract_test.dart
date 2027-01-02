import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/subscription_contract.dart';

void main() {
  test('le contrat donne le fournisseur et le préavis', () {
    final vContract = readSubscriptionContract('''
Orange Exemple SAS
Contrat d'abonnement
Résiliation avec un préavis de 1 mois
''');

    expect(vContract, isNotNull);
    expect(vContract!.vendor, contains('Orange Exemple'));
    expect(vContract.guess.noticeDays, 30);
  });

  test('sans préavis, rythme ni référence, ou sans fournisseur, rien à reporter', () {
    expect(readSubscriptionContract('Orange Exemple SAS\nContrat d\'abonnement'), isNull);
    expect(readSubscriptionContract(''), isNull);
  });
}
