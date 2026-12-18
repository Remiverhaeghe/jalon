import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/weekly_send.dart';
import 'package:jalon/storage/weekly_send_store.dart';
import 'package:jalon/ui/weekly_send_late_banner.dart';

import '../support/localized.dart';

void main() {
  final vNow = DateTime(2026, 12, 18, 10);

  Future<void> show(WidgetTester pTester, WeeklySend pSend) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: WeeklySendLateBanner(store: MemoryWeeklySendStore(pSend), now: () => vNow),
        ),
      ),
    );
    await pTester.pumpAndSettle();
  }

  testWidgets('un envoi en retard de trois semaines est signalé', (pTester) async {
    await show(
      pTester,
      WeeklySend(enabled: true, publicKey: 'x', lastSent: DateTime(2026, 11, 20)),
    );

    expect(find.byKey(const Key('weekly-late')), findsOneWidget);
    expect(find.textContaining('depuis 28 jours'), findsOneWidget);
  });

  testWidgets('rien à dire pour un envoi récent, éteint ou jamais fait', (pTester) async {
    await show(
      pTester,
      WeeklySend(enabled: true, publicKey: 'x', lastSent: DateTime(2026, 12, 15)),
    );
    expect(find.byKey(const Key('weekly-late')), findsNothing);

    await show(pTester, const WeeklySend(enabled: true, publicKey: 'x'));
    expect(find.byKey(const Key('weekly-late')), findsNothing);

    await show(pTester, WeeklySend(lastSent: DateTime(2026, 1, 1)));
    expect(find.byKey(const Key('weekly-late')), findsNothing);
  });
}
