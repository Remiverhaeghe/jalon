import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/import_progress.dart';

import '../support/localized.dart';

void main() {
  testWidgets('la fenêtre montre la barre et le rang du document, puis se ferme', (pTester) async {
    final vDone = Completer<void>();
    late ImportProgress vProgress;
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) => TextButton(
            key: const Key('go'),
            onPressed: () => withImportProgress<void>(pContext, (pProgress) {
              vProgress = pProgress;

              return vDone.future;
            }),
            child: const Text('Lire'),
          ),
        ),
      ),
    );
    await pTester.tap(find.byKey(const Key('go')));
    await pTester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const Key('import-progress')), findsOneWidget);
    expect(find.text('Lecture des documents'), findsOneWidget);
    expect(find.byKey(const Key('import-progress-bar')), findsOneWidget);

    vProgress.report(2, 3);
    await pTester.pump();
    expect(find.text('Document 2 sur 3'), findsOneWidget);

    vDone.complete();
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('import-progress')), findsNothing);
  });

  testWidgets('la fenêtre se ferme aussi quand la lecture échoue', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) => TextButton(
            key: const Key('go'),
            onPressed: () async {
              try {
                await withImportProgress<void>(pContext, (_) async => throw StateError('test'));
              } on StateError {
                // L'erreur remonte : la fenêtre ne doit pas rester ouverte
              }
            },
            child: const Text('Lire'),
          ),
        ),
      ),
    );
    await pTester.tap(find.byKey(const Key('go')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('import-progress')), findsNothing);
  });
}
