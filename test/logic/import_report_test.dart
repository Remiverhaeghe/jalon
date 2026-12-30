import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/import_report.dart';

void main() {
  test('tout lu et reconnu : rien à signaler', () {
    final vReport = importReport([
      (textFound: true, kindKnown: true),
      (textFound: true, kindKnown: true),
    ]);

    expect(vReport.filed, 2);
    expect(vReport.clean, isTrue);
  });

  test('photo sans texte et sorte inconnue comptées à part', () {
    final vReport = importReport([
      (textFound: false, kindKnown: false),
      (textFound: true, kindKnown: false),
      (textFound: true, kindKnown: true),
    ]);

    expect(vReport.filed, 3);
    expect(vReport.unreadable, 1);
    expect(vReport.unknown, 1);
    expect(vReport.clean, isFalse);
  });

  test('aucun papier : bilan vide et propre', () {
    expect(importReport(const []).filed, 0);
    expect(importReport(const []).clean, isTrue);
  });
}
