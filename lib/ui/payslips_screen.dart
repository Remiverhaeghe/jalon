import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/linked_flows.dart';
import '../logic/money.dart';
import '../logic/papers.dart';
import '../logic/payslip_codec.dart';
import '../logic/payslip_job.dart';
import '../logic/payslips.dart';
import '../logic/profiles.dart';
import '../logic/statement.dart';
import '../state/job_store.dart';
import '../state/papers_controller.dart';
import '../net/pc_link.dart';
import '../state/settings_controller.dart';
import '../storage/pc_bridge_store.dart';
import 'borne_mark.dart';
import 'expandable_text.dart';
import 'job_card.dart';
import 'job_edit_dialog.dart';
import 'paper_import.dart';

/// Contrôle des bulletins de paie : on saisit ce qu'on lit sur chacun, l'écran signale ce qui bouge
/// d'un mois sur l'autre (taux, primes, congés). Les bulletins restent sur le téléphone.
class PayslipsScreen extends StatelessWidget {
  const PayslipsScreen({
    super.key,
    required this.settings,
    this.papers,
    this.statementLines,
    this.pcBridge,
    this.pcLink = const HttpPcLink(),
  });

  final SettingsController settings;

  /// Papiers : un bulletin saisi dont la fiche de paie est rangée dans un dossier est marqué.
  final PapersController? papers;

  /// Lignes des relevés rangés, lues en arrière-plan : le salaire de chaque bulletin y est cherché.
  final Future<List<StatementLine>>? statementLines;

  /// Pont PC : les bulletins posés sur l'ordinateur peuvent être pris directement.
  final PcBridgeStore? pcBridge;
  final PcLink pcLink;

  bool _hasPaper(DateTime pPeriod) =>
      papers?.data.papers.any(
        (pPaper) =>
            pPaper.kind == PaperKind.payslip &&
            pPaper.period.year == pPeriod.year &&
            pPaper.period.month == pPeriod.month,
      ) ??
      false;

  /// « versé le … » quand le salaire est dans les relevés, « pas vu » quand les relevés couvrent le
  /// mois sans le montrer ; rien quand aucun relevé ne couvre le mois.
  String? _salaryText(
    AppLocalizations pTexts,
    List<StatementLine>? pLines,
    DateTime pPeriod,
    String pLang, {
    int? pNetCents,
  }) {
    if (pLines == null || pLines.isEmpty) {
      return null;
    }
    final vFlow = findSalary(pLines, pPeriod);
    if (vFlow != null) {
      final vDate = DateFormat.MMMd(pLang).format(vFlow.date);
      if (pNetCents != null && (vFlow.cents - pNetCents).abs() > 100) {
        return pTexts.payslipsPaidGap(
          vDate,
          formatMoney((vFlow.cents - pNetCents).abs(), pLanguage: pLang),
        );
      }

      return pTexts.payslipsPaidOn(vDate);
    }
    final vStart = DateTime(pPeriod.year, pPeriod.month);
    final vEnd = DateTime(pPeriod.year, pPeriod.month + 2);
    final vCovered = pLines.any(
      (pLine) => !pLine.date.isBefore(vStart) && pLine.date.isBefore(vEnd),
    );

    return vCovered ? pTexts.payslipsNotSeen : null;
  }

  String _nameOf(String pOwnerId) {
    for (final vProfile in settings.profiles) {
      if (vProfile.id == pOwnerId) {
        return vProfile.name;
      }
    }

    return '';
  }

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

