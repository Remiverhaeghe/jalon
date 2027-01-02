import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/item.dart';
import '../logic/people.dart' show formatFrenchDate, parseFrenchDate;
import '../logic/money.dart';
import '../logic/profiles.dart';
import '../logic/trip_plan.dart';
import '../logic/trips.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import 'borne_mark.dart';
import 'trip_bills_screen.dart';
import 'trip_departure_screen.dart';

/// Voyages : destination, dates, voyageurs, et les soucis de pièce d'identité à régler avant de partir.
class TripsScreen extends StatelessWidget {
  const TripsScreen({
    super.key,
    required this.settings,
    this.papers,
    this.items,
    required this.now,
  });

  final SettingsController settings;

  /// Dossiers de papiers, pour lire les pièces d'identité des voyageurs ; sans eux, pas d'alerte.
  final PapersController? papers;

  /// Éléments, pour mettre des abonnements en pause pendant le voyage ; sans eux, pas de bouton.
  final ItemsController? items;
  final DateTime Function() now;

  String _nameOf(AppLocalizations pTexts, String pId) {
    if (pId == Profile.meId) {
      return pTexts.profileMe;
    }
    for (final vProfile in settings.profiles) {
      if (vProfile.id == pId) {
        return vProfile.name;
      }
    }

    return pTexts.profileMe;
  }

  Future<void> _edit(BuildContext pContext, [Trip? pTrip]) async {
    final vResult = await showDialog<Trip>(
      context: pContext,
      builder: (pDialog) => _TripDialog(
        trip: pTrip,
        settings: settings,
        newId: now().microsecondsSinceEpoch.toString(),
      ),
    );
    if (vResult != null) {
      await settings.setTrip(vResult);
    }
  }

  static String _checkLabel(AppLocalizations pTexts, TripCheck pCheck) => switch (pCheck) {
    TripCheck.insurance => pTexts.tripCheckInsurance,
    TripCheck.healthCard => pTexts.tripCheckHealthCard,
    TripCheck.visa => pTexts.tripCheckVisa,
    TripCheck.mailProxy => pTexts.tripCheckMail,
    TripCheck.subscriptions => pTexts.tripCheckSubscriptions,
    TripCheck.medication => pTexts.tripCheckMedication,
    TripCheck.bookings => pTexts.tripCheckBookings,
    TripCheck.luggage => pTexts.tripCheckLuggage,
    TripCheck.bankCard => pTexts.tripCheckBankCard,
    TripCheck.vaccines => pTexts.tripCheckVaccines,
    TripCheck.adapter => pTexts.tripCheckAdapter,
  };

