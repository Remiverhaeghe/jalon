import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/cap_widget.dart';
import 'package:jalon/logic/month_cap.dart';

void main() {
  final vCap = MonthCap(month: DateTime(2026, 12), perDayCents: 4200, daysLeft: 9);

  test('le cap du mois en cours est écrit avec son mois sur deux chiffres', () {
    expect(capWidgetPayload(vCap, DateTime(2026, 12, 22), pHidden: false), {
      'v': 1,
      'month': '2026-12',
      'perDayCents': 4200,
      'daysLeft': 9,
    });
    expect(
      capWidgetPayload(
        MonthCap(month: DateTime(2026, 3), perDayCents: 1, daysLeft: 1),
        DateTime(2026, 3, 5),
        pHidden: false,
      )['month'],
      '2026-03',
    );
  });

  test('montants masqués, cap absent ou ancien : aucun montant n\'est écrit', () {
    expect(capWidgetPayload(vCap, DateTime(2026, 12, 22), pHidden: true), {'v': 1, 'hidden': true});
    expect(capWidgetPayload(null, DateTime(2026, 12, 22), pHidden: false), {'v': 1});
    expect(capWidgetPayload(vCap, DateTime(2027, 1, 3), pHidden: false), {'v': 1});
  });
}
