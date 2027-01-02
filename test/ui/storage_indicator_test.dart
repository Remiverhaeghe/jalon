import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/disk_space.dart';
import 'package:jalon/ui/storage_indicator.dart';

import '../support/localized.dart';

class _FakeProbe implements DiskProbe {
  const _FakeProbe(this.result);

  final DiskSpace? result;

  @override
  Future<DiskSpace> read() async {
    if (result == null) {
      throw StateError('mesure impossible');
    }

    return result!;
  }
}

void main() {
  const vMega = 1024 * 1024;

  testWidgets('l\'espace utilisé et l\'espace libre s\'affichent avec un feu', (pTester) async {
    await pTester.pumpWidget(
      localized(
        const StorageIndicator(
          probe: _FakeProbe(DiskSpace(usedBytes: 12 * vMega, freeBytes: 500 * vMega)),
        ),
      ),
    );
    await pTester.pump();

    expect(find.text('12,0 Mo utilisés · 500 Mo libres'), findsOneWidget);
    expect(find.byKey(const Key('storage-light-low')), findsOneWidget);
  });

  testWidgets('sans espace libre connu, seul l\'espace utilisé est dit, feu vert', (
    pTester,
  ) async {
    await pTester.pumpWidget(
      localized(
        const StorageIndicator(probe: _FakeProbe(DiskSpace(usedBytes: 3 * vMega))),
      ),
    );
    await pTester.pump();

    expect(find.text('3,0 Mo utilisés'), findsOneWidget);
    expect(find.byKey(const Key('storage-light-ok')), findsOneWidget);
  });

  testWidgets('moins de 200 Mo libres donne un feu rouge', (pTester) async {
    await pTester.pumpWidget(
      localized(
        const StorageIndicator(
          probe: _FakeProbe(DiskSpace(usedBytes: vMega, freeBytes: 100 * vMega)),
        ),
      ),
    );
    await pTester.pump();

    expect(find.byKey(const Key('storage-light-critical')), findsOneWidget);
  });

  testWidgets('une mesure qui échoue n\'affiche rien', (pTester) async {
    await pTester.pumpWidget(localized(const StorageIndicator(probe: _FakeProbe(null))));
    await pTester.pump();

    expect(find.byKey(const Key('storage-indicator')), findsNothing);
  });
}
