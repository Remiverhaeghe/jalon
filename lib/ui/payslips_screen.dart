import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/payslip_codec.dart';
import '../logic/payslips.dart';
import '../state/settings_controller.dart';

/// Contrôle des bulletins de paie : on saisit ce qu'on lit sur chacun, l'écran signale ce qui bouge
/// d'un mois sur l'autre (taux, primes, congés). Les bulletins restent sur le téléphone.
class PayslipsScreen extends StatelessWidget {
  const PayslipsScreen({super.key, required this.settings});

  final SettingsController settings;

  String _lang(BuildContext pContext) => Localizations.localeOf(pContext).languageCode;

  String _month(BuildContext pContext, DateTime pPeriod) =>
      DateFormat.yMMMM(_lang(pContext)).format(pPeriod);

  String _finding(BuildContext pContext, PayslipFinding pFinding) {
    final vTexts = AppLocalizations.of(pContext);
    final vLang = _lang(pContext);
    final vMonth = _month(pContext, pFinding.period);
    final vValue = pFinding.value ?? 0;
    final vExpected = pFinding.expected ?? 0;
    String days(int pCenti) => formatDays(pCenti, pLanguage: vLang);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLang);

    return switch (pFinding.kind) {
      PayslipFindingKind.rateRaise => vTexts.findingRateRaise(
        vMonth,
        formatPercent(vValue, pLanguage: vLang),
      ),
      PayslipFindingKind.rateDrop => vTexts.findingRateDrop(
        vMonth,
        formatPercent(vValue.abs(), pLanguage: vLang),
      ),
      PayslipFindingKind.baseDrop => vTexts.findingBaseDrop(
        vMonth,
        formatPercent(vValue.abs(), pLanguage: vLang),
      ),
      PayslipFindingKind.bonus => vTexts.findingBonus(vMonth, money(vValue)),
      PayslipFindingKind.belowMinimum => vTexts.findingBelowMinimum(
        vMonth,
        money(vValue),
        money(vExpected),
      ),
      PayslipFindingKind.leaveBalanceMismatch => vTexts.findingLeaveBalance(
        vMonth,
        days(vValue),
        days(vExpected),
      ),
      PayslipFindingKind.leaveAcquisitionGap => vTexts.findingLeaveAcquisition(
        vMonth,
        days(vValue),
        days(vExpected),
      ),
      PayslipFindingKind.leaveTakenDecreased => vTexts.findingLeaveTaken(
        vMonth,
        days(vValue),
        days(vExpected),
      ),
      PayslipFindingKind.leaveRolloverMismatch => vTexts.findingLeaveRollover(
        vMonth,
        days(vValue),
        days(vExpected),
      ),
      PayslipFindingKind.leaveExpiring => vTexts.findingLeaveExpiring(vMonth, days(vValue)),
    };
  }

  Future<void> _add(BuildContext pContext) async {
    final vSlip = await showDialog<PayslipFacts>(
      context: pContext,
      builder: (_) => _PayslipDialog(now: DateTime.now()),
    );
    if (vSlip != null) {
      await settings.setPayslip(vSlip);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLang = _lang(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.payslipsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('payslip-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.payslipsAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilder, _) {
          final vSlips = settings.payslips;
          final vFindings = analyzePayslips(vSlips);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              Text(vTexts.payslipsIntro),
              const SizedBox(height: 16),
              if (vSlips.isEmpty)
                Text(vTexts.payslipsEmpty)
              else ...[
                Text(vTexts.payslipsFindings, style: Theme.of(pContext).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (vFindings.isEmpty)
                  Text(vTexts.payslipsAllGood, key: const Key('payslips-ok'))
                else
                  for (final vFinding in vFindings)
                    ListTile(
                      key: Key(
                        'finding-${vFinding.kind.name}-${vFinding.period.toIso8601String()}',
                      ),
                      leading: const Icon(Icons.warning_amber_outlined),
                      title: Text(_finding(pContext, vFinding)),
                    ),
                const SizedBox(height: 16),
                Text(vTexts.payslipsList, style: Theme.of(pContext).textTheme.titleMedium),
                for (final vSlip in vSlips.reversed)
                  ListTile(
                    key: Key('slip-${vSlip.period.toIso8601String()}'),
                    title: Text(_month(pContext, vSlip.period)),
                    subtitle: Text(
                      vSlip.baseCents == null
                          ? ''
                          : formatMoney(vSlip.baseCents!, pLanguage: vLang),
                    ),
                    trailing: IconButton(
                      key: Key('slip-delete-${vSlip.period.toIso8601String()}'),
                      icon: const Icon(Icons.delete_outline),
                      tooltip: vTexts.payslipsDelete,
                      onPressed: () => settings.removePayslip(vSlip.period),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Saisie d'un bulletin : le mois, le salaire, le taux et les congés tels qu'ils sont écrits.
class _PayslipDialog extends StatefulWidget {
  const _PayslipDialog({required this.now});

  final DateTime now;

  @override
  State<_PayslipDialog> createState() => _PayslipDialogState();
}

class _PayslipDialogState extends State<_PayslipDialog> {
  late DateTime _period = DateTime(widget.now.year, widget.now.month);
  final _base = TextEditingController();
  final _rate = TextEditingController();
  final _bonus = TextEditingController();
  final _prevBalance = TextEditingController();
  final _curAcquired = TextEditingController();
  final _curTaken = TextEditingController();
  final _curBalance = TextEditingController();

  @override
  void dispose() {
    for (final vController in [
      _base,
      _rate,
      _bonus,
      _prevBalance,
      _curAcquired,
      _curTaken,
      _curBalance,
    ]) {
      vController.dispose();
    }
    super.dispose();
  }

  Future<void> _pickMonth() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _period,
      firstDate: DateTime(2000),
      lastDate: DateTime(widget.now.year + 1),
      initialDatePickerMode: DatePickerMode.year,
    );
    if (vPicked != null) {
      setState(() => _period = DateTime(vPicked.year, vPicked.month));
    }
  }

  Widget _field(Key pKey, TextEditingController pController, String pLabel) => TextField(
    key: pKey,
    controller: pController,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: pLabel),
  );

  void _save() {
    Navigator.pop(
      context,
      PayslipFacts(
        period: _period,
        baseCents: parseCenti(_base.text),
        rateTenThousandths: parseTenThousandths(_rate.text),
        bonusCents: parseCenti(_bonus.text) ?? 0,
        leavePrevBalance: parseCenti(_prevBalance.text),
        leaveCurAcquired: parseCenti(_curAcquired.text),
        leaveCurTaken: parseCenti(_curTaken.text),
        leaveCurBalance: parseCenti(_curBalance.text),
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLang = Localizations.localeOf(pContext).languageCode;

    return AlertDialog(
      title: Text(vTexts.payslipsAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton(
              key: const Key('payslip-month'),
              onPressed: _pickMonth,
              child: Text(DateFormat.yMMMM(vLang).format(_period)),
            ),
            _field(const Key('payslip-base'), _base, vTexts.payslipsBase),
            _field(const Key('payslip-rate'), _rate, vTexts.payslipsRate),
            _field(const Key('payslip-bonus'), _bonus, vTexts.payslipsBonus),
            _field(const Key('payslip-prev-balance'), _prevBalance, vTexts.payslipsPrevBalance),
            _field(const Key('payslip-cur-acquired'), _curAcquired, vTexts.payslipsCurAcquired),
            _field(const Key('payslip-cur-taken'), _curTaken, vTexts.payslipsCurTaken),
            _field(const Key('payslip-cur-balance'), _curBalance, vTexts.payslipsCurBalance),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.papersCancel)),
        FilledButton(
          key: const Key('payslip-save'),
          onPressed: _save,
          child: Text(vTexts.papersSave),
        ),
      ],
    );
  }
}
