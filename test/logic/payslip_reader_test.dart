import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_reader.dart';

/// Une ligne où chaque texte commence à sa colonne, comme sur la mise en page d'un bulletin.
String _row(Map<int, String> pCells) {
  final vBuffer = StringBuffer();
  for (final vEntry in (pCells.entries.toList()..sort((pA, pB) => pA.key - pB.key))) {
    vBuffer
      ..write(' ' * (vEntry.key - vBuffer.length))
      ..write(vEntry.value);
  }

  return vBuffer.toString();
}

String _slip({List<String> pExtra = const [], Map<int, String>? pPris, Map<int, String>? pSolde}) =>
    [
      'Entreprise fictive      BULLETIN DE SALAIRE',
      'Période : Avril 2026',
      _row({10: 'Salaire de base', 80: '151.67', 93: '12.3456', 120: '1 872.34'}),
      ...pExtra,
      _row({10: 'Salaire brut', 120: '1 872.34'}),
      _row({10: 'Net payé', 120: '1 543.21'}),
      _row({12: 'Congés N-1', 32: 'Congés N'}),
      _row({0: 'Acquis', 21: '25.00', 39: '12.50'}),
      _row({
        0: 'Pris',
        ...(pPris ?? {21: '25.00', 40: '2.50'}),
      }),
      _row({
        0: 'Solde',
        ...(pSolde ?? {40: '10.00'}),
      }),
    ].join('\n');

