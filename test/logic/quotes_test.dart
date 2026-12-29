import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/quotes.dart';

void main() {
  test('seul le serveur de cours est accepté, en HTTPS', () {
    expect(isQuoteUri(Uri.parse('https://financialmodelingprep.com/stable/quote')), isTrue);
    expect(isQuoteUri(Uri.parse('http://financialmodelingprep.com/x')), isFalse);
    expect(isQuoteUri(Uri.parse('https://exemple.test/x')), isFalse);
  });

  test('un code de titre ne contient que des caractères sûrs', () {
    expect(isTicker('CW8.PA'), isTrue);
    expect(isTicker('^FCHI'), isTrue);
    expect(isTicker('a/b'), isFalse);
    expect(isTicker(''), isFalse);
    expect(quoteUri('a b', 'abcdefghij0123456789'), isNull);
    expect(quoteUri('CW8.PA', 'trop court'), isNull);
    final vUri = quoteUri('CW8.PA', 'abcdefghij0123456789')!;
    expect(vUri.path, '/stable/quote');
    expect(vUri.queryParameters['symbol'], 'CW8.PA');
    expect(isQuoteUri(vUri), isTrue);
  });

  test('le cours se lit dans la réponse, sinon null ; la devise suit la place de cotation', () {
    const vBody = '[{"symbol":"CW8.PA","price":123.45}]';
    final vQuote = parseQuote(vBody, 'CW8.PA')!;

    expect(vQuote.priceCents, 12345);
    expect(vQuote.currency, 'EUR');
    expect(parseQuote(vBody, 'AAPL')!.currency, '');
    expect(parseQuote('pas du json', 'CW8.PA'), isNull);
    expect(parseQuote('[]', 'CW8.PA'), isNull);
    expect(parseQuote('[{"price":0}]', 'CW8.PA'), isNull);
  });

  test('la valeur suit le nombre de parts en millièmes', () {
    expect(quotedValueCents(2500, 12345), 30863);
    expect(quotedValueCents(0, 12345), 0);
  });
}
