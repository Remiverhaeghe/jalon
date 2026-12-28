import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pension_reader.dart';

// Texte fictif, dans la mise en page d'une estimation retraite.
const _text = '''
Estimation retraite
  Vous pouvez partir à la retraite à partir de 62 ans.
  Départ à 62 ans  Départ à 64 ans  Départ à 67 ans
  avec 160 trimestres  avec 168 trimestres  avec 172 trimestres
  pour un montant indicatif de :  pour un montant indicatif de :  pour un montant indicatif de :
  900,50 € bruts par mois  1 100,00 € bruts par mois  1 450,25 € bruts par mois
  Avec Info Retraite, l'ensemble de vos régimes simplifient vos démarches.
''';

void main() {
  test('les trois départs se lisent avec leurs trimestres et leur brut mensuel', () {
    final vScenarios = readPension(_text);

    expect(vScenarios.map((pOne) => pOne.age), [62, 64, 67]);
    expect(vScenarios.map((pOne) => pOne.quarters), [160, 168, 172]);
    expect(vScenarios.map((pOne) => pOne.grossCents), [90050, 110000, 145025]);
  });

  test('sans les trimestres, les montants restent lus', () {
    final vScenarios = readPension(
      'Départ à 62 ans  Départ à 64 ans\n900,50 € bruts par mois  1 000,00 € bruts par mois',
    );

    expect(vScenarios, hasLength(2));
    expect(vScenarios.first.quarters, isNull);
  });

  test('un nombre de montants différent du nombre d\'âges ne donne rien', () {
    expect(readPension('Départ à 62 ans  Départ à 64 ans\n900,50 € bruts par mois'), isEmpty);
  });

  test('un texte sans départ ne donne rien', () {
    expect(readPension('Facture'), isEmpty);
    expect(readPension(''), isEmpty);
  });

  test('les années avant le départ se comptent depuis la date de naissance', () {
    final vBirth = DateTime(1985, 6, 15);

    expect(yearsUntilAge(vBirth, 64, DateTime(2026, 12, 28)), 23);
    expect(yearsUntilAge(vBirth, 40, DateTime(2026, 12, 28)), 0);
  });
}
