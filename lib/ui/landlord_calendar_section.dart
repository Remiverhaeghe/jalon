import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/landlord_calendar.dart';
import '../logic/rental.dart';

/// En tête de l'écran Logements loués : les prochaines dates du bailleur, les retards en premier
/// plan. Absente sans événement.
class LandlordCalendarSection extends StatelessWidget {
  const LandlordCalendarSection({super.key, required this.data, required this.now});

  final RentalData data;
  final DateTime now;

  String _kind(AppLocalizations pTexts, LandlordEventKind pKind) => switch (pKind) {
    LandlordEventKind.revision => pTexts.landlordCalRevision,
    LandlordEventKind.insurance => pTexts.landlordCalInsurance,
    LandlordEventKind.leaseEnd => pTexts.landlordCalLeaseEnd,
    LandlordEventKind.depositDeadline => pTexts.landlordCalDeposit,
  };

  IconData _icon(LandlordEventKind pKind) => switch (pKind) {
    LandlordEventKind.revision => Icons.trending_up,
    LandlordEventKind.insurance => Icons.shield_outlined,
    LandlordEventKind.leaseEnd => Icons.key_outlined,
    LandlordEventKind.depositDeadline => Icons.savings_outlined,
  };

  @override
  Widget build(BuildContext pContext) {
    final vEvents = landlordCalendar(data, now);
    if (vEvents.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vDate = DateFormat.yMMMd(Localizations.localeOf(pContext).toString());
    final vToday = DateTime(now.year, now.month, now.day);
    final vNames = {for (final vUnit in data.units) vUnit.id: vUnit.name};

    return Card(
      key: const Key('landlord-calendar'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(
                vTexts.landlordCalTitle,
                style: Theme.of(pContext).textTheme.titleMedium,
              ),
            ),
            for (final (vIndex, vEvent) in vEvents.indexed)
              ListTile(
                key: Key('landlord-event-$vIndex'),
                dense: true,
                leading: Icon(
                  _icon(vEvent.kind),
                  color: vEvent.date.isBefore(vToday) ? Theme.of(pContext).colorScheme.error : null,
                ),
                title: Text(_kind(vTexts, vEvent.kind)),
                subtitle: Text(
                  '${vNames[vEvent.unitId] ?? ''} · ${vEvent.tenant}'
                  '${vEvent.date.isBefore(vToday) ? ' · ${vTexts.landlordCalLate}' : ''}',
                ),
                trailing: Text(vDate.format(vEvent.date)),
              ),
          ],
        ),
      ),
    );
  }
}
