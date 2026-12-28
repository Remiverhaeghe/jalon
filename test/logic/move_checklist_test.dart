import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/move_checklist.dart';

void main() {
  test('les démarches cochées se rangent et se relisent dans l\'ordre de la liste', () {
    final vDone = {MoveStep.tax, MoveStep.mailForward};

    expect(movesDoneToJson(vDone), ['mailForward', 'tax']);
    expect(movesDoneFromJson(['tax', 'mailForward']), vDone);
  });

  test('une valeur inconnue ou mal rangée est écartée', () {
    expect(movesDoneFromJson(['tax', 'inconnue', 3]), {MoveStep.tax});
    expect(movesDoneFromJson('tax'), isEmpty);
    expect(movesDoneFromJson(null), isEmpty);
  });

  test('cocher puis décocher rend l\'état de départ', () {
    final vOn = toggleMove(const {}, MoveStep.bank);

    expect(vOn, {MoveStep.bank});
    expect(toggleMove(vOn, MoveStep.bank), isEmpty);
  });

  test('le nom d\'une démarche se retrouve', () {
    expect(MoveStep.fromName('school'), MoveStep.school);
    expect(MoveStep.fromName('x'), isNull);
  });
}
