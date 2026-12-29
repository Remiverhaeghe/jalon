import '../logic/quotes.dart';
import 'quote_link.dart';

/// Lien de cours du navigateur : le service n'accepte pas les requêtes d'une page web, le cours se
/// saisit alors à la main.
QuoteLink openQuoteLink() => const BrowserQuoteLink();

class BrowserQuoteLink implements QuoteLink {
  const BrowserQuoteLink();

  @override
  Future<Quote?> fetch(String pTicker) async => null;
}
