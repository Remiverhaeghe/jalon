import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/reminders.dart';
import 'package:jalon/notify/reminder_scheduler.dart';

import '../support/fakes.dart';

PlannedReminder reminder(DueKind pKind, int pDays) => PlannedReminder(
  at: fixedNow,
  event: DueEvent(item: sampleSubscription(), kind: pKind, date: DateTime(2026, 12, 20)),
  days: pDays,
);

void main() {
  test('le rappel de renouvellement se dit en français', () {
    final vTexts = reminderTexts(const Locale('fr'));

    expect(reminderBody(vTexts, reminder(DueKind.renewal, 3)), 'Renouvellement dans 3 jours');
    expect(reminderBody(vTexts, reminder(DueKind.renewal, 1)), 'Renouvellement demain');
    expect(
      reminderBody(vTexts, reminder(DueKind.notice, 0)),
      'Fin du préavis de résiliation aujourd\'hui',
    );
  });

  test('le rappel au kilométrage se dit dans les deux langues', () {
    expect(
      reminderBody(reminderTexts(const Locale('fr')), reminder(DueKind.mileage, 0)),
      'Entretien au kilométrage aujourd\'hui',
    );
    expect(
      reminderBody(reminderTexts(const Locale('en')), reminder(DueKind.mileage, 0)),
      'Mileage upkeep today',
    );
  });

  test('le rappel suit l\'anglais, et une langue inconnue retombe sur le français', () {
    expect(
      reminderBody(reminderTexts(const Locale('en')), reminder(DueKind.renewal, 14)),
      'Renewal in 14 days',
    );
    expect(
      reminderBody(reminderTexts(const Locale('de')), reminder(DueKind.renewal, 14)),
      'Renouvellement dans 14 jours',
    );
  });

  test('les rappels d\'entretien et de garantie se disent dans les deux langues', () {
    final vFr = reminderTexts(const Locale('fr'));
    final vEn = reminderTexts(const Locale('en'));

    expect(reminderBody(vFr, reminder(DueKind.maintenance, 7)), 'Entretien dans 7 jours');
    expect(reminderBody(vFr, reminder(DueKind.expiry, 1)), 'Fin de garantie demain');
    expect(reminderBody(vEn, reminder(DueKind.maintenance, 0)), 'Upkeep due today');
    expect(reminderBody(vEn, reminder(DueKind.expiry, 30)), 'Warranty ends in 30 days');
  });

  test('le récapitulatif donne une ligne par échéance et son titre dans les deux langues', () {
    final vGroup = ReminderGroup(
      at: fixedNow,
      reminders: [reminder(DueKind.renewal, 3), reminder(DueKind.expiry, 1)],
    );

    expect(
      digestBody(reminderTexts(const Locale('fr')), vGroup),
      'Streaming test : Renouvellement dans 3 jours\nStreaming test : Fin de garantie demain',
    );
    expect(reminderTexts(const Locale('fr')).reminderDigestTitle(3), '3 échéances');
    expect(reminderTexts(const Locale('en')).reminderDigestTitle(3), '3 due dates');
  });

  test('le rappel de fin de vie se dit dans les deux langues', () {
    expect(
      reminderBody(reminderTexts(const Locale('fr')), reminder(DueKind.endOfLife, 7)),
      'Fin de vie prévue dans 7 jours : pense au remplacement',
    );
    expect(
      reminderBody(reminderTexts(const Locale('en')), reminder(DueKind.endOfLife, 7)),
      'Expected end of life in 7 days: think about replacing it',
    );
  });

  test('le rappel de fin de promotion se dit dans les deux langues', () {
    expect(
      reminderBody(reminderTexts(const Locale('fr')), reminder(DueKind.promoEnd, 3)),
      'Fin de la promotion dans 3 jours : le prix va changer',
    );
    expect(
      reminderBody(reminderTexts(const Locale('en')), reminder(DueKind.promoEnd, 3)),
      'Promotion ends in 3 days: the price will change',
    );
  });

  test('les boutons de report de la notification demandent un ou sept jours', () {
    expect(LocalReminderScheduler.snoozeDaysOf(LocalReminderScheduler.snoozeDayActionId), 1);
    expect(LocalReminderScheduler.snoozeDaysOf(LocalReminderScheduler.snoozeWeekActionId), 7);
    expect(LocalReminderScheduler.snoozeDaysOf('autre'), isNull);
    expect(LocalReminderScheduler.snoozeDaysOf(null), isNull);
  });
}
