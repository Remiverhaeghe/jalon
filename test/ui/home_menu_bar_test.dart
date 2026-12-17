import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/home_menu_bar.dart';
import 'package:jalon/ui/theme.dart';

void main() {
  testWidgets('le menu défile au doigt jusqu\'à la dernière entrée', (pTester) async {
    pTester.view.physicalSize = const Size(360, 640);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    final vOpened = <String>[];
    await pTester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: Scaffold(
          appBar: AppBar(
            bottom: HomeMenuBar(
              entries: [
                for (final vName in [
                  'Bilans',
                  'Papiers',
                  'Relevés',
                  'Calendrier',
                  'Sauvegarde',
                  'Apparence',
                  'Verrou',
                ])
                  HomeMenuEntry(
                    key: Key('menu-$vName'),
                    icon: Icons.circle_outlined,
                    label: vName,
                    onTap: () => vOpened.add(vName),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    await pTester.scrollUntilVisible(
      find.byKey(const Key('menu-Verrou')),
      100,
      scrollable: find.descendant(
        of: find.byKey(const Key('home-menu')),
        matching: find.byType(Scrollable),
      ),
    );
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('menu-Verrou')));
    await pTester.pump();

    expect(vOpened, ['Verrou']);
    expect(find.byTooltip('Verrou'), findsOneWidget);
  });
}