  /// Liste « avant de partir » : chaque case cochée est gardée tout de suite.
  Future<void> _checklist(BuildContext pContext, Trip pTrip) => showDialog<void>(
    context: pContext,
    builder: (pDialog) => ListenableBuilder(
      listenable: settings,
      builder: (pBuilder, _) {
        final vTexts = AppLocalizations.of(pBuilder);
        final vTrip = settings.trips.where((pOther) => pOther.id == pTrip.id).firstOrNull ?? pTrip;

        return AlertDialog(
          title: Text(vTexts.tripChecklistTitle(vTrip.destination)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final vCheck in tripChecksFor(tripZoneOf(vTrip.destination)))
                  CheckboxListTile(
                    key: Key('trip-check-${vCheck.name}'),
                    value: vTrip.isDone(vCheck),
                    title: Text(_checkLabel(vTexts, vCheck)),
                    onChanged: (pOn) => settings.setTrip(
                      vTrip.copyWith(
                        done: [
                          for (final vName in vTrip.done)
                            if (vName != vCheck.name) vName,
                          if (pOn ?? false) vCheck.name,
                        ],
                      ),
                    ),
                  ),
                if (items case final ItemsController vItems)
                  if (pausableForTrip(vItems.allItems, vTrip, now()).isNotEmpty)
                    TextButton.icon(
                      key: const Key('trip-pause'),
                      onPressed: () => _pause(pBuilder, vItems, vTrip),
                      icon: const Icon(Icons.pause_circle_outline),
                      label: Text(vTexts.tripPauseAction),
                    ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(pDialog).pop(),
              child: Text(vTexts.papersClose),
            ),
          ],
        );
      },
    ),
  );

  /// Choix des abonnements à mettre en pause jusqu'au retour.
  Future<void> _pause(BuildContext pContext, ItemsController pItems, Trip pTrip) async {
    final vChosen = await showDialog<List<JalonItem>>(
      context: pContext,
      builder: (pDialog) => _PauseDialog(
        candidates: pausableForTrip(pItems.allItems, pTrip, now()),
        until: formatFrenchDate(pTrip.end),
      ),
    );
    for (final vItem in vChosen ?? const <JalonItem>[]) {
      await pItems.save(vItem.copyWith(pausedUntil: pTrip.end));
    }
  }

  String _alertText(AppLocalizations pTexts, TripAlert pAlert) {
    final vName = _nameOf(pTexts, pAlert.travellerId);
    final vDate = pAlert.document?.expires;

    return switch (pAlert.problem) {
      TripProblem.noDocument => pTexts.tripNoDocument(vName),
      TripProblem.expiresBeforeReturn => pTexts.tripExpiresBefore(vName, formatFrenchDate(vDate!)),
      TripProblem.expiresSoonAfterReturn => pTexts.tripExpiresSoon(vName, formatFrenchDate(vDate!)),
    };
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.tripsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('trip-add'),
        onPressed: () => _edit(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.tripAdd),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([settings, ?papers]),
        builder: (pBuilder, _) {
          final vNow = now();
          final vTrips = sortedTrips(settings.trips, vNow);
          if (vTrips.isEmpty) {
            return EmptyNote(
              text: vTexts.tripsEmpty,
              icon: Icons.luggage_outlined,
              family: DueFamily.upkeep,
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
            children: [for (final vTrip in vTrips) _tile(pContext, vTexts, vTrip, vNow)],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext pContext, AppLocalizations pTexts, Trip pTrip, DateTime pNow) {
    final vDays = pTrip.daysToGo(pNow);
    final vOver = pTrip.isOver(pNow);
    final vWhen = vOver
        ? pTexts.tripOver
        : vDays > 0
        ? pTexts.tripIn(vDays)
        : pTexts.tripNow;
    final vAlerts = papers == null || vOver
        ? const <TripAlert>[]
        : tripAlerts(pTrip, papers!.folders, papers!.data.identities);
    final vChecks = tripChecksFor(tripZoneOf(pTrip.destination));
    final vDone = pTrip.doneAmong(vChecks);
    final vScheme = Theme.of(pContext).colorScheme;
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vLight = vDone == vChecks.length
        ? Colors.green.shade400
        : vDone > 0
        ? Colors.amber.shade600
        : vScheme.outline;

    return Card(
      margin: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('trip-${pTrip.id}'),
        onTap: () => _edit(pContext, pTrip),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: vScheme.primaryContainer,
                    child: Icon(Icons.luggage_outlined, color: vScheme.onPrimaryContainer),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pTrip.destination, style: Theme.of(pContext).textTheme.titleMedium),
                        Text('${formatFrenchDate(pTrip.start)} → ${formatFrenchDate(pTrip.end)}'),
                      ],
                    ),
                  ),
                  Chip(
                    key: Key('trip-when-${pTrip.id}'),
                    avatar: const Icon(Icons.timer_outlined, size: 16),
                    label: Text(vWhen),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.circle,
                        size: 14,
                        color: vLight,
                        key: Key('trip-light-${pTrip.id}'),
                      ),
                      const SizedBox(width: 6),
                      Text(pTexts.tripChecklistOpen(vDone, vChecks.length)),
                    ],
                  ),
                  if (pTrip.expenses.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.receipt_long_outlined, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          '${pTexts.tripSpent} ${money(tripSpentCents(pTrip))}'
                          ' · ${pTexts.tripToPay} ${money(tripToPayCents(pTrip))}',
                        ),
                      ],
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.groups_outlined, size: 16),
                      const SizedBox(width: 6),
                      Text(pTrip.travellers.map((vId) => _nameOf(pTexts, vId)).join(', ')),
                    ],
                  ),
                ],
              ),
              for (final vAlert in vAlerts)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _alertText(pTexts, vAlert),
                    key: Key('trip-alert-${pTrip.id}-${vAlert.travellerId}'),
                    style: TextStyle(color: vScheme.error),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: Key('trip-checklist-${pTrip.id}'),
                      tooltip: pTexts.tripChecklistOpen(vDone, vChecks.length),
                      icon: const Icon(Icons.checklist),
                      onPressed: () => _checklist(pContext, pTrip),
                    ),
                    IconButton(
                      key: Key('trip-bills-${pTrip.id}'),
                      tooltip: pTexts.tripBills,
                      icon: const Icon(Icons.receipt_long_outlined),
                      onPressed: () => Navigator.of(pContext).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              TripBillsScreen(
                            settings: settings,
                            tripId: pTrip.id,
                            now: now,
                            proofs: papers?.proofs,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      key: Key('trip-departure-${pTrip.id}'),
                      tooltip: pTexts.departureOpen,
                      icon: const Icon(Icons.flight_takeoff),
                      onPressed: () => Navigator.of(pContext).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TripDepartureScreen(
                            settings: settings,
                            tripId: pTrip.id,
                            papers: papers,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      key: Key('trip-delete-${pTrip.id}'),
                      tooltip: pTexts.tripDelete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => settings.removeTrip(pTrip.id),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Boîte de saisie d'un voyage : le champ vit avec la boîte.
class _TripDialog extends StatefulWidget {
  const _TripDialog({this.trip, required this.settings, required this.newId});

  final Trip? trip;
  final SettingsController settings;
  final String newId;

  @override
  State<_TripDialog> createState() => _TripDialogState();
}

class _TripDialogState extends State<_TripDialog> {
  late final _destination = TextEditingController(text: widget.trip?.destination ?? '');
  late final _start = TextEditingController(
    text: widget.trip == null ? '' : formatFrenchDate(widget.trip!.start),
  );
  late final _end = TextEditingController(
    text: widget.trip == null ? '' : formatFrenchDate(widget.trip!.end),
  );
  late final Set<String> _who = {...?widget.trip?.travellers};
  var _invalid = false;

  @override
  void initState() {
    super.initState();
    if (_who.isEmpty) {
      _who.add(widget.settings.profileView.ownerId ?? Profile.meId);
    }
  }

  @override
  void dispose() {
    _destination.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  void _save() {
    final vStart = parseFrenchDate(_start.text);
    final vEnd = parseFrenchDate(_end.text);
    final vName = _destination.text.trim();
    if (vName.isEmpty || vStart == null || vEnd == null || vEnd.isBefore(vStart) || _who.isEmpty) {
      setState(() => _invalid = true);

      return;
    }
    Navigator.of(context).pop(
      Trip(
        id: widget.trip?.id ?? widget.newId,
        destination: vName,
        start: vStart,
        end: vEnd,
        travellers: _who.toList(),
        done: widget.trip?.done ?? const [],
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vOptions = [
      Profile(id: Profile.meId, name: vTexts.profileMe),
      ...widget.settings.profiles,
    ];

    return AlertDialog(
      title: Text(vTexts.tripAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('trip-destination'),
              controller: _destination,
              autofocus: true,
              decoration: InputDecoration(labelText: vTexts.tripDestination),
            ),
            TextField(
              key: const Key('trip-start'),
              controller: _start,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(labelText: vTexts.tripStart, hintText: 'jj/mm/aaaa'),
            ),
            TextField(
              key: const Key('trip-end'),
              controller: _end,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(labelText: vTexts.tripEnd, hintText: 'jj/mm/aaaa'),
            ),
            const SizedBox(height: 12),
            Text(vTexts.tripTravellers),
            Wrap(
              spacing: 8,
              children: [
                for (final vOption in vOptions)
                  FilterChip(
                    key: Key('trip-who-${vOption.id.isEmpty ? 'me' : vOption.id}'),
                    label: Text(vOption.name),
                    selected: _who.contains(vOption.id),
                    onSelected: (pOn) => setState(() {
                      if (pOn) {
                        _who.add(vOption.id);
                      } else {
                        _who.remove(vOption.id);
                      }
                    }),
                  ),
              ],
            ),
            if (_invalid)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  vTexts.tripInvalid,
                  key: const Key('trip-invalid'),
                  style: TextStyle(color: Theme.of(pContext).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(key: const Key('trip-save'), onPressed: _save, child: Text(vTexts.save)),
      ],
    );
  }
}

/// Abonnements proposés à la pause : tous cochés au départ, on décoche ce qu'on garde.
class _PauseDialog extends StatefulWidget {
  const _PauseDialog({required this.candidates, required this.until});

  final List<JalonItem> candidates;
  final String until;

  @override
  State<_PauseDialog> createState() => _PauseDialogState();
}

class _PauseDialogState extends State<_PauseDialog> {
  late final Set<String> _chosen = {for (final vItem in widget.candidates) vItem.id};

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.tripPauseTitle(widget.until)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final vItem in widget.candidates)
              CheckboxListTile(
                key: Key('trip-pause-${vItem.id}'),
                value: _chosen.contains(vItem.id),
                title: Text(vItem.name),
                onChanged: (pOn) => setState(() {
                  if (pOn ?? false) {
                    _chosen.add(vItem.id);
                  } else {
                    _chosen.remove(vItem.id);
                  }
                }),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('trip-pause-ok'),
          onPressed: () => Navigator.of(pContext).pop([
            for (final vItem in widget.candidates)
              if (_chosen.contains(vItem.id)) vItem,
          ]),
          child: Text(vTexts.tripPauseConfirm),
        ),
      ],
    );
  }
}
