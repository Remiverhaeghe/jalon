import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/convention_minimum.dart';
import 'package:jalon/logic/payslip_job.dart';

JobFacts job({String? convention = 'Syntec', String? coefficient = '170'}) =>
    JobFacts(asOf: DateTime(2026, 11), convention: convention, coefficient: coefficient);

void main() {
  group('isSyntec', () {
    test('le nom courant, le nom long et le numéro se reconnaissent', () {
      for (final vText in [
        'SYNTEC',
        'Convention collective Syntec-Cinov',
        'Bureaux d\'études techniques, cabinets d\'ingénieurs-conseils',
        'IDCC 1486',
        'Bureaux d\'etudes techniques',
        'Bureaux d’études techniques',
      ]) {
        expect(isSyntec(vText), isTrue, reason: vText);
      }
    });

    test('une autre convention ou rien ne passe pas', () {
      expect(isSyntec(null), isFalse);
      expect(isSyntec('Métallurgie'), isFalse);
      expect(isSyntec('IDCC 14860'), isFalse);
    });
  });

  group('syntecLevel', () {
    test('la grille a dix-sept niveaux, chacun reconnu par son coefficient', () {
      const vCoefficients = [
        240, 250, 275, 310, 355, 400, 450, 500, //
        95, 100, 105, 115, 130, 150, 170, 210, 270,
      ];
      for (final vCoefficient in vCoefficients) {
        expect(syntecLevel('$vCoefficient')?.coefficient, vCoefficient);
      }
      expect(vCoefficients.toSet(), hasLength(17));
    });

    test('le coefficient se lit même entouré de texte, et un inconnu rend null', () {
      expect(syntecLevel('coeff. 170')?.minimumCents, 365000);
      expect(syntecLevel('170')?.isManager, isTrue);
      expect(syntecLevel('400')?.isManager, isFalse);
      expect(syntecLevel('999'), isNull);
      expect(syntecLevel('abc'), isNull);
      expect(syntecLevel(null), isNull);
    });

    test('quelques minima de la grille, au centime', () {
      expect(syntecLevel('95')?.minimumCents, 213500);
      expect(syntecLevel('115')?.minimumCents, 253000);
      expect(syntecLevel('270')?.minimumCents, 575500);
      expect(syntecLevel('500')?.minimumCents, 249000);
    });
  });

  group('syntecMinimum', () {
    final vNow = DateTime(2026, 11, 15);

    test('hors Syntec ou sans niveau de grille, rien', () {
      expect(syntecMinimum(job(convention: 'Métallurgie'), 400000, vNow), isNull);
      expect(syntecMinimum(job(coefficient: '999'), 400000, vNow), isNull);
      expect(syntecMinimum(job(coefficient: null), 400000, vNow), isNull);
    });

    test('un brut au minimum ou au-dessus est au-dessus, sans écart', () {
      final vAt = syntecMinimum(job(), 365000, vNow)!;
      final vOver = syntecMinimum(job(), 410000, vNow)!;

      expect(vAt.verdict, MinimumVerdict.above);
      expect(vOver.verdict, MinimumVerdict.above);
      expect(vOver.gapCents, 0);
      expect(vOver.raisedBySmic, isFalse);
      expect(vOver.level.position, '3.1');
    });

    test('un brut en dessous dit ce qu\'il manque', () {
      final vBelow = syntecMinimum(job(), 340000, vNow)!;

      expect(vBelow.verdict, MinimumVerdict.below);
      expect(vBelow.gapCents, 25000);
    });

    test('sans bulletin chiffré, le minimum se donne sans verdict', () {
      final vNone = syntecMinimum(job(), null, vNow)!;

      expect(vNone.verdict, isNull);
      expect(vNone.gapCents, 0);
      expect(vNone.dueCents, 365000);
    });

    test('le SMIC relève le minimum quand la grille passe dessous, à partir de sa date', () {
      final vBefore = syntecMinimum(job(coefficient: '240'), 185000, DateTime(2026, 5, 31))!;
      final vJune = syntecMinimum(job(coefficient: '240'), 185000, DateTime(2026, 6))!;
      final vDecember = syntecMinimum(job(coefficient: '275'), 190000, DateTime(2026, 12, 1))!;

      expect(vBefore.dueCents, 181500);
      expect(vBefore.verdict, MinimumVerdict.above);
      expect(vJune.dueCents, 186702);
      expect(vJune.raisedBySmic, isTrue);
      expect(vJune.verdict, MinimumVerdict.below);
      expect(vDecember.dueCents, 189735);
      expect(vDecember.verdict, MinimumVerdict.above);
    });
  });

  test('le niveau suivant de la grille, dans la même famille', () {
    expect(nextSyntecLevel('240')?.coefficient, 250);
    expect(nextSyntecLevel('coeff. 95')?.coefficient, 100);
    expect(nextSyntecLevel('450')?.coefficient, 500);
    expect(nextSyntecLevel('500'), isNull);
    expect(nextSyntecLevel('270'), isNull);
    expect(nextSyntecLevel('inconnu'), isNull);
    expect(nextSyntecLevel(null), isNull);
  });
}
