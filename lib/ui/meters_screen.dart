import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/meters.dart';
import '../logic/meters_exchange.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'borne_mark.dart';
import 'meter_dialogs.dart';
import 'plain_expansion.dart';

/// Compteurs de la maison : un relevé de temps en temps suffit à voir la consommation par jour et
/// par mois, et une hausse anormale (fuite d'eau probable) ressort d'elle-même.
class MetersScreen extends StatelessWidget {
  const MetersScreen({
    super.key,
    required this.settings,
    this.readPhoto,
    this.sharer = const SystemFileSharer(),
    this.clock = DateTime.now,
  });

  final SettingsController settings;

  /// Photo du compteur lue sur le téléphone ; absente sur la version web.
  final Future<String?> Function()? readPhoto;

  /// Partage du fichier des compteurs avec Home.
  final FileSharer sharer;
  final DateTime Function() clock;

  Future<void> _add(BuildContext pContext) async {
    final vChoice = await askMeter(pContext);
    if (vChoice == null) {
      return;
    }
    await settings.setMeters([
      ...settings.meters,
      Meter(id: clock().microsecondsSinceEpoch.toString(), kind: vChoice.$1, label: vChoice.$2),
    ]);
  }

  Future<void> _read(BuildContext pContext, Meter pMeter) async {
    final vReading = await askReading(pContext, pMeter, clock(), pReadPhoto: readPhoto);
    if (vReading == null) {
      return;
    }
    await _replace(pMeter.withReading(vReading));
  }

  Future<void> _replace(Meter pMeter) => settings.setMeters([
    for (final vMeter in settings.meters)
      if (vMeter.id == pMeter.id) pMeter else vMeter,
  ]);

  Future<void> _remove(Meter pMeter) => settings.setMeters([
    for (final vMeter in settings.meters)
      if (vMeter.id != pMeter.id) vMeter,
  ]);

  Future<void> _share() => sharer.shareText(
    'jalon-compteurs.json',
    exportMetersExchange(settings.meters, clock()),
    pMime: 'application/json',
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.metersTitle),
        actions: [
          ListenableBuilder(
            listenable: settings,
            builder: (_, _) => IconButton(
              key: const Key('meters-share'),
              tooltip: vTexts.metersShare,
              icon: const Icon(Icons.ios_share),
              onPressed: settings.meters.isEmpty ? null : _share,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('meter-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.meterAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pContext, _) {
          final vMeters = settings.meters;
          if (vMeters.isEmpty) {
            return EmptyNote(
              text: vTexts.metersEmpty,
              icon: Icons.speed_outlined,
              family: DueFamily.upkeep,
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
            children: [
              for (final vMeter in vMeters)
                _MeterCard(
                  meter: vMeter,
                  now: clock(),
                  onRead: () => _read(pContext, vMeter),
                  onRemoveReading: (pDate) => _replace(vMeter.withoutReading(pDate)),
                  onRemove: () => _remove(vMeter),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MeterCard extends StatelessWidget {
  const _MeterCard({
    required this.meter,
    required this.now,
    required this.onRead,
    required this.onRemoveReading,
    required this.onRemove,
  });

  final Meter meter;
  final DateTime now;
  final VoidCallback onRead;
  final void Function(DateTime pDate) onRemoveReading;
  final VoidCallback onRemove;

  String _alertText(AppLocalizations pTexts, MeterAlert pAlert, NumberFormat pNumber) =>
      switch (pAlert.kind) {
        MeterAlertKind.surge =>
          meter.kind == MeterKind.water
              ? pTexts.meterLeak(
                  pNumber.format(pAlert.perDay!),
                  pNumber.format(pAlert.usual!),
                  meter.kind.unit,
                )
              : pTexts.meterSurge(
                  pNumber.format(pAlert.perDay!),
                  pNumber.format(pAlert.usual!),
                  meter.kind.unit,
                ),
        MeterAlertKind.backwards => pTexts.meterBackwards,
        MeterAlertKind.stale => pTexts.meterStale(pAlert.days!),
      };

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;
    final vLocale = Localizations.localeOf(pContext).toString();
    final vNumber = NumberFormat('#,##0.##', vLocale);
    final vDate = DateFormat.yMMMd(vLocale);
    final vPerDay = usePerDay(meter, now);
    final vAlert = meterAlert(meter, now);
    final vMonths = monthlyUse(meter, now.year);
    final vYear = vMonths.whereType<double>().fold<double>(0, (pSum, pValue) => pSum + pValue);
    final vMax = vMonths.whereType<double>().fold<double>(
      0,
      (pMax, pValue) => pValue > pMax ? pValue : pMax,
    );
    final vName = [
      meterKindText(vTexts, meter.kind),
      if (meter.label.isNotEmpty) meter.label,
    ].join(' · ');

    return Card(
      key: Key('meter-${meter.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(meterIcon(meter.kind), color: vScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(vName, style: Theme.of(pContext).textTheme.titleMedium)),
                IconButton(
                  key: Key('meter-read-${meter.id}'),
                  tooltip: vTexts.meterReadingAdd,
                  icon: const Icon(Icons.edit_note),
                  onPressed: onRead,
                ),
              ],
            ),
            if (meter.last case final vLast?)
              Text(
                vTexts.meterLast(
                  vNumber.format(vLast.value),
                  meter.kind.unit,
                  vDate.format(vLast.date),
                ),
              )
            else
              Text(vTexts.meterNoReading),
            if (vPerDay != null)
              Text(
                vTexts.meterPerDay(vNumber.format(vPerDay), meter.kind.unit),
                key: Key('meter-per-day-${meter.id}'),
              ),
            if (vYear > 0) Text(vTexts.meterYear(now.year, vNumber.format(vYear), meter.kind.unit)),
            if (vAlert != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      vAlert.kind == MeterAlertKind.stale ? Icons.schedule : Icons.warning_amber,
                      size: 18,
                      color: vAlert.kind == MeterAlertKind.stale ? vScheme.tertiary : vScheme.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _alertText(vTexts, vAlert, vNumber),
                        key: Key('meter-alert-${meter.id}'),
                      ),
                    ),
                  ],
                ),
              ),
            if (vMax > 0) ...[
              const SizedBox(height: 8),
              // Consommation de chaque mois de l'année, en barres ; le détail est écrit au-dessus
              ExcludeSemantics(
                child: SizedBox(
                  height: 48,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final vMonth in vMonths)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1.5),
                            child: Container(
                              height: vMonth == null ? 2 : 2 + 46 * vMonth / vMax,
                              color: vMonth == null
                                  ? vScheme.surfaceContainerHighest
                                  : vScheme.primary.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            PlainExpansion(
              tileKey: Key('meter-history-${meter.id}'),
              icon: Icons.history,
              title: vTexts.meterHistory(meter.readings.length),
              children: [
                for (final vReading in meter.readings.reversed)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('${vNumber.format(vReading.value)} ${meter.kind.unit}'),
                    subtitle: Text(vDate.format(vReading.date)),
                    trailing: IconButton(
                      tooltip: vTexts.meterReadingRemove,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => onRemoveReading(vReading.date),
                    ),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: Key('meter-remove-${meter.id}'),
                    onPressed: onRemove,
                    child: Text(vTexts.meterRemove),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
