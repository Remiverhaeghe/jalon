import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/appearance.dart';

void main() {
  test('la taille du texte se ramène à la plus proche proposée', () {
    expect(normalizeTextScale(null), 1);
    expect(normalizeTextScale('grand'), 1);
    expect(normalizeTextScale(double.nan), 1);
    expect(normalizeTextScale(1.3), 1.3);
    expect(normalizeTextScale(1.2), 1.15);
    expect(normalizeTextScale(5), 1.3);
    expect(normalizeTextScale(0), 0.9);
  });

  test('une langue inconnue revient à celle du téléphone', () {
    expect(normalizeLanguage('en'), 'en');
    expect(normalizeLanguage('fr'), 'fr');
    expect(normalizeLanguage('de'), 'system');
    expect(normalizeLanguage(null), 'system');
  });
}
