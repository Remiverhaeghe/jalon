import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/money.dart';

JalonItem _sub(
  String pName,
  int? pAmount,
  BillingPeriod? pPeriod, {
  bool pStopped = false,
  DueFamily pFamily = DueFamily.subscription,
}) => JalonItem(
  id: pName,
  family: pFamily,
  name: pName,
  amountCents: pAmount,
  period: pPeriod,
  stopped: pStopped,
);

void main() {
  final vItems = [
    _sub('Assurance', 3840, BillingPeriod.monthly),
    _sub('Fibre', 2999, BillingPeriod.monthly),
    _sub('Streaming', 1349, BillingPeriod.monthly),
    _sub('Mobile', 1299, BillingPeriod.monthly),
  ];

  group('totaux', () {
    test('un an de paiements mensuels, en centimes', () {
      expect(yearlyCents(vItems), 113844);
    });

    test('le mois moyen est l\'année divisée par douze', () {
      expect(monthlyCents(vItems), 9487);
    });

    test('un paiement trimestriel ou annuel compte pour sa part de l\'année', () {
      final vMixed = [
        _sub('Trimestre', 3000, BillingPeriod.quarterly),
        _sub('Année', 12000, BillingPeriod.yearly),
      ];

      expect(yearlyCents(vMixed), 24000);
      expect(monthlyCents(vMixed), 2000);
    });

    test('le mois moyen s\'arrondit au centime', () {
      expect(monthlyCents([_sub('Année', 10000, BillingPeriod.yearly)]), 833);
    });

    test('les abonnements arrêtés, incomplets ou d\'une autre famille ne comptent pas', () {
      final vOthers = [
        _sub('Résilié', 1000, BillingPeriod.monthly, pStopped: true),
        _sub('Sans montant', null, BillingPeriod.monthly),
        _sub('Sans rythme', 1000, null),
        _sub('Garantie', 1000, BillingPeriod.monthly, pFamily: DueFamily.warranty),
      ];

      expect(yearlyCents(vOthers), 0);
      expect(monthlyCents(const []), 0);
    });
  });

  group('formatMoney', () {
    test('en français, espace fine entre les milliers et espace insécable avant l\'euro', () {
      expect(formatMoney(113844), '1 138,44 €');
      expect(formatMoney(9487), '94,87 €');
    });

    test('les petits montants gardent deux décimales', () {
      expect(formatMoney(5), '0,05 €');
      expect(formatMoney(0), '0,00 €');
      expect(formatMoney(100000), '1 000,00 €');
    });

    test('un nombre à sept chiffres se groupe par trois', () {
      expect(formatMoney(123456789), '1 234 567,89 €');
    });

    test('les autres langues mettent l\'euro devant', () {
      expect(formatMoney(113844, pLanguage: 'en'), '€1,138.44');
    });

    test('un montant négatif porte son signe', () {
      expect(formatMoney(-250), '-2,50 €');
      expect(formatMoney(-250, pLanguage: 'en'), '-€2.50');
    });
  });

  group('parseCents', () {
    test('lit les montants saisis à la française ou à l\'anglaise', () {
      expect(parseCents('38,40'), 3840);
      expect(parseCents('38.4'), 3840);
      expect(parseCents('38'), 3800);
      expect(parseCents(' 0,05 '), 5);
    });

    test('refuse ce qui n\'est pas un montant', () {
      expect(parseCents(''), isNull);
      expect(parseCents('abc'), isNull);
      expect(parseCents('12,345'), isNull);
      expect(parseCents('-5'), isNull);
      expect(parseCents('1 000'), isNull);
    });
  });
}
