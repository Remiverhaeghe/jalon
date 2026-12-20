import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/home_cards.dart';

void main() {
  test('sans choix, l\'ordre d\'origine ; avec un choix partiel, le reste suit', () {
    expect(orderedCards(null), HomeCard.values);
    expect(orderedCards(['budget', 'tax']), [
      HomeCard.budget,
      HomeCard.tax,
      HomeCard.week,
      HomeCard.rental,
    ]);
  });

  test('noms inconnus et doublons sont écartés', () {
    expect(orderedCards(['budget', 'inconnue', 'budget']).first, HomeCard.budget);
    expect(orderedCards(['budget', 'inconnue', 'budget']), hasLength(HomeCard.values.length));
    expect(orderedCards(42), HomeCard.values);
  });

  test('les cartes masquées se lisent dans les noms enregistrés', () {
    expect(hiddenCards(['week', 'x']), {HomeCard.week});
    expect(hiddenCards(null), isEmpty);
  });
}
