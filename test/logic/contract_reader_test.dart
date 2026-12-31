import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/contract_reader.dart';

void main() {
  test('préavis, durée, reconduction et rythme se lisent dans un contrat', () {
    final vGuess = readContract(
      'ARTICLE 2 - Durée. Le contrat est conclu pour une durée initiale de 24 mois.\n'
      'Il est ensuite reconduit tacitement. Résiliation moyennant un préavis de 2 mois.\n'
      'Le prix de 29,90 € est facturé par mois.',
    );

    expect(vGuess.commitmentMonths, 24);
    expect(vGuess.noticeDays, 60);
    expect(vGuess.autoRenew, isTrue);
    expect(vGuess.periodMonths, 1);
    expect(vGuess.isEmpty, isFalse);
  });

  test('un préavis en jours, en semaines ou écrit en toutes lettres', () {
    expect(readContract('Préavis de 30 jours').noticeDays, 30);
    expect(readContract('un préavis de deux semaines').noticeDays, 14);
    expect(readContract('trois mois de préavis').noticeDays, 90);
    expect(readContract('Préavis de un mois').noticeDays, 30);
  });

  test('le préavis le plus long est gardé', () {
    expect(readContract('préavis de 1 mois, ou préavis de 3 mois après un an').noticeDays, 90);
  });

  test('« sans tacite reconduction » donne faux', () {
    expect(readContract('Le contrat est conclu sans tacite reconduction.').autoRenew, isFalse);
    expect(readContract('Renouvelé automatiquement chaque année.').autoRenew, isTrue);
  });

  test('durée en années, rythme trimestriel et annuel', () {
    expect(readContract('Engagement de 2 ans').commitmentMonths, 24);
    expect(readContract('Paiement trimestriel').periodMonths, 3);
    expect(readContract('Cotisation payable par an').periodMonths, 12);
  });

  test('un texte sans rien de tout cela est vide', () {
    expect(readContract('Bonjour, voici un courrier sans contrat.').isEmpty, isTrue);
    expect(readContract('').isEmpty, isTrue);
  });

  test('le numéro de client ou de contrat se lit, sans confondre avec un mot', () {
    expect(readReference('Numéro de client : ab-12345 Merci'), 'AB-12345');
    expect(readReference('N° contrat 7788-221/B'), '7788-221/B');
    expect(readReference('Numéro de client indiqué plus bas'), isNull);
    expect(readContract('Préavis de 1 mois. Numéro de contrat : FR998877').reference, 'FR998877');
    expect(readContract('Rien ici').reference, isNull);
  });
}
