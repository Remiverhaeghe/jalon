import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../state/papers_controller.dart';
import 'paper_shelf.dart';
import '../logic/advances.dart';
import '../logic/diversification.dart';
import '../logic/due.dart';
import '../logic/holdings_stale.dart';
import '../logic/wealth_outlook.dart';
import '../logic/loans.dart';
import '../logic/money.dart';
import '../logic/money_export.dart';
import '../logic/net_worth.dart';
import '../logic/profiles.dart';
import '../state/advances_store.dart';
import '../state/holdings_store.dart';
import '../state/loans_store.dart';
import '../state/net_worth_now.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'borne_mark.dart';
import 'figure_row.dart';
import 'places_curve_screen.dart';
import 'product_sheets_section.dart';

/// Patrimoine saisi à la main : comptes et placements, disponible ou bloqué, et le net après les
/// crédits suivis. Tout reste sur le téléphone.
class HoldingsScreen extends StatelessWidget {
  const HoldingsScreen({
    super.key,
    required this.settings,
    required this.now,
    this.sharer,
    this.papers,
  });

  final SettingsController settings;
  final PapersController? papers;
  final DateTime now;

  /// Feuille de partage de l'export CSV ; sans elle, le bouton d'export est absent.
  final FileSharer? sharer;

  Future<void> _export() => sharer!.shareText(
    'jalon-saisies.csv',
    moneyExportCsv(
      pHoldings: settings.holdings,
      pLoans: settings.loans,
      pAdvances: settings.advances,
      pGoals: settings.goals,
      pNow: now,
    ),
    pMime: 'text/csv',
  );

  Future<void> _add(BuildContext pContext) async {
    final vHolding = await showDialog<Holding>(
      context: pContext,
      builder: (pDialog) => _HoldingForm(now: now),
    );
    if (vHolding != null) {
      await settings.setHolding(
        Holding(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: vHolding.name,
          kind: vHolding.kind,
          cents: vHolding.cents,
          ownerId: ownerForNew(settings.profileView),
          place: vHolding.place,
          openedOn: vHolding.openedOn,
        ),
      );
      await _record();
    }
  }

  /// Ce qu'on doit rendre à des proches, d'après les avances « Je dois » pas encore rendues.
  int _held() => advanceBalance(
    inView(settings.advances, settings.profileView, (pOne) => pOne.ownerId),
    now,
  ).iOweCents;

  NetWorth _worth() {
    final vAll = inView(settings.holdings, settings.profileView, (pOne) => pOne.ownerId);
    final vDebt = inView(
      settings.loans,
      settings.profileView,
      (pOne) => pOne.ownerId,
    ).fold(0, (pSum, pOne) => pSum + loanState(pOne, now).remainingCents);

    return netWorthOf(vAll, pDebtCents: vDebt, pHeldCents: _held());
  }

  Future<void> _record() =>
      settings.recordNetWorthNow(now, _worth().netCents, pPlaces: placeCentsNow(settings));

  Future<void> _askGoal(BuildContext pContext) async {
    final vCents = await showDialog<int>(
      context: pContext,
      builder: (pDialog) => const _GoalForm(),
    );
    if (vCents != null) {
      await settings.setNetWorthGoal(vCents);
    }
  }

