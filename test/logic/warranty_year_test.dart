import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/warranty_year.dart';

JalonItem warranty(String pId, DateTime pBought, int pMonths, {bool pStopped = false}) => JalonItem(
  id: pId,
  family: DueFamily.warranty,
  name: 'Garantie $pId',
  purchased: pBought,
  warrantyMonths: pMonths,
  stopped: pStopped,
);

void main() {
  final vNow = DateTime(2026, 12, 6);

  test(
    'seules les garanties qui finissent dans l\'année sont gardées, la plus proche d\'abord',
    () {
      final vList = warrantiesEndingIn(
        [
          warranty('b', DateTime(2025, 12, 20), 12),
          warranty('a', DateTime(2023, 3, 10), 36),
          warranty('autre', DateTime(2025, 1, 1), 60),
          warranty('arretee', DateTime(2025, 1, 1), 12, pStopped: true),
        ],
        2026,
        vNow,
      );

      expect(vList.map((pE) => pE.item.id), ['a', 'b']);
      expect(vList.first.daysLeft, lessThan(0));
      expect(vList.last.daysLeft, 14);
    },
  );

  test('les autres familles et les garanties sans date sont ignorées', () {
    final vList = warrantiesEndingIn(
      [
        const JalonItem(id: 's', family: DueFamily.subscription, name: 'Abo'),
        const JalonItem(id: 'w', family: DueFamily.warranty, name: 'Sans date'),
      ],
      2026,
      vNow,
    );

    expect(vList, isEmpty);
  });

  test('le décompte par mois place chaque fin de garantie', () {
    final vList = warrantiesEndingIn(
      [
        warranty('a', DateTime(2025, 3, 1), 12),
        warranty('b', DateTime(2025, 3, 5), 12),
        warranty('c', DateTime(2025, 12, 20), 12),
      ],
      2026,
      vNow,
    );
    final vCounts = warrantyCountsByMonth(vList);

    expect(vCounts.length, 12);
    expect(vCounts[2], 2);
    expect(vCounts[11], 1);
    expect(vCounts.reduce((pA, pB) => pA + pB), 3);
  });
}
