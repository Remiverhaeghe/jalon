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
    test('masqués, les montants deviennent des points', () {
      addTearDown(() => hideAmounts = false);
      hideAmounts = true;

      expect(formatMoney(113844), '••• €');
      expect(formatMoney(-500, pLanguage: 'en'), '€•••');
    });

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

  group('suspension et entretien', () {
    final vNow = DateTime(2026, 12, 6);

    test('un abonnement suspendu sort des totaux quand on donne la date', () {
      final vPaused = _sub(
        'Abo',
        1000,
        BillingPeriod.monthly,
      ).copyWith(pausedUntil: DateTime(2027, 1, 1));

      expect(yearlyCents([vPaused], pNow: vNow), 0);
      expect(yearlyCents([vPaused]), 12000);
      expect(monthlyCents([vPaused], pNow: vNow), 0);
      expect(yearlyCents([vPaused], pNow: DateTime(2027, 1, 1)), 12000);
    });

    JalonItem upkeep({int? pMonths = 12, List<int?> pCosts = const [], bool pStopped = false}) =>
        JalonItem(
          id: 'u',
          family: DueFamily.upkeep,
          name: 'Chaudière',
          everyMonths: pMonths,
          stopped: pStopped,
          history: [
            for (var i = 0; i < pCosts.length; i++)
              DoneEntry(date: DateTime(2020 + i), costCents: pCosts[i]),
          ],
        );

    test('le coût annuel d\'un entretien est le coût moyen ramené à un an', () {
      expect(
        upkeepYearlyCents([
          upkeep(pCosts: [8000, 10000]),
        ]),
        9000,
      );
      expect(
        upkeepYearlyCents([
          upkeep(pMonths: 6, pCosts: [8000]),
        ]),
        16000,
      );
      expect(
        upkeepYearlyCents([
          upkeep(pMonths: 24, pCosts: [8000]),
        ]),
        4000,
      );
    });

    test('un entretien sans coût, sans rythme ou mis de côté ne compte pas', () {
      expect(upkeepYearlyCents([upkeep()]), 0);
      expect(
        upkeepYearlyCents([
          upkeep(pCosts: [null]),
        ]),
        0,
      );
      expect(
        upkeepYearlyCents([
          upkeep(pMonths: null, pCosts: [8000]),
        ]),
        0,
      );
      expect(
        upkeepYearlyCents([
          upkeep(pMonths: 0, pCosts: [8000]),
        ]),
        0,
      );
      expect(
        upkeepYearlyCents([
          upkeep(pCosts: [8000], pStopped: true),
        ]),
        0,
      );
      expect(upkeepYearlyCents([_sub('Abo', 1000, BillingPeriod.monthly)]), 0);
    });
  });

  group('coût et économie sur la durée', () {
    test('subscriptionYearlyCents compte un abonnement résilié, pas une autre famille', () {
      expect(subscriptionYearlyCents(_sub('Abo', 1399, BillingPeriod.monthly)), 16788);
      expect(
        subscriptionYearlyCents(_sub('Abo', 1399, BillingPeriod.monthly, pStopped: true)),
        16788,
      );
      expect(subscriptionYearlyCents(_sub('Abo', 5000, BillingPeriod.quarterly)), 20000);
      expect(subscriptionYearlyCents(_sub('Sans', null, BillingPeriod.monthly)), 0);
      expect(subscriptionYearlyCents(_sub('Chaudière', 9000, null, pFamily: DueFamily.upkeep)), 0);
    });

    test('savedYearlyCents additionne seulement les abonnements résiliés', () {
      final vMixed = [
        _sub('En cours', 1000, BillingPeriod.monthly),
        _sub('Résilié', 1399, BillingPeriod.monthly, pStopped: true),
        _sub('Autre', 12000, BillingPeriod.yearly, pStopped: true),
      ];

      expect(savedYearlyCents(vMixed), 16788 + 12000);
      expect(yearlyCents(vMixed), 12000);
    });

    test('perMonthCents et overHorizonCents projettent un total annuel', () {
      expect(perMonthCents(16788), 1399);
      expect(perMonthCents(10000), 833);
      expect(overHorizonCents(16788), 167880);
      expect(costHorizonYears, 10);
    });
  });
}
