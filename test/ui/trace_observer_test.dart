import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/ui/trace_observer.dart';

class _DemoScreen extends StatelessWidget {
  const _DemoScreen();

  @override
  Widget build(BuildContext pContext) => Scaffold(
    body: Center(
      child: TextButton(onPressed: () => Navigator.pop(pContext), child: const Text('Retour')),
    ),
  );
}

void main() {
  late ActivityLog vBefore;
  late ActivityLog vLog;

  setUp(() {
    vBefore = ActivityLog.current;
    vLog = ActivityLog.current = ActivityLog();
  });
  tearDown(() => ActivityLog.current = vBefore);

  List<String> lines() => [for (final vEntry in vLog.entries().reversed) vEntry.message];

  testWidgets('un écran ouvert puis fermé est noté avec son nom et sa durée', (pTester) async {
    var vNow = DateTime(2026, 12, 19, 12);
    await pTester.pumpWidget(
      MaterialApp(
        navigatorObservers: [TraceObserver(clock: () => vNow)],
        home: Builder(
          builder: (pContext) => TextButton(
            onPressed: () => Navigator.of(
              pContext,
            ).push(MaterialPageRoute<void>(builder: (_) => const _DemoScreen())),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    );

    await pTester.tap(find.text('Ouvrir'));
    await pTester.pumpAndSettle();
    vNow = vNow.add(const Duration(seconds: 7));
    await pTester.tap(find.text('Retour'));
    await pTester.pumpAndSettle();

    expect(lines(), contains('Ouvert : DemoScreen'));
    expect(lines(), contains('Fermé : DemoScreen après 7 s'));
  });

  testWidgets('une fenêtre sans classe de l\'appli est notée « fenêtre »', (pTester) async {
    await pTester.pumpWidget(
      MaterialApp(
        navigatorObservers: [TraceObserver()],
        home: Builder(
          builder: (pContext) => TextButton(
            onPressed: () => showDialog<void>(
              context: pContext,
              builder: (_) => const AlertDialog(content: Text('Texte privé')),
            ),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    );

    await pTester.tap(find.text('Ouvrir'));
    await pTester.pumpAndSettle();

    expect(lines(), contains('Ouvert : fenêtre'));
    expect(vLog.text, isNot(contains('Texte privé')));
  });

  test('le passage en arrière-plan est noté', () {
    LifecycleTrace().didChangeAppLifecycleState(AppLifecycleState.paused);

    expect(lines(), ['Appli : paused']);
  });
}