  /// Un bulletin s'ajoute d'abord tout seul, d'après son document ; la saisie à la main reste en
  /// secours. Sans dossier de papiers, on saisit directement.
  Future<void> _add(BuildContext pContext) async {
    final vPapers = papers;
    if (vPapers == null) {
      return _addByHand(pContext);
    }
    final vTexts = AppLocalizations.of(pContext);
    final vChoice = await showModalBottomSheet<bool>(
      context: pContext,
      builder: (pSheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('payslip-add-import'),
              leading: const Icon(Icons.auto_awesome_outlined),
              title: Text(vTexts.payslipsAddImport),
              subtitle: Text(vTexts.payslipsAddImportHint),
              onTap: () => Navigator.pop(pSheet, true),
            ),
            ListTile(
              key: const Key('payslip-add-manual'),
              leading: const Icon(Icons.edit_outlined),
              title: Text(vTexts.payslipsAddManual),
              onTap: () => Navigator.pop(pSheet, false),
            ),
          ],
        ),
      ),
    );
    if (vChoice == null || !pContext.mounted) {
      return;
    }
    if (vChoice) {
      await importPaper(pContext, vPapers, settings: settings, pcBridge: pcBridge, pcLink: pcLink);

      return;
    }

    return _addByHand(pContext);
  }

  Future<void> _addByHand(BuildContext pContext) async {
    final vSlip = await showDialog<PayslipFacts>(
      context: pContext,
      builder: (_) => _PayslipDialog(now: DateTime.now()),
    );
    if (vSlip != null) {
      await settings.setPayslip(vSlip.withOwner(ownerForNew(settings.profileView)));
    }
  }

  Future<void> _limits(BuildContext pContext) async {
    final vLimits = await showDialog<({int? leave, int? minimum})>(
      context: pContext,
      builder: (_) => _LimitsDialog(
        leaveCenti: settings.payslipLeaveCenti,
        minimumBase: settings.payslipMinimumBase,
      ),
    );
    if (vLimits != null) {
      await settings.setPayslipLimits(
        pLeaveCenti: vLimits.leave,
        pMinimumBaseCents: vLimits.minimum,
      );
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLang = _lang(pContext);

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.payslipsTitle),
        actions: [
          IconButton(
            key: const Key('payslip-limits'),
            icon: const Icon(Icons.tune),
            tooltip: vTexts.payslipsLimits,
            onPressed: () => _limits(pContext),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('payslip-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.payslipsAdd),
      ),
      body: FutureBuilder<List<StatementLine>>(
        future: statementLines,
        builder: (pBuilder, pLines) => ListenableBuilder(
          listenable: settings,
          builder: (pBuilder, _) {
            final vSlips = inView(
              settings.payslips,
              settings.profileView,
              (pSlip) => pSlip.ownerId,
            );
            final vFindings = analyzePayslipsByOwner(
              vSlips,
              pAnnualLeaveCenti: settings.payslipLeaveCenti,
              pMinimumBaseCents: settings.payslipMinimumBase,
            );

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                if (settings.jobOf(ownerForNew(settings.profileView)) case final JobFacts vJob) ...[
                  JobCard(
                    job: vJob,
                    last: vSlips.isEmpty ? null : vSlips.last,
                    previous: settings.previousJobOf(ownerForNew(settings.profileView)),
                    now: DateTime.now(),
                    onEdit: () => showJobEdit(
                      pContext,
                      settings,
                      ownerForNew(settings.profileView),
                      vJob,
                      pNow: DateTime.now(),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                ExpandableText(vTexts.payslipsIntro),
                const SizedBox(height: 16),
                if (vSlips.isEmpty)
                  EmptyNote(
                    text: vTexts.payslipsEmpty,
                    icon: Icons.receipt_long_outlined,
                    family: DueFamily.subscription,
                  )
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
                      key: Key('slip-${vSlip.period.toIso8601String()}${vSlip.ownerId}'),
                      title: Text(_month(pContext, vSlip.period)),
                      subtitle: Text(
                        [
                          if (vSlip.baseCents != null)
                            formatMoney(vSlip.baseCents!, pLanguage: vLang),
                          if (settings.profileView.isAll && vSlip.ownerId.isNotEmpty)
                            _nameOf(vSlip.ownerId),
                          if (_hasPaper(vSlip.period)) vTexts.payslipsHavePaper,
                          ?_salaryText(
                            vTexts,
                            pLines.data,
                            vSlip.period,
                            vLang,
                            pNetCents: vSlip.netCents,
                          ),
                        ].join(' · '),
                      ),
                      trailing: IconButton(
                        key: Key('slip-delete-${vSlip.period.toIso8601String()}${vSlip.ownerId}'),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: vTexts.payslipsDelete,
                        onPressed: () =>
                            settings.removePayslip(vSlip.period, pOwnerId: vSlip.ownerId),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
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

/// Seuils du contrôle : droit annuel aux congés et salaire de base minimal de la convention.
class _LimitsDialog extends StatefulWidget {
  const _LimitsDialog({required this.leaveCenti, required this.minimumBase});

  final int leaveCenti;
  final int? minimumBase;

  @override
  State<_LimitsDialog> createState() => _LimitsDialogState();
}

class _LimitsDialogState extends State<_LimitsDialog> {
  late final _leave = TextEditingController(text: formatDays(widget.leaveCenti));
  late final _minimum = TextEditingController(
    text: widget.minimumBase == null ? '' : formatDays(widget.minimumBase!),
  );

  @override
  void dispose() {
    _leave.dispose();
    _minimum.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    const vKeyboard = TextInputType.numberWithOptions(decimal: true);

    return AlertDialog(
      title: Text(vTexts.payslipsLimits),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('limit-leave'),
            controller: _leave,
            keyboardType: vKeyboard,
            decoration: InputDecoration(labelText: vTexts.payslipsLimitLeave),
          ),
          TextField(
            key: const Key('limit-minimum'),
            controller: _minimum,
            keyboardType: vKeyboard,
            decoration: InputDecoration(labelText: vTexts.payslipsLimitMinimum),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.papersCancel)),
        FilledButton(
          key: const Key('limit-save'),
          onPressed: () => Navigator.pop(pContext, (
            leave: parseCenti(_leave.text),
            minimum: parseCenti(_minimum.text),
          )),
          child: Text(vTexts.papersSave),
        ),
      ],
    );
  }
}
