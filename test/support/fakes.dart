import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/reminders.dart';
import 'package:jalon/notify/reminder_scheduler.dart';

/// Date fixe des tests : le 6 décembre 2026, 10 h.
final fixedNow = DateTime(2026, 12, 6, 10);

/// Abonnement fictif : 13,99 € par mois, renouvelé le 20 décembre 2026.
JalonItem sampleSubscription({
  String pId = 'a',
  String pName = 'Streaming test',
  bool pStopped = false,
  int? pNoticeDays,
}) => JalonItem(
  id: pId,
  family: DueFamily.subscription,
  name: pName,
  stopped: pStopped,
  amountCents: 1399,
  period: BillingPeriod.monthly,
  renewal: DateTime(2026, 12, 20),
  noticeDays: pNoticeDays,
);

/// Programmeur qui note ce qu'on lui demande, sans toucher au téléphone.
class FakeScheduler implements ReminderScheduler {
  var permissionAsked = 0;
  final calls = <List<PlannedReminder>>[];
  bool failNext = false;

  @override
  Future<void> requestPermission() async => permissionAsked++;

  @override
  Future<void> replaceAll(List<PlannedReminder> pReminders) async {
    if (failNext) {
      failNext = false;
      throw StateError('Programmation impossible');
    }
    calls.add(pReminders);
  }
}