void main() {
  final vApril = DateTime(2026, 4, 17);

  test('le salaire de base, le taux et le mois se lisent', () {
    final vSlip = readPayslip(_slip(), vApril)!;

    expect(vSlip.period, DateTime(2026, 4));
    expect(vSlip.baseCents, 187234);
    expect(vSlip.rateTenThousandths, 123456);
    expect(vSlip.bonusCents, 0);
  });

  test('le net à payer se lit aussi sur la ligne « 6000 Net à payer », pas avant impôt', () {
    const vText = '''
1500   Salaire de base TH        100.00    0.500    1.00000       50.00
Net à payer avant impôt sur le revenu                              480.00
6000   Net à payer                                                 455.50
''';

    expect(readPayslip(vText, DateTime(2026, 3))?.netCents, 45550);
  });

  test('une prime s\'ajoute, plusieurs primes se cumulent', () {
    final vSlip = readPayslip(
      _slip(
        pExtra: [
          _row({10: 'Prime de Noël', 120: '300.00'}),
          _row({10: 'Prime exceptionnelle', 120: '1 050.50'}),
        ],
      ),
      vApril,
    )!;

    expect(vSlip.bonusCents, 135050);
  });

  test('les congés se rangent par colonne, une colonne vide ne décale rien', () {
    final vSlip = readPayslip(_slip(), vApril)!;

    expect(vSlip.leavePrevAcquired, 2500);
    expect(vSlip.leaveCurAcquired, 1250);
    expect(vSlip.leavePrevTaken, 2500);
    expect(vSlip.leaveCurTaken, 250);
    expect(vSlip.leavePrevBalance, isNull);
    expect(vSlip.leaveCurBalance, 1000);
  });

  test('un solde dans la seule colonne N-1 reste en N-1', () {
    final vSlip = readPayslip(_slip(pPris: {22: '9.00'}, pSolde: {22: '4.00'}), vApril)!;

    expect(vSlip.leavePrevTaken, 900);
    expect(vSlip.leaveCurTaken, isNull);
    expect(vSlip.leavePrevBalance, 400);
    expect(vSlip.leaveCurBalance, isNull);
  });

  test('sans tableau des congés, le reste du bulletin se lit quand même', () {
    final vSlip = readPayslip(
      _row({10: 'Salaire de base', 80: '151.67', 93: '12.3456', 120: '1 872.34'}),
      vApril,
    )!;

    expect(vSlip.baseCents, 187234);
    expect(vSlip.leaveCurAcquired, isNull);
  });

  test('le bulletin garde le profil donné', () {
    expect(readPayslip(_slip(), vApril, pOwnerId: 'conjointe')!.ownerId, 'conjointe');
  });

  test('un texte sans ligne « salaire de base » n\'est pas un bulletin', () {
    expect(readPayslip('Facture d\'électricité', vApril), isNull);
    expect(readPayslip('', vApril), isNull);
  });

  test('sans taux à quatre décimales ni montant, ces valeurs restent vides', () {
    final vSlip = readPayslip('Salaire de base', vApril)!;

    expect(vSlip.baseCents, isNull);
    expect(vSlip.rateTenThousandths, isNull);
  });

  test('un montant sans centimes à la fin de la ligne n\'est pas pris pour le salaire', () {
    final vSlip = readPayslip('Salaire de base   151.67   12.3456   1872', vApril)!;

    expect(vSlip.baseCents, isNull);
    expect(vSlip.rateTenThousandths, 123456);
  });

  test('une ligne « Prime » au milieu d\'une phrase n\'est pas une prime', () {
    final vSlip = readPayslip(
      [
        _row({10: 'Salaire de base', 120: '1 872.34'}),
        _row({10: 'Cumul de la prime annuelle', 120: '999.00'}),
      ].join('\n'),
      vApril,
    )!;

    expect(vSlip.bonusCents, 0);
  });

  test('le net payé se lit à la fin de sa ligne', () {
    expect(readPayslip(_slip(), vApril)!.netCents, 154321);
  });

  test('« net à payer avant impôt » n\'est pas le net payé', () {
    final vSlip = readPayslip(
      [
        _row({10: 'Salaire de base', 120: '1 872.34'}),
        _row({10: 'Net à payer avant impôt sur le revenu', 120: '1 700.00'}),
      ].join('\n'),
      vApril,
    )!;

    expect(vSlip.netCents, isNull);
  });

  test('l\'intéressement et la participation se cumulent, pas la part de l\'employeur', () {
    final vSlip = readPayslip(
      _slip(
        pExtra: [
          _row({10: 'Intéressement', 120: '210.00'}),
          _row({10: 'Participation', 120: '90.50'}),
          _row({10: 'Participation employeur mutuelle', 120: '40.00'}),
          _row({10: 'Participation aux frais de transport', 120: '30.00'}),
          _row({10: 'CSG sur participation', 120: '7.00'}),
        ],
      ),
      vApril,
    )!;

    expect(vSlip.profitShareCents, 30050);
  });

  test('sans ligne d\'intéressement, rien n\'est compté', () {
    expect(readPayslip(_slip(), vApril)!.profitShareCents, 0);
  });

  test('deux tableaux de totaux : brut, net imposable et coût employeur se lisent', () {
    const vText = '''
Entreprise fictive      BULLETIN DE SALAIRE
1500   Salaire de base TH        100.00    0.500    1.00000       50.00
Bases de calcul            Brut      Plafond SS
Mensuel                    1 200.00    3 864.00
Cumul                      3 600.00   11 592.00
Montants à déclarer        Net imposable   Coût global
Mensuel                    1 000.00        1 500.00
Cumul                      3 000.00        4 500.00
''';
    final vSlip = readPayslip(vText, DateTime(2026, 3));

    expect(vSlip?.grossCents, 120000);
    expect(vSlip?.taxableCents, 100000);
    expect(vSlip?.employerCostCents, 150000);
  });

  test('l\'horaire mensuel du contrat donne le taux d\'activité', () {
    const vText = '''
1500   Salaire de base TH        121.33    0.500    1.00000       60.00
Horaire contrat : 121.33 h
''';

    expect(readPayslip(vText, DateTime(2026, 3))?.activityPercent, 80);
  });

  test('un horaire de temps plein ou hors plage ne donne rien de faux', () {
    const vText = '''
1500   Salaire de base TH        151.67    0.500    1.00000       60.00
Horaire contrat : 151.67 h
''';
    const vOut = '''
1500   Salaire de base TH        151.67    0.500    1.00000       60.00
Horaire contrat : 300.00 h
''';

    expect(readPayslip(vText, DateTime(2026, 3))?.activityPercent, 100);
    expect(readPayslip(vOut, DateTime(2026, 3))?.activityPercent, isNull);
  });

  test('la part du SMIC écrite sur le bulletin se lit', () {
    const vBefore = '''
1500   Salaire de base TH        121.33    0.500    1.00000       60.00
Rémunération : 124,50 % SMIC
''';
    const vAfter = '''
1500   Salaire de base TH        121.33    0.500    1.00000       60.00
% SMIC : 98,4
''';

    expect(readPayslip(vBefore, DateTime(2026, 3))?.smicPercent, 125);
    expect(readPayslip(vAfter, DateTime(2026, 3))?.smicPercent, 98);
    expect(readPayslip('Salaire de base 1 000,00', DateTime(2026, 3))?.smicPercent, isNull);
  });
}
