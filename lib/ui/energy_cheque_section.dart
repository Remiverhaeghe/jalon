import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/energy_cheque.dart';
import '../logic/money.dart';
import '../logic/papers.dart';
import '../state/energy_cheque_store.dart';
import '../state/settings_controller.dart';
import 'plain_expansion.dart';

/// Chèques énergie d'un dossier : un feu par chèque (gris : à envoyer, orange : pas encore tout vu
/// sur une facture, vert : tout est utilisé) et le choix de celui à qui il est remis.
class EnergyChequeSection extends StatelessWidget {
  const EnergyChequeSection({super.key, required this.settings, required this.papers});

  final SettingsController settings;
  final List<Paper> papers;

  @override
  Widget build(BuildContext pContext) => ListenableBuilder(
    listenable: settings,
    builder: (pContext, _) {
      final vBook = settings.chequeBook;
      final vCheques = [
        for (final vPaper in papers)
          if (vPaper.kind == PaperKind.energyCheque && vBook.amounts.containsKey(vPaper.id)) vPaper,
      ];
      if (vCheques.isEmpty) {
        return const SizedBox.shrink();
      }
      final vTexts = AppLocalizations.of(pContext);
      final vLanguage = Localizations.localeOf(pContext).languageCode;

      return PlainExpansion(
        tileKey: const Key('energy-cheques'),
        icon: Icons.bolt_outlined,
        tilePadding: null,
        title: vTexts.chequeSectionTitle,
        initiallyExpanded: true,
        children: [
          for (final vPaper in vCheques)
            _row(pContext, vTexts, vLanguage, vBook, vPaper, vBook.amounts[vPaper.id]!),
        ],
      );
    },
  );

  Widget _row(
    BuildContext pContext,
    AppLocalizations pTexts,
    String pLanguage,
    ChequeBook pBook,
    Paper pPaper,
    int pAmount,
  ) {
    final vStatus = chequeStatus(
      pPaperId: pPaper.id,
      pYear: pPaper.period.year,
      pAmountCents: pAmount,
      pBook: pBook,
    );
    final vScheme = Theme.of(pContext).colorScheme;
    final (vIcon, vColor, vText) = switch (vStatus.light) {
      ChequeLight.notSent => (Icons.radio_button_unchecked, null, pTexts.chequeNotSent),
      ChequeLight.sentUnchecked => (Icons.send_outlined, vScheme.primary, pTexts.chequeSent),
      ChequeLight.waiting => (Icons.hourglass_empty, Colors.orange, pTexts.chequeWaiting),
      ChequeLight.partial => (
        Icons.timelapse,
        Colors.orange,
        pTexts.chequePartial(
          formatMoney(vStatus.usedCents, pLanguage: pLanguage),
          formatMoney(pAmount, pLanguage: pLanguage),
        ),
      ),
      ChequeLight.used => (Icons.check_circle, Colors.green, pTexts.chequeUsed),
    };

    return ListTile(
      key: Key('cheque-${pPaper.id}'),
      dense: true,
      leading: Icon(vIcon, color: vColor, key: Key('cheque-light-${vStatus.light.name}')),
      title: Text('${pPaper.period.year} · ${formatMoney(pAmount, pLanguage: pLanguage)}'),
      subtitle: Text(vText),
      trailing: PopupMenuButton<ChequeRecipient?>(
        key: Key('cheque-menu-${pPaper.id}'),
        icon: const Icon(Icons.send_outlined),
        tooltip: pTexts.chequeSendTo,
        onSelected: (pTo) => settings.setChequeBook(
          pBook.withSent(
            pPaper.id,
            pTo == null ? null : ChequeSent(to: pTo, on: DateTime.now()),
          ),
        ),
        itemBuilder: (_) => [
          for (final vTo in ChequeRecipient.values)
            PopupMenuItem<ChequeRecipient?>(value: vTo, child: Text(_recipient(pTexts, vTo))),
          if (pBook.sent.containsKey(pPaper.id))
            PopupMenuItem<ChequeRecipient?>(value: null, child: Text(pTexts.chequeNotSent)),
        ],
      ),
    );
  }

  String _recipient(AppLocalizations pTexts, ChequeRecipient pTo) => switch (pTo) {
    ChequeRecipient.supplier => pTexts.chequeToSupplier,
    ChequeRecipient.online => pTexts.chequeToOnline,
    ChequeRecipient.fuel => pTexts.chequeToFuel,
    ChequeRecipient.landlord => pTexts.chequeToLandlord,
    ChequeRecipient.home => pTexts.chequeToHome,
  };
}
