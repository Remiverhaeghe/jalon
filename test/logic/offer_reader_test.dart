import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/offer_reader.dart';

void main() {
  test('un brut annuel, des congés, sur 12 mois', () {
    final vGuess = readOffer(
      'Proposition d\'embauche. Rémunération brute annuelle : 45\u00a0000 € sur 12 mois. '
      'Vous bénéficiez de 25 jours de congés payés.',
    );

    expect(vGuess.annualCents, 4500000);
    expect(vGuess.months, isNull);
    expect(vGuess.percent, isNull);
    expect(vGuess.leaveDays, 25);
  });

  test('treize mois, centimes et temps partiel', () {
    final vGuess = readOffer(
      'Votre salaire brut annuel sera de 52 500,00 euros, versé sur 13 mois. Temps partiel : 80 %.',
    );

    expect(vGuess.annualCents, 5250000);
    expect(vGuess.months, 13);
    expect(vGuess.percent, 80);
  });

  test('un brut mensuel est ramené à l\'année, treizième mois compris', () {
    final vThirteen = readOffer('Salaire mensuel brut de 3 750 € (13ème mois inclus).');
    final vTwelve = readOffer('Salaire mensuel brut de 3 750 €.');

    expect(vThirteen.annualCents, 4875000);
    expect(vTwelve.annualCents, 4500000);
  });

  test('« euros bruts par an » et congés en jours ouvrés', () {
    final vGuess = readOffer(
      'Rémunération : 38.400 euros bruts par an. 27 jours ouvrés de congés.',
    );

    expect(vGuess.annualCents, 3840000);
    expect(vGuess.leaveDays, 27);
  });

  test('un petit montant n\'est pas un salaire, un texte sans offre ne donne rien', () {
    expect(readOffer('Prime de 1 200 € brut annuel').annualCents, isNull);
    expect(readOffer('Bonjour, merci de votre candidature.').isEmpty, isTrue);
  });

  test('un taux d\'activité à 100 % ou hors plage est ignoré', () {
    expect(readOffer('Temps partiel : 100 %').percent, isNull);
    expect(readOffer('Quotité de travail : 5 %').percent, isNull);
    expect(readOffer('Contrat à 90 % d\'un temps plein').percent, 90);
  });

  test('les compétences citées se retrouvent, sans prendre un mot courant pour une compétence', () {
    final vGuess = readOffer(
      'Stack : Python, Docker et C++ ; CI/CD, PostgreSQL. Javascript apprécié. '
      'Vous donnez votre point de vue en équipe.',
    );

    expect(vGuess.skills, ['Python', 'JavaScript', 'C++', 'PostgreSQL', 'Docker', 'CI/CD']);
    expect(readOffer('Développeur java sans javascript').skills, ['Java', 'JavaScript']);
    expect(readOffer('Pas de technologie ici').skills, isEmpty);
  });
}
