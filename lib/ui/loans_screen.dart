import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/loan_alert.dart';
import '../logic/loans.dart';
import '../logic/money.dart';
import '../logic/papers.dart';
import '../logic/profiles.dart';
import '../logic/statement.dart' show parseSignedCents;
import '../net/pc_link.dart';
import '../state/loans_store.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/pc_bridge_store.dart';
import 'borne_mark.dart';
import 'borrowing_card.dart';
import 'loan_debits_card.dart';
import 'paper_import.dart';
import 'paper_shelf.dart';

/// Crédits suivis à la main : capital restant, fin, intérêts payés, et deux simulations (rembourser
/// une somme d'avance, racheter à un autre taux). Tout reste sur le téléphone.
class LoansScreen extends StatelessWidget {
  const LoansScreen({
    super.key,
    required this.settings,
    required this.now,
    this.papers,
    this.pcBridge,
    this.pcLink = const HttpPcLink(),
  });

  final SettingsController settings;
  final DateTime now;
  final PapersController? papers;
  final PcBridgeStore? pcBridge;
  final PcLink pcLink;

  /// Un crédit s'ajoute d'abord tout seul, d'après son tableau d'amortissement ou son contrat ;
  /// la saisie à la main reste en secours. Sans dossier de papiers, on saisit directement.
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
              key: const Key('loan-add-import'),
              leading: const Icon(Icons.auto_awesome_outlined),
              title: Text(vTexts.loansAddImport),
              subtitle: Text(vTexts.loansAddImportHint),
              onTap: () => Navigator.pop(pSheet, true),
            ),
            ListTile(
              key: const Key('loan-add-manual'),
              leading: const Icon(Icons.edit_outlined),
              title: Text(vTexts.loansAddManual),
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
    final vLoan = await showDialog<Loan>(
      context: pContext,
      builder: (pDialog) => _LoanForm(now: now),
    );
    if (vLoan != null) {
      await settings.setLoan(
        Loan(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: vLoan.name,
          principalCents: vLoan.principalCents,
          rateBp: vLoan.rateBp,
          months: vLoan.months,
          firstPayment: vLoan.firstPayment,
          ownerId: ownerForNew(settings.profileView),
        ),
      );
    }
  }

  Future<void> _askMarketRate(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vController = TextEditingController(
      text: (settings.marketRateBp / 100).toStringAsFixed(2).replaceAll('.', ','),
    );
    final vBp = await showDialog<int>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        title: Text(vTexts.loansMarketRate),
        content: TextField(
          key: const Key('loans-market-field'),
          controller: vController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(vTexts.cancel)),
          FilledButton(
            key: const Key('loans-market-save'),
            onPressed: () => Navigator.pop(pDialog, parseCents(vController.text)),
            child: Text(vTexts.save),
          ),
        ],
      ),
    );
    if (vBp != null && vBp > 0 && vBp < 3000) {
      await settings.setMarketRateBp(vBp);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
    final vMonth = DateFormat.yMMMM(vLocale.toString());

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.loansTitle),
        actions: [
          IconButton(
            key: const Key('loans-market-rate'),
            icon: const Icon(Icons.percent),
            tooltip: vTexts.loansMarketRate,
            onPressed: () => _askMarketRate(pContext),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('loan-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.loansAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilder, _) {
          final vAll = inView(settings.loans, settings.profileView, (pOne) => pOne.ownerId);

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            children: [
              if (papers != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: FilledButton.icon(
                    key: const Key('loans-import'),
                    onPressed: () => _add(pContext),
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: Text(vTexts.loansAddImport),
                  ),
                ),
              if (papers != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: PaperShelf(
                    papers: papers!,
                    view: settings.profileView,
                    kinds: const {PaperKind.loan},
                  ),
                ),
              if (papers != null)
                LoanDebitsCard(
                  papers: papers!,
                  loans: vAll,
                  onImport: () => _add(pContext),
                ),
              if (vAll.isEmpty)
                EmptyNote(
                  text: vTexts.loansEmpty,
                  icon: Icons.account_balance_outlined,
                  family: DueFamily.subscription,
                ),
              for (final vLoan in vAll) _tile(pContext, vTexts, vLoan, money, vMonth),
              BorrowingCard(loans: vAll, now: now),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(
    BuildContext pContext,
    AppLocalizations pTexts,
    Loan pLoan,
    String Function(int) pMoney,
    DateFormat pMonth,
  ) {
    final vState = loanState(pLoan, now);
    final vLastYear = loanInterestInYear(pLoan, now.year - 1);
    final vDone = pLoan.principalCents == 0
        ? 1.0
        : 1 - vState.remainingCents / pLoan.principalCents;

    return ListTile(
      key: Key('loan-${pLoan.id}'),
      title: Text(pLoan.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(value: vDone.clamp(0, 1).toDouble()),
          const SizedBox(height: 4),
          Text(
            vState.finished
                ? pTexts.loansFinished
                : pTexts.loansRemaining(
                    pMoney(vState.remainingCents),
                    pMonth.format(pLoan.endMonth),
                  ),
            key: Key('loan-remaining-${pLoan.id}'),
          ),
          Text(pTexts.loansInterestPaid(pMoney(vState.interestPaidCents))),
          if (vLastYear > 0)
            Text(
              pTexts.loansInterestYear(now.year - 1, pMoney(vLastYear)),
              key: Key('loan-interest-year-${pLoan.id}'),
            ),
          if (refinanceAlert(pLoan, now, pMarketBp: settings.marketRateBp) case final vAlert?)
            Text(
              pTexts.loansRefinanceAlert(
                (settings.marketRateBp / 100).toStringAsFixed(2),
                pMoney(vAlert.gainCents),
              ),
              key: Key('loan-rachat-${pLoan.id}'),
              style: TextStyle(color: Colors.amber.shade600),
            ),
          if (pLoan.insuranceCents > 0)
            Text(
              pTexts.loansInsurance(
                pMoney(pLoan.insuranceCents),
                pMoney(
                  pLoan.paymentCents * pLoan.months -
                      pLoan.principalCents +
                      pLoan.insuranceCents +
                      pLoan.fileFeesCents,
                ),
              ),
              key: Key('loan-cost-${pLoan.id}'),
            ),
          if (pLoan.insuranceEnd case final DateTime vEnd)
            Text(
              (insuranceMonthsLeft(pLoan, now) ?? 99) < insuranceEndWarnMonths
                  ? pTexts.loansInsuranceEndSoon(pMonth.format(vEnd))
                  : pTexts.loansInsuranceEnd(pMonth.format(vEnd)),
              key: Key('loan-insurance-end-${pLoan.id}'),
              style: (insuranceMonthsLeft(pLoan, now) ?? 99) < insuranceEndWarnMonths
                  ? TextStyle(color: Colors.amber.shade600)
                  : null,
            ),
          if (settings.rental.units.isNotEmpty)
            PopupMenuButton<String>(
              key: Key('loan-unit-${pLoan.id}'),
              onSelected: (pId) => settings.setLoan(pLoan.withRentalUnit(pId)),
              itemBuilder: (_) => [
                PopupMenuItem(value: '', child: Text(pTexts.loansUnitNone)),
                for (final vUnit in settings.rental.units)
                  PopupMenuItem(value: vUnit.id, child: Text(vUnit.name)),
              ],
              child: Text(
                settings.rental.units.any((pUnit) => pUnit.id == pLoan.rentalUnitId)
                    ? pTexts.loansUnitLinked(
                        settings.rental.units
                            .firstWhere((pUnit) => pUnit.id == pLoan.rentalUnitId)
                            .name,
                      )
                    : pTexts.loansUnitLink,
                style: TextStyle(color: Theme.of(pContext).colorScheme.primary),
              ),
            ),
          Text(
            pTexts.loansFreed(pMoney(pLoan.paymentCents)),
            key: Key('loan-freed-${pLoan.id}'),
            style: Theme.of(pContext).textTheme.bodySmall,
          ),
        ],
      ),
      onTap: vState.finished
          ? null
          : () => showDialog<void>(
              context: pContext,
              builder: (pDialog) => _Simulation(loan: pLoan, now: now),
            ),
      trailing: IconButton(
        key: Key('loan-delete-${pLoan.id}'),
        tooltip: pTexts.deleteItem,
        icon: const Icon(Icons.delete_outline),
        onPressed: () => settings.removeLoan(pLoan.id),
      ),
    );
  }
}

/// Saisie d'un crédit : ses champs vivent et se libèrent avec la boîte.
class _LoanForm extends StatefulWidget {
  const _LoanForm({required this.now});

  final DateTime now;

  @override
  State<_LoanForm> createState() => _LoanFormState();
}

class _LoanFormState extends State<_LoanForm> {
  final _name = TextEditingController();
  final _principal = TextEditingController();
  final _rate = TextEditingController();
  final _months = TextEditingController();
  late DateTime _first = DateTime(widget.now.year, widget.now.month, widget.now.day);

  @override
  void dispose() {
    _name.dispose();
    _principal.dispose();
    _rate.dispose();
    _months.dispose();
    super.dispose();
  }

  void _submit() {
    final vPrincipal = parseSignedCents(_principal.text);
    final vRate = parseSignedCents(_rate.text) ?? 0;
    final vMonths = int.tryParse(_months.text.trim());
    final vName = _name.text.trim();
    if (vName.isEmpty || vPrincipal == null || vPrincipal <= 0 || vMonths == null || vMonths <= 0) {
      return;
    }
    Navigator.of(context).pop(
      Loan(
        id: '',
        name: vName,
        principalCents: vPrincipal,
        rateBp: vRate < 0 ? 0 : vRate,
        months: vMonths,
        firstPayment: _first,
      ),
    );
  }

  Future<void> _pickDate() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _first,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (vPicked != null) {
      setState(() => _first = vPicked);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.loansAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('loan-name'),
              controller: _name,
              decoration: InputDecoration(labelText: vTexts.loansName),
            ),
            TextField(
              key: const Key('loan-principal'),
              controller: _principal,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.loansPrincipal),
            ),
            TextField(
              key: const Key('loan-rate'),
              controller: _rate,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.loansRate),
            ),
            TextField(
              key: const Key('loan-months'),
              controller: _months,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.loansMonths),
            ),
            TextButton.icon(
              key: const Key('loan-first'),
              onPressed: _pickDate,
              icon: const Icon(Icons.event),
              label: Text(
                '${vTexts.loansFirst} : ${DateFormat.yMd(Localizations.localeOf(pContext).toString()).format(_first)}',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(key: const Key('loan-save'), onPressed: _submit, child: Text(vTexts.save)),
      ],
    );
  }
}

