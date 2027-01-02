import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/people.dart' show formatFrenchDate;
import '../logic/profiles.dart';
import '../logic/trip_departure.dart';
import '../logic/trip_plan.dart';
import '../logic/trips.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/text_clipboard.dart';

/// La page de départ d'un voyage, lisible sans réseau : les pièces d'identité des voyageurs, les
/// réservations et les numéros utiles, un geste recopie un numéro. Tout vient du téléphone.
class TripDepartureScreen extends StatelessWidget {
  const TripDepartureScreen({
    super.key,
    required this.settings,
    required this.tripId,
    this.papers,
    this.clipboard = const SystemClipboard(),
  });

  final SettingsController settings;
  final String tripId;
  final PapersController? papers;
  final TextClipboard clipboard;

  String _nameOf(AppLocalizations pTexts, String pId) {
    if (pId == Profile.meId) {
      return pTexts.profileMe;
    }

    return settings.profiles.where((pOne) => pOne.id == pId).firstOrNull?.name ?? pTexts.profileMe;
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

  Future<void> _copy(BuildContext pContext, String pNumber) async {
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vText = AppLocalizations.of(pContext).peopleCopied;
    await clipboard.write(pNumber);
    vMessenger.showSnackBar(SnackBar(content: Text(vText)));
  }

  String _numberLabel(AppLocalizations pTexts, UsefulNumber pNumber) => switch (pNumber) {
    UsefulNumber.emergency => pTexts.departureEmergency,
    UsefulNumber.samu => pTexts.departureSamu,
    UsefulNumber.police => pTexts.departurePolice,
    UsefulNumber.firefighters => pTexts.departureFirefighters,
  };

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return ListenableBuilder(
      listenable: Listenable.merge([settings, ?papers]),
      builder: (pBuilder, _) {
        final vTrip = settings.trips.where((pOne) => pOne.id == tripId).firstOrNull;
        if (vTrip == null) {
          return const Scaffold();
        }
        final vAlerts = papers == null
            ? const <TripAlert>[]
            : tripAlerts(vTrip, papers!.folders, papers!.data.identities);
        final vZone = tripZoneOf(vTrip.destination);
        final vNumbers = usefulNumbers(vZone);
        final vBookings = tripReservations(vTrip);

        return Scaffold(
          appBar: AppBar(title: Text(vTexts.departureTitle(vTrip.destination))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              ListTile(
                key: const Key('departure-dates'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.flight_takeoff),
                title: Text('${formatFrenchDate(vTrip.start)} → ${formatFrenchDate(vTrip.end)}'),
                subtitle: Text(vTrip.travellers.map((pId) => _nameOf(vTexts, pId)).join(', ')),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.badge_outlined),
                title: Text(vTexts.departureIdentity),
              ),
              if (vAlerts.isEmpty)
                ListTile(
                  key: const Key('departure-identity-ok'),
                  contentPadding: const EdgeInsets.only(left: 40),
                  leading: Icon(Icons.check_circle_outline, color: Colors.green.shade400),
                  title: Text(vTexts.departureIdentityOk),
                ),
              for (final vAlert in vAlerts)
                ListTile(
                  key: Key('departure-alert-${vAlert.travellerId}'),
                  contentPadding: const EdgeInsets.only(left: 40),
                  leading: Icon(Icons.error_outline, color: Theme.of(pContext).colorScheme.error),
                  title: Text(_alertText(vTexts, vAlert)),
                ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.confirmation_number_outlined),
                title: Text(vTexts.departureBookings),
              ),
              if (vBookings.isEmpty)
                ListTile(
                  key: const Key('departure-bookings-empty'),
                  contentPadding: const EdgeInsets.only(left: 40),
                  title: Text(vTexts.departureBookingsEmpty),
                ),
              for (final vOne in vBookings)
                ListTile(
                  key: Key('departure-booking-${vOne.id}'),
                  contentPadding: const EdgeInsets.only(left: 40),
                  leading: Icon(vOne.planned ? Icons.schedule : Icons.check_circle_outline),
                  title: Text(vOne.label),
                  subtitle: Text(formatMoney(vOne.cents, pLanguage: vLanguage)),
                ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.phone_in_talk_outlined),
                title: Text(vTexts.departureNumbers),
              ),
              if (vNumbers.isEmpty)
                ListTile(
                  key: const Key('departure-numbers-abroad'),
                  contentPadding: const EdgeInsets.only(left: 40),
                  title: Text(vTexts.departureNumbersAbroad),
                ),
              for (final (vNumber, vDigits) in vNumbers)
                ListTile(
                  key: Key('departure-number-${vNumber.name}'),
                  contentPadding: const EdgeInsets.only(left: 40),
                  title: Text(vDigits, style: Theme.of(pContext).textTheme.titleMedium),
                  subtitle: Text(_numberLabel(vTexts, vNumber)),
                  trailing: const Icon(Icons.copy, size: 18),
                  onTap: () => _copy(pContext, vDigits),
                ),
            ],
          ),
        );
      },
    );
  }
}
