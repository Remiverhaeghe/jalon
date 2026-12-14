import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/secret_box.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_pack.dart';

void main() {
  final vLines = [
    StatementLine(date: DateTime(2026, 11, 3), label: 'Essai Test', cents: -1250),
    StatementLine(date: DateTime(2026, 11, 5), label: 'Salaire Test', cents: 210000),
  ];

  test('aller-retour', () {
    final vBack = unpackStatement(packStatement(vLines))!;

    expect(vBack.length, 2);
    expect(vBack.first.label, 'Essai Test');
    expect(vBack.last.cents, 210000);
  });

  test('chiffré puis rouvert avec le même mot de passe', () async {
    final vSealed = await sealText(packStatement(vLines), 'motdepasse1', pIterations: 1000);
    final vClear = await openText(vSealed, 'motdepasse1');

    expect(unpackStatement(vClear!)?.length, 2);
    expect(await openText(vSealed, 'autre-mot-de-passe'), isNull);
  });

  test('ce qui n\'est pas un dossier est refusé', () {
    expect(unpackStatement('pas du json'), isNull);
    expect(unpackStatement('{"app":"autre"}'), isNull);
    expect(unpackStatement('{"app":"jalon-releves","lines":3}'), isNull);
    expect(unpackStatement('[1]'), isNull);
  });

  test('les lignes abîmées sont ignorées', () {
    final vBack = unpackStatement(
      '{"app":"jalon-releves","lines":[{"date":"2026-11-03","label":"A","cents":5},{"x":1}]}',
    );

    expect(vBack?.length, 1);
  });
}
