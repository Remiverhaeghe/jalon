import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/import_tally.dart';

void main() {
  test('un fichier est lu, doublon ou ignoré selon ce qu\'il a changé', () {
    final vTally = ImportTally()
      ..note(sourcesBefore: 0, sourcesAfter: 1, linesBefore: 0, linesAfter: 12)
      ..note(sourcesBefore: 1, sourcesAfter: 2, linesBefore: 12, linesAfter: 12)
      ..note(sourcesBefore: 2, sourcesAfter: 2, linesBefore: 12, linesAfter: 12);

    expect(vTally.read, 1);
    expect(vTally.duplicates, 1);
    expect(vTally.ignored, 1);
    expect(vTally.total, 3);
  });
}