/// Les deux simulations d'un crédit : rembourser une somme d'avance, ou racheter à un autre taux.
class _Simulation extends StatefulWidget {
  const _Simulation({required this.loan, required this.now});

  final Loan loan;
  final DateTime now;

  @override
  State<_Simulation> createState() => _SimulationState();
}

class _SimulationState extends State<_Simulation> {
  final _lump = TextEditingController();
  final _rate = TextEditingController();
  final _fees = TextEditingController();
  EarlyRepayment? _early;
  Refinance? _refi;

  @override
  void dispose() {
    _lump.dispose();
    _rate.dispose();
    _fees.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vEarly = _early;
    final vRefi = _refi;

    return AlertDialog(
      title: Text(widget.loan.name),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(vTexts.loansEarlyTitle, style: Theme.of(pContext).textTheme.titleSmall),
            TextField(
              key: const Key('sim-lump'),
              controller: _lump,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.loansLump),
            ),
            TextButton(
              key: const Key('sim-early-run'),
              onPressed: () => setState(
                () => _early = earlyRepayment(
                  widget.loan,
                  widget.now,
                  parseSignedCents(_lump.text) ?? 0,
                ),
              ),
              child: Text(vTexts.loansSimulate),
            ),
            if (vEarly != null)
              Text(
                vTexts.loansEarlyResult(vEarly.monthsSaved, money(vEarly.interestSavedCents)),
                key: const Key('sim-early-result'),
              ),
            const Divider(),
            Text(vTexts.loansRefiTitle, style: Theme.of(pContext).textTheme.titleSmall),
            TextField(
              key: const Key('sim-rate'),
              controller: _rate,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.loansNewRate),
            ),
            TextField(
              key: const Key('sim-fees'),
              controller: _fees,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.loansFees),
            ),
            TextButton(
              key: const Key('sim-refi-run'),
              onPressed: () => setState(
                () => _refi = refinance(
                  widget.loan,
                  widget.now,
                  parseSignedCents(_rate.text) ?? 0,
                  pFeesCents: parseSignedCents(_fees.text) ?? 0,
                ),
              ),
              child: Text(vTexts.loansSimulate),
            ),
            if (vRefi != null)
              Text(
                vRefi.gainCents > 0
                    ? vTexts.loansRefiGain(money(vRefi.gainCents), money(vRefi.newPaymentCents))
                    : vTexts.loansRefiNoGain(money(-vRefi.gainCents)),
                key: const Key('sim-refi-result'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.loansClose)),
      ],
    );
  }
}
