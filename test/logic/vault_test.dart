import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/vault.dart';

void main() {
  test('un numéro est caché sauf ses deux derniers caractères', () {
    expect(maskValue('123456789'), '•••••••89');
    expect(maskValue('12'), '••');
    expect(maskValue(''), '');
  });

  test('le coffre se relit et ignore les lignes abîmées', () {
    final vJson = vaultToJson(const [VaultEntry(id: 'a', label: 'Mutuelle', value: '42')]);

    expect(vaultFromJson(vJson).single.label, 'Mutuelle');
    expect(
      vaultFromJson([
        ...vJson,
        'x',
        {'id': 'b'},
      ]).length,
      1,
    );
    expect(vaultFromJson(null), isEmpty);
  });
}
