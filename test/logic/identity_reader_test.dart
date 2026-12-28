import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/logic/identity_reader.dart';

void main() {
  test('la fin de validité se lit après son libellé, avec points, espaces ou barres', () {
    expect(
      readIdentityExpiry('Date d\'expiration / Expiry date 14 03 2032'),
      DateTime(2032, 3, 14),
    );
    expect(readIdentityExpiry('Valable jusqu\'au 01.09.2031'), DateTime(2031, 9));
    expect(readIdentityExpiry('FIN DE VALIDITÉ : 5/6/2034'), DateTime(2034, 6, 5));
    expect(readIdentityExpiry('Date of expiry\n02-02-2030'), DateTime(2030, 2, 2));
  });

  test('une date de naissance ou de délivrance n\'est pas une fin de validité', () {
    expect(readIdentityExpiry('Né le 12 05 1980\nDélivrée le 03 03 2022'), isNull);
  });

  test('une date impossible est passée, la suivante est lue', () {
    expect(
      readIdentityExpiry('Expiry date 31 02 2031\nValable jusqu\'au 28 02 2031'),
      DateTime(2031, 2, 28),
    );
    expect(readIdentityExpiry('Expiry date 31 13 2031'), isNull);
    expect(readIdentityExpiry('Expiry date 01 01 1999'), isNull);
  });

  test('un libellé sans date, ou une date trop loin, ne donne rien', () {
    expect(readIdentityExpiry('Date d\'expiration'), isNull);
    expect(readIdentityExpiry('Date d\'expiration ${'.' * 60} 01 01 2030'), isNull);
    expect(readIdentityExpiry(''), isNull);
  });

  test('la sorte se lit sur le titre', () {
    expect(readIdentityKind('CARTE NATIONALE D\'IDENTITÉ'), IdentityKind.idCard);
    expect(readIdentityKind('Passeport / Passport'), IdentityKind.passport);
    expect(readIdentityKind('PERMIS DE CONDUIRE'), IdentityKind.drivingLicence);
    expect(readIdentityKind('Facture'), isNull);
  });

  test('sorte et date ensemble', () {
    final vRead = readIdentity('Carte nationale d\'identité\nDate d\'expiration 10 10 2033');

    expect(vRead.kind, IdentityKind.idCard);
    expect(vRead.expires, DateTime(2033, 10, 10));
  });
}
