import 'package:flutter/material.dart';

import '../logic/statement_bank.dart';

/// Initiales affichées dans la pastille d'une banque (jamais son logo officiel, qui est une marque
/// déposée).
String bankInitials(StatementBank pBank) => switch (pBank) {
  StatementBank.creditAgricole => 'CA',
  StatementBank.bnpParibas => 'BNP',
  StatementBank.societeGenerale => 'SG',
  StatementBank.banquePostale => 'LBP',
  StatementBank.lcl => 'LCL',
  StatementBank.cic => 'CIC',
  StatementBank.creditMutuel => 'CM',
  StatementBank.caisseEpargne => 'CE',
  StatementBank.banquePopulaire => 'BP',
  StatementBank.boursorama => 'BO',
  StatementBank.hsbc => 'HSBC',
  StatementBank.ing => 'ING',
  StatementBank.fortuneo => 'FO',
  StatementBank.helloBank => 'HB',
  StatementBank.n26 => 'N26',
  StatementBank.revolut => 'RE',
  StatementBank.qonto => 'QO',
  StatementBank.unknown => '?',
};

/// Couleur propre à une banque, choisie ici et sans lien avec sa charte graphique.
Color bankColor(StatementBank pBank) =>
    HSLColor.fromAHSL(1, (pBank.index * 47 % 360).toDouble(), 0.45, 0.45).toColor();

/// Pastille ronde d'une banque : ses initiales sur une couleur à elle, pour la repérer d'un coup
/// d'œil dans les listes.
class BankBadge extends StatelessWidget {
  const BankBadge({super.key, required this.bank, this.size = 28});

  final StatementBank bank;
  final double size;

  @override
  Widget build(BuildContext pContext) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bankColor(bank), shape: BoxShape.circle),
      child: Text(
        bankInitials(bank),
        maxLines: 1,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * (bankInitials(bank).length > 2 ? 0.28 : 0.38),
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}
