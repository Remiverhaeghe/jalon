import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/payslip_tax_check.dart';
import '../logic/tax_history.dart';
import '../state/settings_controller.dart';
import '../state/tax_history_store.dart';

/// Avis d'impôt d'une année à l'autre : on saisit l'année, le revenu et l'impôt de chaque avis, et
/// l'écran montre l'écart avec l'année d'avant. Tout reste sur le téléphone.
class TaxHistoryScreen extends StatelessWidget {
  const TaxHistoryScreen({super.key, required this.settings});

  final SettingsController settings;

  Future<void> _add(BuildContext pContext) async {
    final vNotice = await showDialog<TaxNotice>(
      context: pContext,
      builder: (pDialog) => const _NoticeForm(),
    );
    if (vNotice != null) {
      await settings.setTaxNoticeOfYear(vNotice);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    String signed(int pCents) => '${pCents > 0 ? '+' : ''}${money(pCents)}';

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.taxHistoryTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('notice-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.taxHistoryAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilder, _) {
          final vChanges = taxChanges(settings.taxNotices);

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            children: [
              if (vChanges.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(vTexts.taxHistoryEmpty, key: const Key('notice-empty')),
                ),
              for (final vChange in vChanges)
                ListTile(
                  key: Key('notice-${vChange.notice.year}'),
                  title: Text('${vChange.notice.year}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${vTexts.taxHistoryIncome} ${money(vChange.notice.incomeCents)}'
                        '${vChange.incomeDeltaCents == null ? '' : ' (${signed(vChange.incomeDeltaCents!)})'}',
                      ),
                      Text(
                        '${vTexts.taxHistoryTax} ${money(vChange.notice.taxCents)}'
                        '${vChange.taxDeltaCents == null ? '' : ' (${signed(vChange.taxDeltaCents!)})'}',
                        key: Key('notice-tax-${vChange.notice.year}'),
                      ),
                      if (payslipTaxableCheck(vChange.notice, settings.payslips) case final vExact
                          when vExact.state != PayslipTaxState.unknown)
                        Text(
                          vExact.state == PayslipTaxState.ok
                              ? vTexts.taxCheckExactOk(vExact.percent)
                              : vTexts.taxCheckExactGap(vExact.percent, money(vExact.taxableCents)),
                          key: Key('notice-exact-${vChange.notice.year}'),
                          style: TextStyle(
                            color: vExact.state == PayslipTaxState.ok
                                ? null
                                : Colors.amber.shade600,
                          ),
                        )
                      else if (payslipTaxCheck(vChange.notice, settings.payslips) case final vCheck
                          when vCheck.state != PayslipTaxState.unknown)
                        Text(
                          vCheck.state == PayslipTaxState.ok
                              ? vTexts.taxCheckOk(vCheck.percent)
                              : vTexts.taxCheckGap(vCheck.percent, money(vCheck.paidCents)),
                          key: Key('notice-check-${vChange.notice.year}'),
                          style: TextStyle(
                            color: vCheck.state == PayslipTaxState.ok
                                ? null
                                : Colors.amber.shade600,
                          ),
                        ),
                    ],
                  ),
                  trailing: IconButton(
                    key: Key('notice-delete-${vChange.notice.year}'),
                    tooltip: vTexts.deleteItem,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => settings.removeTaxNoticeOfYear(vChange.notice.year),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Saisie d'un avis : ses champs vivent et se libèrent avec la boîte.
class _NoticeForm extends StatefulWidget {
  const _NoticeForm();

  @override
  State<_NoticeForm> createState() => _NoticeFormState();
}

class _NoticeFormState extends State<_NoticeForm> {
  final _year = TextEditingController();
  final _income = TextEditingController();
  final _tax = TextEditingController();

  @override
  void dispose() {
    _year.dispose();
    _income.dispose();
    _tax.dispose();
    super.dispose();
  }

  void _submit() {
    final vYear = int.tryParse(_year.text.trim());
    final vIncome = parseCents(_income.text);
    final vTax = parseCents(_tax.text);
    if (vYear == null || vYear < 2000 || vYear > 2100 || vIncome == null || vTax == null) {
      return;
    }
    Navigator.of(context).pop(TaxNotice(year: vYear, incomeCents: vIncome, taxCents: vTax));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.taxHistoryAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('notice-year'),
              controller: _year,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.taxHistoryYear),
            ),
            TextField(
              key: const Key('notice-income'),
              controller: _income,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.taxHistoryIncome),
            ),
            TextField(
              key: const Key('notice-tax'),
              controller: _tax,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.taxHistoryTax),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(key: const Key('notice-save'), onPressed: _submit, child: Text(vTexts.save)),
      ],
    );
  }
}
