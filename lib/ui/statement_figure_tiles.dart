import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/key_figures.dart';
import 'key_tiles.dart';
import 'theme.dart';

/// Entrées, sorties, solde et dépense moyenne d'un mois sur la période lue, en tuiles.
Widget statementFigureTiles(
  BuildContext pContext,
  AppLocalizations pTexts,
  StatementFigures pFigures,
) {
  final vColors = JalonColors.of(pContext);
  final vLocale = Localizations.localeOf(pContext);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
  final vDate = DateFormat.yMMMd(vLocale.toString());
  final vPeriod = pTexts.tilePeriod(vDate.format(pFigures.first), vDate.format(pFigures.last));

  return KeyTileGrid(
    tiles: [
      KeyTile(
        icon: Icons.south_west,
        label: pTexts.tileIncome,
        value: money(pFigures.income),
        detail: vPeriod,
        color: vColors.upkeep,
        valueKey: const Key('tile-income'),
      ),
      KeyTile(
        icon: Icons.north_east,
        label: pTexts.tileSpending,
        value: money(pFigures.spending),
        detail: vPeriod,
        valueKey: const Key('tile-spending'),
      ),
      KeyTile(
        icon: Icons.account_balance_wallet_outlined,
        label: pTexts.tileBalance,
        value: money(pFigures.balance),
        color: pFigures.balance < 0 ? Theme.of(pContext).colorScheme.error : vColors.warranty,
        valueKey: const Key('tile-statement-balance'),
      ),
      KeyTile(
        icon: Icons.calendar_month_outlined,
        label: pTexts.tilePerMonth,
        value: money(pFigures.spendingPerMonth),
        color: vColors.muted,
        valueKey: const Key('tile-per-month'),
      ),
    ],
  );
}
