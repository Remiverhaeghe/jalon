import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/career_reader.dart';

// Texte fictif, dans la mise en page d'un relevé de carrière.
const _text = '''
Relevé de carrière
  - 172 trimestres sont requis pour partir à taux plein.
  - Vos régimes de retraite en ont actuellement
  enregistré 120.
  120 trimestres enregistrés
  Il vous reste 52 trimestres à obtenir pour bénéficier  52 trimestres à obtenir
  Agirc-Arrco  Total des points
  Retraite complémentaire des salariés du  1 234,56
  privé  Valeur du point au 01/01/2026 : 1,4159 €
''';

void main() {
  test('trimestres requis et enregistrés, et points, se lisent', () {
    final vCareer = readCareer(_text)!;

    expect(vCareer.required, 172);
    expect(vCareer.recorded, 120);
    expect(vCareer.pointsCenti, 123456);
  });

  test('un relevé sans points garde les trimestres', () {
    final vCareer = readCareer('60 trimestres enregistrés\n172 trimestres sont requis')!;

    expect(vCareer.recorded, 60);
    expect(vCareer.pointsCenti, isNull);
  });

  test('un texte sans rapport ne donne rien', () {
    expect(readCareer('Facture d\'électricité'), isNull);
    expect(readCareer('Total des points\nvaleur'), isNull);
  });
}
