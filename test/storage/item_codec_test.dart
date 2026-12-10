import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/storage/item_codec.dart';

import '../support/fakes.dart';

void main() {
  test('encodeItems puis decodeItems rendent les mêmes éléments', () {
    final vItems = [sampleSubscription(), sampleUpkeep(pEveryKm: 15000), sampleWarranty()];

    final vBack = decodeItems(encodeItems(vItems));

    expect(vBack.map((pItem) => pItem.id), ['a', 'u', 'w']);
    expect(vBack[1].everyKm, 15000);
    expect(vBack[0].toJson(), vItems[0].toJson());
  });

  test('decodeItems ignore les entrées inutilisables', () {
    const vText = '{"v":1,"items":["texte",{"id":"x"},{"id":"b","family":"upkeep","name":"Ok"}]}';

    expect(decodeItems(vText).map((pItem) => pItem.id), ['b']);
  });

  test('un JSON sans liste d\'éléments donne une liste vide', () {
    expect(decodeItems('{"v":1}'), isEmpty);
    expect(decodeItems('[1,2]'), isEmpty);
  });

  test('un texte qui n\'est pas du JSON lève une FormatException', () {
    expect(() => decodeItems('{pas du json'), throwsFormatException);
  });
}