  Widget _goal(
    BuildContext pContext,
    AppLocalizations pTexts,
    int pNetCents,
    String Function(int) pMoney,
  ) {
    final vGoal = settings.netWorthGoalCents;

    return ListTile(
      key: const Key('holdings-goal'),
      leading: const Icon(Icons.flag_outlined),
      title: Text(vGoal == 0 ? pTexts.holdingsGoalSet : pTexts.holdingsGoalOf(pMoney(vGoal))),
      subtitle: vGoal == 0
          ? null
          : LinearProgressIndicator(
              key: const Key('holdings-goal-progress'),
              value: goalProgress(pNetCents, vGoal),
              minHeight: 8,
            ),
      onTap: () => _askGoal(pContext),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.holdingsTitle),
        actions: [
          if (sharer != null)
            IconButton(
              key: const Key('holdings-export'),
              tooltip: vTexts.holdingsExport,
              icon: const Icon(Icons.ios_share),
              onPressed: _export,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('holding-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.holdingsAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilder, _) {
          final vAll = inView(settings.holdings, settings.profileView, (pOne) => pOne.ownerId);
          final vDebt = inView(
            settings.loans,
            settings.profileView,
            (pOne) => pOne.ownerId,
          ).fold(0, (pSum, pOne) => pSum + loanState(pOne, now).remainingCents);
          final vWorth = netWorthOf(vAll, pDebtCents: vDebt, pHeldCents: _held());

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            children: [
              if (papers != null)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: PaperShelf(
                    papers: papers!,
                    kinds: const {
                      PaperKind.lifeInsurance,
                      PaperKind.investmentSheet,
                      PaperKind.savingsStatement,
                    },
                  ),
                ),
              ProductSheetsSection(settings: settings, now: now),
              if (vAll.isEmpty)
                EmptyNote(
                  text: vTexts.holdingsEmpty,
                  icon: Icons.savings_outlined,
                  family: DueFamily.subscription,
                )
              else ...[
                FigureRow(
                  key: const Key('holdings-summary'),
                  figures: [
                    Figure(label: vTexts.holdingsTotal, value: money(vWorth.totalCents)),
                    Figure(label: vTexts.holdingsNet, value: money(vWorth.netCents)),
                    if (vWorth.heldCents > 0)
                      Figure(label: vTexts.holdingsHeld, value: money(vWorth.heldCents)),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: LinearProgressIndicator(
                    key: const Key('holdings-share'),
                    value: vWorth.availableShare.clamp(0, 1).toDouble(),
                    minHeight: 10,
                  ),
                ),
                FigureRow(
                  key: const Key('holdings-split'),
                  figures: [
                    Figure(label: vTexts.holdingsAvailable, value: money(vWorth.availableCents)),
                    Figure(label: vTexts.holdingsBlocked, value: money(vWorth.blockedCents)),
                  ],
                ),
              ],
              if (vAll.isNotEmpty) _Places(holdings: vAll, money: money),
              if (staleHoldings(vAll, now).isNotEmpty)
                ListTile(
                  key: const Key('holdings-stale'),
                  leading: Icon(Icons.update, color: Colors.amber.shade600),
                  title: Text(vTexts.holdingsStale(staleHoldings(vAll, now).length)),
                ),
              if (vAll.isNotEmpty) _goal(pContext, vTexts, vWorth.netCents, money),
              if (settings.netWorthHistory.length > 1)
                _Curve(
                  key: const Key('holdings-curve'),
                  points: settings.netWorthHistory,
                  month: DateFormat.MMM(Localizations.localeOf(pContext).toString()),
                ),
              if (settings.netWorthHistory.any((pOne) => pOne.places.isNotEmpty))
                ListTile(
                  key: const Key('holdings-places-curve'),
                  leading: const Icon(Icons.stacked_line_chart),
                  title: Text(vTexts.placesCurveTitle),
                  onTap: () => Navigator.of(pContext).push(
                    MaterialPageRoute<void>(builder: (_) => PlacesCurveScreen(settings: settings)),
                  ),
                ),
              for (final vOne in beneficiaryDue(vAll, now))
                ListTile(
                  key: Key('beneficiary-${vOne.id}'),
                  leading: Icon(Icons.family_restroom, color: Colors.amber.shade600),
                  title: Text(vTexts.beneficiaryCheck(vOne.name)),
                  trailing: TextButton(
                    key: Key('beneficiary-done-${vOne.id}'),
                    onPressed: () => settings.setHolding(vOne.beneficiaryChecked(now)),
                    child: Text(vTexts.beneficiaryDone),
                  ),
                ),
              for (final vMark in holdingMilestones(vAll, now))
                ListTile(
                  key: Key('milestone-${vMark.holding.id}'),
                  leading: Icon(
                    vMark.reached ? Icons.celebration_outlined : Icons.event_outlined,
                    color: vMark.reached ? Colors.green.shade400 : null,
                  ),
                  title: Text(switch ((vMark.kind, vMark.reached)) {
                    (MilestoneKind.lifeInsuranceEightYears, true) => vTexts.milestoneLifeDone(
                      vMark.holding.name,
                    ),
                    (MilestoneKind.lifeInsuranceEightYears, false) => vTexts.milestoneLifeSoon(
                      vMark.holding.name,
                      DateFormat.yMd(
                        Localizations.localeOf(pContext).toString(),
                      ).format(vMark.date),
                    ),
                    (MilestoneKind.peaFiveYears, true) => vTexts.milestonePeaDone(
                      vMark.holding.name,
                    ),
                    (MilestoneKind.peaFiveYears, false) => vTexts.milestonePeaSoon(
                      vMark.holding.name,
                      DateFormat.yMd(
                        Localizations.localeOf(pContext).toString(),
                      ).format(vMark.date),
                    ),
                  }),
                ),
              for (final vOne in vAll)
                ListTile(
                  key: Key('holding-${vOne.id}'),
                  leading: Icon(
                    vOne.kind == HoldingKind.blocked ? Icons.lock_outline : Icons.lock_open,
                    color: staleHoldings([vOne], now).isEmpty ? null : Colors.amber.shade600,
                  ),
                  title: Text(vOne.name),
                  subtitle: Text('${placeLabel(vTexts, placeOf(vOne))} · ${money(vOne.cents)}'),
                  trailing: IconButton(
                    key: Key('holding-delete-${vOne.id}'),
                    tooltip: vTexts.deleteItem,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await settings.removeHolding(vOne.id);
                      await _record();
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Saisie d'un compte : ses champs vivent et se libèrent avec la boîte.
class _HoldingForm extends StatefulWidget {
  const _HoldingForm({required this.now});

  final DateTime now;

  @override
  State<_HoldingForm> createState() => _HoldingFormState();
}

class _HoldingFormState extends State<_HoldingForm> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  var _kind = HoldingKind.available;
  var _place = HoldingPlace.bank;
  DateTime? _opened;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final vCents = parseCents(_amount.text);
    final vName = _name.text.trim();
    if (vName.isEmpty || vCents == null) {
      return;
    }
    Navigator.of(context).pop(
      Holding(id: '', name: vName, kind: _kind, cents: vCents, place: _place, openedOn: _opened),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.holdingsAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('holding-name'),
              controller: _name,
              decoration: InputDecoration(labelText: vTexts.holdingsName),
            ),
            TextField(
              key: const Key('holding-amount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.holdingsAmount),
            ),
            const SizedBox(height: 8),
            SegmentedButton<HoldingKind>(
              key: const Key('holding-kind'),
              segments: [
                ButtonSegment(value: HoldingKind.available, label: Text(vTexts.holdingsAvailable)),
                ButtonSegment(value: HoldingKind.blocked, label: Text(vTexts.holdingsBlocked)),
              ],
              selected: {_kind},
              onSelectionChanged: (pSet) => setState(() => _kind = pSet.first),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              key: const Key('holding-opened'),
              icon: const Icon(Icons.event_outlined),
              label: Text(
                _opened == null
                    ? vTexts.holdingsOpenedOn
                    : DateFormat.yMd(Localizations.localeOf(pContext).toString()).format(_opened!),
              ),
              onPressed: () async {
                final vPicked = await showDatePicker(
                  context: pContext,
                  initialDate: _opened ?? widget.now,
                  firstDate: DateTime(1980),
                  lastDate: widget.now,
                );
                if (vPicked != null) {
                  setState(() => _opened = vPicked);
                }
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              key: const Key('holding-place'),
              spacing: 8,
              children: [
                for (final vPlace in HoldingPlace.values)
                  ChoiceChip(
                    key: Key('holding-place-${vPlace.name}'),
                    label: Text(placeLabel(vTexts, vPlace)),
                    selected: _place == vPlace,
                    onSelected: (_) => setState(() => _place = vPlace),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(key: const Key('holding-save'), onPressed: _submit, child: Text(vTexts.save)),
      ],
    );
  }
}

/// Courbe du patrimoine net, un trait par mois relevé : la plus haute valeur fait la hauteur pleine.
class _Curve extends StatelessWidget {
  const _Curve({super.key, required this.points, required this.month});

  final List<NetWorthPoint> points;
  final DateFormat month;

  @override
  Widget build(BuildContext pContext) {
    final vLow = points.map((pOne) => pOne.netCents).reduce((pA, pB) => pA < pB ? pA : pB);
    final vHigh = points.map((pOne) => pOne.netCents).reduce((pA, pB) => pA > pB ? pA : pB);
    final vSpan = vHigh - vLow == 0 ? 1 : vHigh - vLow;
    final vColor = Theme.of(pContext).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SizedBox(
        height: 96,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final vOne in points.length > 12 ? points.sublist(points.length - 12) : points)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        key: Key('curve-${vOne.month.year}-${vOne.month.month}'),
                        height: 8 + 56 * (vOne.netCents - vLow) / vSpan,
                        color: vColor,
                      ),
                      Text(
                        month.format(vOne.month),
                        style: Theme.of(pContext).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Saisie de l'objectif : le champ vit et se libère avec la boîte.
class _GoalForm extends StatefulWidget {
  const _GoalForm();

  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.holdingsGoalSet),
      content: TextField(
        key: const Key('holdings-goal-amount'),
        controller: _amount,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: vTexts.holdingsAmount),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('holdings-goal-save'),
          onPressed: () {
            final vCents = parseCents(_amount.text);
            if (vCents != null) {
              Navigator.of(pContext).pop(vCents);
            }
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

/// Le nom d'un lieu : banque, assurance vie, bourse, épargne salariale.
String placeLabel(AppLocalizations pTexts, HoldingPlace pPlace) => switch (pPlace) {
  HoldingPlace.bank => pTexts.holdingsPlaceBank,
  HoldingPlace.lifeInsurance => pTexts.holdingsPlaceLife,
  HoldingPlace.stocks => pTexts.holdingsPlaceStocks,
  HoldingPlace.employeeSavings => pTexts.holdingsPlaceSalary,
};

IconData _placeIcon(HoldingPlace pPlace) => switch (pPlace) {
  HoldingPlace.bank => Icons.account_balance_outlined,
  HoldingPlace.lifeInsurance => Icons.shield_outlined,
  HoldingPlace.stocks => Icons.show_chart,
  HoldingPlace.employeeSavings => Icons.work_outline,
};

/// « Où est mon argent » : une ligne par lieu avec son total, sa part sur une barre et le nombre
/// de comptes.
class _Places extends StatelessWidget {
  const _Places({required this.holdings, required this.money});

  final List<Holding> holdings;
  final String Function(int) money;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vTotals = placeTotals(holdings);
    final vSum = vTotals.fold(0, (pSum, pOne) => pSum + pOne.cents);
    final vDiversity = diversification(holdings);

    return Card(
      key: const Key('holdings-places'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(vTexts.holdingsWhere, style: Theme.of(pContext).textTheme.titleSmall),
            const SizedBox(height: 8),
            if (vDiversity != null)
              Row(
                key: Key('diversity-${vDiversity.light.name}'),
                children: [
                  Icon(
                    Icons.circle,
                    size: 16,
                    color: switch (vDiversity.light) {
                      DiversityLight.good => Colors.green.shade400,
                      DiversityLight.watch => Colors.amber.shade600,
                      DiversityLight.bad => Theme.of(pContext).colorScheme.error,
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(switch (vDiversity.light) {
                      DiversityLight.good => vTexts.diversityGood,
                      DiversityLight.watch || DiversityLight.bad => vTexts.diversityBiggest(
                        vDiversity.biggest.percent,
                        placeLabel(vTexts, vDiversity.biggest.place),
                      ),
                    }),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            for (final vOne in vTotals)
              Padding(
                key: Key('place-${vOne.place.name}'),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_placeIcon(vOne.place), size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text('${placeLabel(vTexts, vOne.place)} · ${vOne.count}')),
                        Text(
                          '${money(vOne.cents)} · ${vSum <= 0 ? 0 : (vOne.cents * 100 / vSum).round()} %',
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: vSum <= 0 ? 0 : (vOne.cents / vSum).clamp(0, 1).toDouble(),
                      minHeight: 6,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
