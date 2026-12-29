import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/quotes.dart';

void main() {
  test('seul le serveur de cours est accepté, en HTTPS', () {
    expect(isQuoteUri(Uri.parse('https://query1.finance.yahoo.com/v8/finance/chart/X')), isTrue);
    expect(isQuoteUri(Uri.parse('http://query1.finance.yahoo.com/x')), isFalse);
    expect(isQuoteUri(Uri.parse('https://exemple.test/x')), isFalse);
  });

  test('un code de titre ne contient que des caractères sûrs', () {
    expect(isTicker('CW8.PA'), isTrue);
    expect(isTicker('^FCHI'), isTrue);
    expect(isTicker('a/b'), isFalse);
    expect(isTicker(''), isFalse);
    expect(quoteUri('a b'), isNull);
    expect(quoteUri('CW8.PA')!.path, '/v8/finance/chart/CW8.PA');
  });

  test('le cours se lit dans la réponse, sinon null', () {
    const vBody = '{"chart":{"result":[{"meta":{"regularMarketPrice":123.45,"currency":"EUR"}}]}}';
    final vQuote = parseQuote(vBody)!;

    expect(vQuote.priceCents, 12345);
    expect(vQuote.currency, 'EUR');
    expect(parseQuote('pas du json'), isNull);
    expect(parseQuote('{"chart":{"result":null}}'), isNull);
    expect(parseQuote('{"chart":{"result":[{"meta":{"currency":"EUR"}}]}}'), isNull);
  });

  test('la valeur suit le nombre de parts en millièmes', () {
    expect(quotedValueCents(2500, 12345), 30863);
    expect(quotedValueCents(0, 12345), 0);
  });
}
