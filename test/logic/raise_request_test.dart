import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/career.dart';
import 'package:jalon/logic/grid_catchup.dart';
import 'package:jalon/logic/raise_request.dart';

void main() {
  final vNow = DateTime(2026, 12, 15);

  test('ancienneté, dernière hausse ancienne et retard sur la grille', () {
    final vFacts = raiseFacts(
      pStatus: CareerStatus(lastRaise: DateTime(2024, 6), seniorityMonths: 100),
      pGrid: const GridCatchUp(gridRisePermille: 23, salaryRisePermille: 7, behind: true),
      pNow: vNow,
    );

    expect(vFacts.seniorityYears, 8);
    expect(vFacts.monthsSinceRaise, 30);
    expect(vFacts.gridRisePermille, 23);
    expect(vFacts.salaryRisePermille, 7);
    expect(vFacts.hasAny, isTrue);
  });

  test('une hausse récente, une jeune ancienneté et une grille suivie : rien à citer', () {
    final vFacts = raiseFacts(
      pStatus: CareerStatus(lastRaise: DateTime(2026, 6), seniorityMonths: 8),
      pGrid: const GridCatchUp(gridRisePermille: 23, salaryRisePermille: 33, behind: false),
      pNow: vNow,
    );

    expect(vFacts.seniorityYears, isNull);
    expect(vFacts.monthsSinceRaise, isNull);
    expect(vFacts.gridRisePermille, isNull);
    expect(vFacts.hasAny, isFalse);
  });

  test('sans donnée du tout : rien', () {
    final vFacts = raiseFacts(pStatus: const CareerStatus(), pGrid: null, pNow: vNow);

    expect(vFacts.hasAny, isFalse);
  });
}
