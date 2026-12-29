import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/l10n/gen/app_localizations_fr.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/logic/real_worth.dart';
import 'package:jalon/ui/profile_sheet_share.dart';

void main() {
  final vTexts = AppLocalizationsFr();
  String money(int pCents) => '${pCents / 100} €';

  test('la fiche dit où est l\'argent et quels crédits courent, et rien sans données', () {
    final vLines = wealthSheetLines(
      vTexts,
      const [
        Holding(id: 'a', name: 'Compte fictif', kind: HoldingKind.available, cents: 150000),
        Holding(id: 'b', name: 'Assurance vie fictive', kind: HoldingKind.blocked, cents: 500000),
      ],
      [
        Loan(
          id: 'c',
          name: 'Prêt fictif',
          principalCents: 1200000,
          rateBp: 0,
          months: 12,
          firstPayment: DateTime(2026, 6, 5),
        ),
        Loan(
          id: 'd',
          name: 'Prêt fini',
          principalCents: 100000,
          rateBp: 0,
          months: 2,
          firstPayment: DateTime(2020, 1, 5),
        ),
      ],
      DateTime(2026, 12, 28),
      money,
    );

    expect(vLines, contains('# Où est mon argent'));
    expect(vLines.where((pLine) => pLine.startsWith('Compte fictif')).single, contains('1500.0 €'));
    expect(vLines.where((pLine) => pLine.startsWith('Assurance vie fictive')), hasLength(1));
    expect(vLines.where((pLine) => pLine.startsWith('Prêt fictif')), hasLength(1));
    expect(vLines.where((pLine) => pLine.startsWith('Prêt fini')), isEmpty);
    expect(wealthSheetLines(vTexts, const [], const [], DateTime(2026, 12, 28), money), isEmpty);
  });

  test(
    'la fiche ajoute l\'organisme, les frais par an et le net après impôt quand ils sont connus',
    () {
      final vLines = wealthSheetLines(
        vTexts,
        [
          Holding(
            id: 'b',
            name: 'Assurance vie fictive',
            kind: HoldingKind.blocked,
            cents: 2000000,
            place: HoldingPlace.lifeInsurance,
            openedOn: DateTime(2022),
          ),
        ],
        const [],
        DateTime(2026, 12, 28),
        money,
        pCosts: const [
          HoldingCosts(
            holdingId: 'b',
            organization: 'Banque fictive',
            investedCents: 1500000,
            annualFeeBp: 85,
          ),
        ],
      );

      final vLine = vLines.where((pLine) => pLine.startsWith('Assurance vie fictive')).single;
      expect(vLine, contains('Banque fictive'));
      expect(vLine, contains('Frais de gestion'));
      expect(vLine, contains('net après impôt'));
    },
  );
}
