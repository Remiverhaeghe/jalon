import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/contact_role.dart';
import 'package:jalon/logic/paper_reader.dart';
import 'package:jalon/logic/papers.dart';

void main() {
  const vFolders = [
    PaperFolder(id: 'p', name: 'Paul Fictif'),
    PaperFolder(id: 'm', name: 'Marie Exemple'),
  ];

  test('un bulletin de paie est reconnu avec son mois et sa personne', () {
    final vReading = readPaper(
      'BULLETIN DE SALAIRE\nPériode du 01/03/2026 au 31/03/2026\nM. Paul FICTIF\nSalaire brut 2 100,00',
      vFolders,
    );

    expect(vReading.kind, PaperKind.payslip);
    expect(vReading.period, DateTime(2026, 3));
    expect(vReading.folderId, 'p');
    expect(vReading.isEmpty, isFalse);
  });

  test('un mois écrit en lettres et un papier annuel gardent la bonne période', () {
    expect(readPaperPeriod(plainText('Quittance de loyer — Mars 2026')), DateTime(2026, 3));
    final vTax = readPaper('Avis d’impôt 2026 sur les revenus 2025, Marie Exemple', vFolders);
    expect(vTax.kind, PaperKind.taxNotice);
    expect(vTax.period, DateTime(2026));
    expect(vTax.folderId, 'm');
  });

  test('la date la plus citée, puis l\'année la plus citée', () {
    expect(
      readPaperPeriod('echeance 12/05/2026, paye le 12/05/2026, edite le 02/06/2026'),
      DateTime(2026, 5),
    );
    expect(readPaperPeriod('exercice 2025 et 2025, edite en 2026'), DateTime(2025));
    expect(readPaperPeriod('sans date'), isNull);
    expect(readPaperPeriod('du 01/13/2026'), DateTime(2026));
  });

  test('« autre » ne gagne que seul, rien à égalité', () {
    expect(readPaperKind('facture n 12'), PaperKind.other);
    expect(readPaperKind('facture edf kwh'), PaperKind.energyBill);
    expect(readPaperKind('quittance, releve de compte'), isNull);
    expect(readPaperKind('rien de connu'), isNull);
    expect(readPaperKind("tableau d'amortissement du pret"), PaperKind.loan);
  });

  test('un relevé de compte garde sa sorte malgré les noms de commerçants des opérations', () {
    final vText = plainText(
      'RELEVE ET INFORMATIONS BANCAIRES octobre 2026 '
      'Date Date valeur Opération Débit EUROS Crédit EUROS SOLDE CREDITEUR AU 30/09/2026 '
      '01/10/2026 01/10/2026 PRLV SEPA ENGIE 45,00 02/10/2026 02/10/2026 PRLV SEPA EDF 30,00 '
      '03/10/2026 03/10/2026 PRLV SEPA ORANGE SA 20,00',
    );

    expect(readPaperKind(vText), PaperKind.bankStatement);
  });

  test('un relevé d\'assurance vie et une estimation retraite se reconnaissent', () {
    expect(
      readPaperKind(
        plainText(
          'RELEVÉ ANNUEL DE SITUATION DE VOTRE CONTRAT assurance vie au 31/12/2025 '
          'Valeur de votre épargne, versements effectués en 2025',
        ),
      ),
      PaperKind.lifeInsurance,
    );
    expect(
      readPaperKind(
        plainText(
          'Estimation retraite, sous le logo Info Retraite. Montant de votre retraite '
          'selon l\'âge de départ',
        ),
      ),
      PaperKind.pensionStatement,
    );
  });

  test('le dossier se trouve par tous les mots de son nom, rien à égalité', () {
    expect(readPaperFolder('paul fictif', vFolders), 'p');
    expect(readPaperFolder('paul seulement', vFolders), isNull);
    expect(readPaperFolder('paul fictif et marie exemple', vFolders), isNull);
    expect(
      readPaperFolder('paul fictif junior', const [
        PaperFolder(id: 'a', name: 'Paul Fictif'),
        PaperFolder(id: 'b', name: 'Paul Fictif Junior'),
      ]),
      'b',
    );
    expect(readPaperFolder('x', const [PaperFolder(id: 'c', name: 'Al')]), isNull);
  });

  test('un texte vide ne donne rien', () {
    expect(readPaper('', vFolders).isEmpty, isTrue);
  });

  test('un texte sans espaces se lit quand même', () {
    expect(readPaperKind('releve de compte nouveau solde'), PaperKind.bankStatement);
    expect(readPaperKind('relevedecomptenouveausolde'), PaperKind.bankStatement);
    final vText = '${'zzzzzzzzzz' * 30}paulfictif';
    expect(readPaperFolder(vText, vFolders), 'p');
    expect(readPaperFolder('un texte avec des espaces et pas de nom', vFolders), isNull);
  });

  test('un nom donné pour la conseillère de la banque se lit comme un contact', () {
    final vReading = readPaper(
      'Relevé de compte nouveau solde\nVotre conseillère\nMadame LÉA FICTIVE\n1 rue Demo',
      const [],
    );

    expect(vReading.person, isNotNull);
    expect(vReading.personKind, ContactKind.banker);
    expect(readPaper('Relevé de compte nouveau solde', const []).personKind, isNull);
  });

  test('un tableau d\'amortissement est rangé comme crédit, même sans mot clé', () {
    const vText = '''
 Banque Exemple Prêt travaux 11111 22222
 Crédit accordé :            50000,00 EUR
 Taux fixe actuel (hors assurance) :        3,00 %
     05/01/2027        49500,00        300,00        125,00        5,00        500,00
     05/02/2027        49000,00        301,00        124,00        5,00        500,00
''';

    expect(readPaper(vText, const []).kind, PaperKind.loan);
  });

  test('une carte grise et un relevé de PEE prennent leur sorte de papier', () {
    final vCar = readPaper(
      "Certificat d'immatriculation\nB Date de 1ère immatriculation du véhicule 15/03/2018",
      vFolders,
    );
    final vPee = readPaper(
      'Relevé de compte PEE\nSituation au 30/06/2026\nTotal de votre épargne : 1 000,00 €',
      vFolders,
    );

    expect(vCar.kind, PaperKind.carPaper);
    expect(vCar.carPaper!.firstRegistration, DateTime(2018, 3, 15));
    expect(vPee.kind, PaperKind.savingsStatement);
    expect(vPee.savings!.cents, 100000);
  });

  test('une attestation d\'assurance automobile se distingue de celle de la maison', () {
    expect(
      readPaperKind(
        plainText('Attestation d\'assurance automobile, carte verte, véhicule assuré'),
      ),
      PaperKind.carInsurance,
    );
    expect(
      readPaperKind(plainText('Attestation d\'assurance habitation, responsabilité civile')),
      PaperKind.insuranceCertificate,
    );
  });
}
