import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_person.dart';

void main() {
  test('un avis ou un relevé adressé à « Monsieur Prénom NOM » donne la personne', () {
    expect(readPaperPerson('AVIS\nMonsieur JEAN DUPONT\n12 rue des Tests\n'), 'Jean Dupont');
    expect(readPaperPerson('Relevé\nMME MARIE MARTIN-LEROY\n75000 PARIS'), 'Marie Martin-Leroy');
  });

  test('un compte joint donne la première personne de « M OU MME »', () {
    expect(readPaperPerson('Titulaires\nM OU MME DUPONT JEAN\nCompte joint'), 'Dupont Jean');
  });

  test('une carte d\'identité donne « Prénom Nom » d\'après les étiquettes', () {
    const vCard =
        'RÉPUBLIQUE FRANÇAISE\nNOM / Surname\nDUPONT\nPrénoms / Given names\nJEAN, Paul\n';

    expect(readPaperPerson(vCard), 'Jean Dupont');
  });

  test('une ligne qui n\'est pas un nom de personne est écartée', () {
    expect(readPaperPerson('Monsieur le Directeur\nMerci de votre confiance'), isNull);
    expect(readPaperPerson('Madame Martin\n'), isNull);
    expect(readPaperPerson('rien de lisible ici'), isNull);
  });

  test('un seul mot ne suffit pas, une phrase non plus', () {
    expect(readPaperPerson('M. DUPONT'), isNull);
    expect(readPaperPerson('M. Dupont a payé sa facture hier\nsuite'), isNull);
  });

  test('un papier à deux noms donne les deux personnes', () {
    expect(readPaperPeople('Relevé joint\nM DUPONT JEAN ET MME MARTIN ANNE\n12 rue des Tests\n'), [
      'Dupont Jean',
      'Martin Anne',
    ]);
    expect(readPaperPeople('Monsieur JEAN DUPONT\n'), ['Jean Dupont']);
    expect(readPaperPeople('rien de lisible ici'), isEmpty);
  });

  group('cartes d\'identité', () {
    test('« Prénom(s) » et « Nom d\'usage » se lisent, sans formule de politesse', () {
      const vText =
          'CARTE NATIONALE D\'IDENTITÉ\nNom : MARTIN\nNom d\'usage : DURAND\n'
          'Prénom(s) : Camille Alice\nSexe : F';

      expect(readPaperPerson(vText), 'Camille Durand');
    });

    test('le nom de naissance sert quand il n\'y a pas de nom d\'usage', () {
      const vText = 'Nom : MARTIN\nPrénom(s) : Camille';

      expect(readPaperPerson(vText), 'Camille Martin');
    });

    test('la zone lisible à la machine d\'un passeport donne le nom', () {
      const vText =
          'PASSEPORT\nP<FRAMARTIN<<CAMILLE<ALICE<<<<<<<<<<<<<<<<<<\n1234567890FRA9001018F3001012<<<<<<<<<<<<<<04';

      expect(readPaperPerson(vText), 'Camille Martin');
    });

    test(
      'la zone lisible d\'une carte d\'identité donne le nom, les lignes de chiffres sont ignorées',
      () {
        const vText =
            'IDFRAXXXXXXXXXXXX<<<<<<<<<<<<<<<\n9001018F3001012FRA<<<<<<<<<<<6\nMARTIN<<CAMILLE<ALICE<<<<<<<<';

        expect(readPaperPerson(vText), 'Camille Martin');
      },
    );

    test('un texte sans nom reste sans nom', () {
      expect(readPaperPerson('Nom :\nPrénom(s) :'), isNull);
      expect(readPaperPerson('<<<<<<<<<<<<<<<<'), isNull);
    });
  });
}
