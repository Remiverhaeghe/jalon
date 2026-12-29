import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/product_sheet.dart';

const _fonds = '''
                                              PÉRIODE D’INVESTISSEMENT
                                              MINIMUM RECOMMANDÉE
                                              5 ans
                                              ÉLIGIBILITÉ
                                              ■   Assurance vie
                                              ■   Compte Titres ordinaire
  DOCUMENTATION COMMERCIALE À CARACTÈRE PROMOTIONNEL - PLACEMENT FINANCIER
Fonds Exemple Équilibre
Une solution unique de diversification.
Risque de perte en capital : le capital investi n’est pas garanti.
''';

const _structure = '''
DOCUMENTATION COMMERCIALE À CARACTÈRE PROMOTIONNEL - PLACEMENT FINANCIER
                                    EX
                                    HORIZON
Titre de créance de droit français présentant un risque de perte en capital.
Durée d’investissement recommandée : 10 ans environ* en l’absence d’activation du
mécanisme de remboursement anticipé.
Éligibilité : Unité de compte d’un contrat d’assurance vie, de capitalisation ou de retraite
(contrats retraite).
''';

void main() {
  group('readProductSheet', () {
    test('lit le nom, la durée, les enveloppes et la perte en capital d\'un fonds', () {
      final vSheet = readProductSheet(_fonds)!;

      expect(vSheet.name, 'Fonds Exemple Équilibre');
      expect(vSheet.horizonYears, 5);
      expect(vSheet.capitalRisk, isTrue);
      expect(vSheet.structured, isFalse);
      expect(vSheet.wrappers, {ProductWrapper.lifeInsurance, ProductWrapper.securities});
      expect(vSheet.id, 'fonds-exemple-equilibre');
    });

    test('reconnaît un produit à formule et rejoint le sigle et le nom', () {
      final vSheet = readProductSheet(_structure)!;

      expect(vSheet.name, 'EX HORIZON');
      expect(vSheet.horizonYears, 10);
      expect(vSheet.structured, isTrue);
      expect(vSheet.wrappers, {ProductWrapper.lifeInsurance, ProductWrapper.retirement});
    });

    test('lit aussi la formule « durée minimum de placement recommandée de N ans »', () {
      final vSheet = readProductSheet('Durée minimum de placement recommandée de 8 ans.')!;

      expect(vSheet.horizonYears, 8);
      expect(vSheet.name, '');
    });

    test('ne lit rien sur un autre papier ou une durée absurde', () {
      expect(readProductSheet('Bulletin de paie du mois de mars'), isNull);
      expect(readProductSheet('Durée d\'investissement recommandée : 90 ans'), isNull);
    });
  });

  group('horizon', () {
    const vSheet = ProductSheet(name: 'Test', horizonYears: 8);

    test('compte les mois restants et donne l\'état', () {
      final vNow = DateTime(2026, 12, 29);

      expect(horizonMonthsLeft(vSheet, null, vNow), isNull);
      expect(horizonState(vSheet, null, vNow), HorizonState.unknown);
      expect(horizonState(vSheet, DateTime(2020, 1, 1), vNow), HorizonState.running);
      expect(horizonMonthsLeft(vSheet, DateTime(2019, 6, 1), vNow), 6);
      expect(horizonState(vSheet, DateTime(2019, 6, 1), vNow), HorizonState.soon);
      expect(horizonState(vSheet, DateTime(2018, 12, 1), vNow), HorizonState.reached);
      expect(horizonState(vSheet, DateTime(2010, 1, 1), vNow), HorizonState.reached);
    });
  });

  test('la fiche passe par son JSON, rattachement compris', () {
    const vSheet = ProductSheet(
      name: 'Test',
      horizonYears: 5,
      capitalRisk: true,
      structured: true,
      wrappers: {ProductWrapper.pea},
      holdingId: 'h1',
    );
    final vBack = ProductSheet.fromJson(vSheet.toJson());

    expect(vBack.name, 'Test');
    expect(vBack.horizonYears, 5);
    expect(vBack.capitalRisk, isTrue);
    expect(vBack.structured, isTrue);
    expect(vBack.wrappers, {ProductWrapper.pea});
    expect(vBack.holdingId, 'h1');
    expect(vSheet.withHolding(null).holdingId, isNull);
  });
}
