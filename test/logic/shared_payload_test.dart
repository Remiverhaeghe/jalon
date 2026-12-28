import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/shared_payload.dart';

void main() {
  test('un texte partagé est lu', () {
    final vPayload = SharedPayload.parse('{"kind":"text","text":"Facture 12,50 €"}');

    expect(vPayload?.kind, SharedKind.text);
    expect(vPayload?.text, 'Facture 12,50 €');
  });

  test('un PDF et une image donnent leur chemin', () {
    expect(SharedPayload.parse('{"kind":"pdf","path":"/a/fichier.pdf"}')?.path, '/a/fichier.pdf');
    expect(SharedPayload.parse('{"kind":"image","path":"/a/fichier.jpg"}')?.kind, SharedKind.image);
  });

  test('une demande d\'ajout du raccourci n\'a rien à lire', () {
    expect(SharedPayload.parse('{"kind":"add"}')?.kind, SharedKind.add);
  });

  test('une demande de masquage dit si les montants doivent l\'être', () {
    expect(SharedPayload.parse('{"kind":"hide","hidden":true}')?.hidden, isTrue);
    expect(SharedPayload.parse('{"kind":"hide","hidden":false}')?.hidden, isFalse);
    expect(SharedPayload.parse('{"kind":"hide"}')?.kind, SharedKind.hide);
  });

  test('une note incomplète ou illisible est écartée', () {
    expect(SharedPayload.parse('pas du json'), isNull);
    expect(SharedPayload.parse('[1]'), isNull);
    expect(SharedPayload.parse('{"kind":"zzz"}'), isNull);
    expect(SharedPayload.parse('{"kind":"text","text":"  "}'), isNull);
    expect(SharedPayload.parse('{"kind":"pdf"}'), isNull);
    expect(SharedPayload.parse('{"kind":"pdf","path":""}'), isNull);
  });
}
