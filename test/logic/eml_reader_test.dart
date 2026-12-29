import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/eml_reader.dart';

Uint8List _bytes(String pText) => Uint8List.fromList(latin1.encode(pText));

final _pdf = base64.encode(latin1.encode('%PDF-1.4 fictif'));

final _simple =
    '''MIME-Version: 1.0
From: "Expéditeur Fictif" <exemple@exemple.test>
Subject: =?utf-8?B?${base64.encode(utf8.encode('Objet fictif é'))}?=
Date: Fri, 30 Oct 2026 10:54:23 +0100
Content-Type: text/html; charset="utf-8"
Content-Transfer-Encoding: quoted-printable

<html><style>p{}</style><body><p>Bonjour=,</p><p>Un message =C3=A9crit.</p><p>Fin&nbsp;&amp;&nbsp;suite</p></body></html>
''';

final _multi =
    '''MIME-Version: 1.0
Subject: Facture fictive
From: boutique@exemple.test
Content-Type: multipart/mixed; boundary="BORNE"

--BORNE
Content-Type: text/plain; charset="iso-8859-1"
Content-Transfer-Encoding: quoted-printable

Voici la facture, d=E9j=E0 pay=E9e.
--BORNE
Content-Type: application/pdf; name="facture.pdf"
Content-Disposition: attachment; filename="facture.pdf"
Content-Transfer-Encoding: base64

$_pdf
--BORNE--
''';

void main() {
  test('un courriel simple : objet décodé, texte web dépouillé de ses balises', () {
    final vMail = parseEml(_bytes(_simple));

    expect(vMail.subject, 'Objet fictif é');
    expect(vMail.from, contains('exemple@exemple.test'));
    expect(vMail.date, startsWith('Fri'));
    expect(vMail.body, contains('Un message'));
    expect(vMail.body, contains('Fin & suite'));
    expect(vMail.body, isNot(contains('<p>')));
    expect(vMail.body, isNot(contains('p{}')));
    expect(vMail.attachments, isEmpty);
    expect(vMail.asText, startsWith('Objet fictif é'));
  });

  test('un courriel à pièce jointe : texte latin et PDF rendu tel quel', () {
    final vMail = parseEml(_bytes(_multi));

    expect(vMail.body, 'Voici la facture, déjà payée.');
    expect(vMail.attachments, hasLength(1));
    expect(vMail.attachments.single.name, 'facture.pdf');
    expect(latin1.decode(vMail.attachments.single.bytes), startsWith('%PDF'));
  });

  test('on reconnaît un courriel, pas un PDF ni un fichier quelconque', () {
    expect(looksLikeEml(_bytes(_simple)), isTrue);
    expect(looksLikeEml(_bytes('%PDF-1.4 From: a\nSubject: b\n')), isFalse);
    expect(looksLikeEml(_bytes('Bonjour tout le monde')), isFalse);
  });

  test('un mot encodé en Q se décode, une base 64 abîmée ne plante pas', () {
    expect(decodeMimeWords('=?iso-8859-1?Q?Caf=E9_cr=E8me?='), 'Café crème');
    final vMail = parseEml(
      _bytes(
        'Subject: x\nContent-Type: application/pdf; name="a.pdf"\nContent-Transfer-Encoding: base64\n\n!!!\n',
      ),
    );
    expect(vMail.attachments, isEmpty);
  });
}
