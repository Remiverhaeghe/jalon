import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_notice.dart';

void main() {
  test('préavis : 3 mois en vide, 1 mois en meublé ou quand il est réduit', () {
    expect(noticeMonths(RentalKind.unfurnished, pReduced: false), 3);
    expect(noticeMonths(RentalKind.unfurnished, pReduced: true), 1);
    expect(noticeMonths(RentalKind.furnished, pReduced: false), 1);
    expect(noticeMonths(RentalKind.furnished, pReduced: true), 1);
  });

  test('fin du préavis : même jour, ou dernier jour du mois quand il n\'existe pas', () {
    expect(noticeEnd(DateTime(2026, 9, 5), 1), DateTime(2026, 10, 5));
    expect(noticeEnd(DateTime(2026, 9, 5), 3), DateTime(2026, 12, 5));
    expect(noticeEnd(DateTime(2027, 1, 30), 1), DateTime(2027, 2, 28));
    expect(noticeEnd(DateTime(2027, 11, 30), 3), DateTime(2028, 2, 29));
  });

  test('pénalité de retard : 10 % du loyer par mois commencé, rien dans les délais', () {
    final vDeadline = DateTime(2026, 10, 1);

    expect(depositLatePenaltyCents(12000, vDeadline, DateTime(2026, 9, 20)), 0);
    expect(depositLatePenaltyCents(12000, vDeadline, DateTime(2026, 10, 1, 18)), 0);
    expect(depositLatePenaltyCents(12000, vDeadline, DateTime(2026, 10, 2)), 1200);
    expect(depositLatePenaltyCents(12000, vDeadline, DateTime(2026, 11, 1)), 1200);
    expect(depositLatePenaltyCents(12000, vDeadline, DateTime(2026, 11, 2)), 2400);
    expect(depositLatePenaltyCents(12000, vDeadline, DateTime(2027, 3, 1)), 6000);
  });
}
