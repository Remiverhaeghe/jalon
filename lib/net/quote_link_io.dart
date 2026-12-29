import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import '../logic/quotes.dart';
import 'quote_link.dart';

/// Lien de cours du téléphone.
QuoteLink openQuoteLink() => const HttpsQuoteLink();

/// HTTPS vers le seul serveur de cours, avec le code du titre pour tout contenu. Rien de ce qui
/// est lu n'entre dans le journal, seulement la forme de l'échec.
class HttpsQuoteLink implements QuoteLink {
  const HttpsQuoteLink();

  static const _timeout = Duration(seconds: 8);

  @override
  Future<Quote?> fetch(String pTicker) async {
    final vUri = quoteUri(pTicker);
    if (vUri == null || !isQuoteUri(vUri)) {
      return null;
    }
    final vClient = HttpClient()..connectionTimeout = _timeout;
    try {
      final vRequest = await vClient.getUrl(vUri).timeout(_timeout);
      vRequest.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0');
      final vResponse = await vRequest.close().timeout(_timeout);
      final vBody = await vResponse.transform(utf8.decoder).join().timeout(_timeout);
      if (vResponse.statusCode != 200) {
        developer.log('cours : réponse ${vResponse.statusCode}', name: 'jalon.cours');

        return null;
      }

      return parseQuote(vBody);
    } on Object catch (pError) {
      developer.log('cours : échec (${pError.runtimeType})', name: 'jalon.cours');

      return null;
    } finally {
      vClient.close(force: true);
    }
  }
}
