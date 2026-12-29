import '../logic/quotes.dart';
import 'quote_link.dart';

/// Lien de cours du navigateur : pas de fichier privé pour la clé ni de requête vers le service, le
/// cours se saisit alors à la main.
QuoteLink openQuoteLink() => const BrowserQuoteLink();

class BrowserQuoteLink implements QuoteLink {
  const BrowserQuoteLink();

  @override
  Future<bool> hasKey() async => false;

  @override
  Future<void> saveKey(String pKey) async {}

  @override
  Future<Quote?> fetch(String pTicker) async => null;
}
