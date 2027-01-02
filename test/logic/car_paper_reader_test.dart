import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/car.dart';
import 'package:jalon/logic/car_paper_reader.dart';

void main() {
  test('une carte grise donne la première immatriculation, l\'énergie et le nom', () {
    const vText =
        "CERTIFICAT D'IMMATRICULATION\n"
        'B Date de 1ère immatriculation du véhicule 15/03/2018\n'
        'D.1 Marque MARQUE-TEST\n'
        'D.3 Dénomination commerciale MODELE UN\n'
        "P.3 Type de carburant ou source d'énergie GO\n";

    final vRead = readCarPaper(vText)!;

    expect(vRead.firstRegistration, DateTime(2018, 3, 15));
    expect(vRead.fuel, CarFuel.diesel);
    expect(vRead.name, 'Marque-test Modele Un');
    expect(vRead.inspectionOn, isNull);
  });

  test('un procès-verbal de contrôle technique donne la date du contrôle', () {
    const vText =
        'PROCÈS-VERBAL DE CONTRÔLE TECHNIQUE\nDate du contrôle : 10/06/2025\nRésultat : A';

    final vRead = readCarPaper(vText)!;

    expect(vRead.inspectionOn, DateTime(2025, 6, 10));
    expect(vRead.firstRegistration, isNull);
    expect(vRead.name, isEmpty);
  });

  test('les codes d\'énergie se traduisent', () {
    CarFuel? fuel(String pCode) => readCarPaper(
      'Carte grise\nDate de 1ère immatriculation : 01/01/2020\nP.3 énergie $pCode',
    )?.fuel;

    expect(fuel('ES'), CarFuel.petrol);
    expect(fuel('EH'), CarFuel.petrol);
    expect(fuel('EL'), CarFuel.electric);
    expect(fuel('EE'), CarFuel.hybridPlugin);
    expect(fuel('GP'), CarFuel.gas);
  });

  test('un autre papier, une date impossible ou rien de lisible ne donne rien', () {
    expect(readCarPaper('Facture de garage'), isNull);
    expect(readCarPaper('Carte grise\nDate de 1ère immatriculation : 31/02/2020'), isNull);
    expect(readCarPaper('Contrôle technique sans date'), isNull);
  });
}
