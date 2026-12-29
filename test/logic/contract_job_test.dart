import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_reader.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/payslip_job.dart';

const _contract = '''
SAS Exemple Conseil        12 rue Fictive
CONTRAT DE TRAVAIL A DUREE INDETERMINEE
Entre les soussignés, la société SAS Exemple Conseil et Madame Test Personne.
Article 1 : engagement
Madame Test Personne est engagée en qualité de Ingénieur d'études à compter du 01/09/2022.
Article 2 : une période d'essai de 4 mois.
Article 3 : classification, coefficient 130, position 2.2.
Article 4 : la convention collective nationale des bureaux d'études techniques (IDCC 1486) s'applique.
Fait à Paris, le 15/08/2022
''';

void main() {
  test('un contrat de travail donne le poste', () {
    final vJob = readContractJob(_contract);

    expect(vJob?.employer, 'SAS Exemple Conseil');
    expect(vJob?.title, 'Ingénieur d\'études');
    expect(vJob?.coefficient, '130');
    expect(vJob?.convention, contains('bureaux d\'études techniques'));
    expect(vJob?.enteredOn, DateTime(2022, 9));
    expect(vJob?.asOf, DateTime(2022, 9));
  });

  test('un groupe de la Métallurgie se garde comme coefficient, sans date le poste est ancien', () {
    final vJob = readContractJob('Contrat de travail\nClassé au groupe D.\n');

    expect(vJob?.coefficient, 'Groupe D');
    expect(vJob?.enteredOn, isNull);
    expect(vJob?.asOf.year, 2000);
  });

  test('rien de lu : pas de poste', () {
    expect(readContractJob('Bonjour, voici un texte sans rien.'), isNull);
  });

  test('un contrat se reconnaît comme tel et donne son poste à la lecture du papier', () {
    expect(readPaperKind(plainText(_contract)), PaperKind.employmentContract);
    expect(readPaper(_contract, const []).payslipJob?.coefficient, '130');
  });
}
