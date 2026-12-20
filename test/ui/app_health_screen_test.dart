import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/weekly_send.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/weekly_send_store.dart';
import 'package:jalon/ui/app_health_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('l\'écran dit ce qui va bien et ce qui mérite un coup d\'œil', (pTester) async {
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          papers: [
            Paper(id: 'a', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 11)),
          ],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    await pTester.pumpWidget(
      localized(
        AppHealthScreen(
          now: fixedNow,
          papers: vPapers,
          weeklySend: MemoryWeeklySendStore(
            WeeklySend(enabled: true, publicKey: 'cle', lastSent: DateTime(2026, 12, 4)),
          ),
        ),
      ),
    );
    await pTester.pumpAndSettle();

    expect(find.textContaining('il y a 2 jours'), findsOneWidget);
    expect(find.text('1 papier sans fichier'), findsOneWidget);
    expect(find.text('Aucun papier à jeter'), findsOneWidget);
    expect(find.byKey(const Key('health-ok')), findsNothing);
  });

  testWidgets('sans rien à regarder, un mot le dit', (pTester) async {
    await pTester.pumpWidget(localized(AppHealthScreen(now: fixedNow)));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('health-ok')), findsOneWidget);
    expect(find.textContaining('non activé'), findsOneWidget);
  });
}
