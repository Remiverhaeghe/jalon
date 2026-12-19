import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/profiles.dart';
import '../logic/health_claims.dart';
import '../logic/money.dart';
import '../state/settings_controller.dart';
import 'borne_mark.dart';
import 'claim_dialogs.dart';

/// Remboursements de santé : ce qui a été avancé, ce qui est revenu et le reste à charge ; un soin
/// sans remboursement depuis plus d'un mois est signalé.
class ClaimsScreen extends StatelessWidget {
  const ClaimsScreen({super.key, required this.settings, this.clock = DateTime.now});

  final SettingsController settings;
  final DateTime Function() clock;

  Future<void> _add(BuildContext pContext) async {
    final vChoice = await askClaim(pContext);
    if (vChoice == null) {
      return;
    }
    final vNow = clock();
    await settings.setClaims([
      HealthClaim(
        id: vNow.microsecondsSinceEpoch.toString(),
        label: vChoice.label,
        who: vChoice.who,
        date: DateTime(vNow.year, vNow.month, vNow.day),
        paidCents: vChoice.paidCents,
        ownerId: ownerForNew(settings.profileView),
      ),
      ...settings.claims,
    ]);
  }

  Future<void> _refund(BuildContext pContext, HealthClaim pClaim) async {
    final vCents = await askRefund(pContext);
    if (vCents == null) {
      return;
    }
    await settings.setClaims([
      for (final vClaim in settings.claims)
        if (vClaim.id == pClaim.id) vClaim.withRefund(vCents) else vClaim,
    ]);
  }

  Future<void> _remove(HealthClaim pClaim) => settings.setClaims([
    for (final vClaim in settings.claims)
      if (vClaim.id != pClaim.id) vClaim,
  ]);

  String _status(
    AppLocalizations pTexts,
    HealthClaim pClaim,
    DateFormat pFormat,
    String Function(int) pMoney,
    bool pLate,
  ) {
    final vDate = pFormat.format(pClaim.date);
    final vOut = pClaim.outOfPocketCents;
    if (vOut != null) {
      return pTexts.claimDone(vDate, pMoney(pClaim.paidCents), pMoney(vOut));
    }

    return pLate
        ? pTexts.claimLate(vDate, pMoney(pClaim.paidCents))
        : pTexts.claimWaiting(vDate, pMoney(pClaim.paidCents));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vFormat = DateFormat.yMd(vLanguage);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.claimsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('claim-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.claimAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pContext, _) {
          final vClaims = inView(settings.claims, settings.profileView, (pClaim) => pClaim.ownerId);
          if (vClaims.isEmpty) {
            return EmptyNote(
              text: vTexts.claimsEmpty,
              icon: Icons.health_and_safety_outlined,
              family: DueFamily.warranty,
            );
          }
          final vNow = clock();
          final vTotals = claimTotals(vClaims, vNow.year);
          final vLate = lateClaims(vClaims, vNow).map((vClaim) => vClaim.id).toSet();

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
            children: [
              ListTile(
                key: const Key('claims-totals'),
                title: Text(vTexts.claimsTotals(money(vTotals.paid), money(vTotals.outOfPocket))),
                subtitle: vTotals.pending > 0
                    ? Text(vTexts.claimsPending(money(vTotals.pending)))
                    : null,
              ),
              for (final vClaim in vClaims)
                ListTile(
                  key: Key('claim-${vClaim.id}'),
                  title: Text(
                    vClaim.who.isEmpty ? vClaim.label : '${vClaim.label} (${vClaim.who})',
                  ),
                  subtitle: Text(
                    _status(vTexts, vClaim, vFormat, money, vLate.contains(vClaim.id)),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (vClaim.isPending)
                        IconButton(
                          key: Key('claim-refund-${vClaim.id}'),
                          tooltip: vTexts.claimRefundTitle,
                          icon: const Icon(Icons.price_check),
                          onPressed: () => _refund(pContext, vClaim),
                        ),
                      IconButton(
                        key: Key('claim-remove-${vClaim.id}'),
                        tooltip: vTexts.deleteItem,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _remove(vClaim),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
