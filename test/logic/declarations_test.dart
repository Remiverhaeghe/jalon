import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/declarations.dart';

void main() {
  test('une déclaration fait un aller-retour en JSON', () {
    final vRecord = DeclarationRecord(
      firstMonth: DateTime(2026, 9),
      totalCents: 270000,
      doneOn: DateTime(2026, 12, 2),
    );

    final vBack = DeclarationRecord.fromJson(vRecord.toJson())!;

    expect(vBack.firstMonth, DateTime(2026, 9));
    expect(vBack.totalCents, 270000);
    expect(vBack.doneOn, DateTime(2026, 12, 2));
  });

  test('la liste est du plus récent au plus ancien, un trimestre une seule fois', () {
    final vRecords = declarationsFromJson([
      {'first': '2026-06-01', 'total': 1, 'done': '2026-09-03'},
      {'first': '2026-09-15', 'total': 2, 'done': '2026-12-02'},
      {'first': '2026-09-01', 'total': 3, 'done': '2026-12-05'},
      {'first': 'abîmé'},
      'texte',
    ]);

    expect(vRecords.map((pRecord) => pRecord.firstMonth), [DateTime(2026, 9), DateTime(2026, 6)]);
    expect(vRecords.first.totalCents, 3);
    expect(declarationsFromJson(null), isEmpty);
  });
}
