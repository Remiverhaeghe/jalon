import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../logic/quotes.dart';
import 'quote_link.dart';

/// Lien de cours du téléphone.
QuoteLink openQuoteLink() => const HttpsQuoteLink();

/// HTTPS vers le seul serveur de cours, avec le code du titre et la clé pour tout contenu. La clé
/// vit dans `cours.json`, hors sauvegarde ; ni elle ni rien de lu n'entre dans le journal, seulement
/// la forme de l'échec.
class HttpsQuoteLink implements QuoteLink {
  const HttpsQuoteLink();

  static const _timeout = Duration(seconds: 8);

  Future<File> _file() async {
    final vFolder = await getApplicationDocumentsDirectory();

    return File('${vFolder.path}/cours.json');
  }

  Future<String> _key() async {
    final vFile = await _file();
    if (!await vFile.exists()) {
      return '';
    }
    try {
      final vJson = jsonDecode(await vFile.readAsString());

      return vJson is Map<String, Object?> && vJson['key'] is String ? vJson['key']! as String : '';
    } on FormatException {
      return '';
    }
  }

  @override
  Future<bool> hasKey() async => isQuoteKey(await _key());

  @override
  Future<void> saveKey(String pKey) async {
    final vFile = await _file();
    final vTemp = File('${vFile.path}.tmp');
    await vTemp.writeAsString(jsonEncode({'key': pKey.trim()}), flush: true);
    await vTemp.rename(vFile.path);
  }

  @override
  Future<Quote?> fetch(String pTicker) async {
    final vUri = quoteUri(pTicker, await _key());
    if (vUri == null || !isQuoteUri(vUri)) {
      return null;
    }
    final vClient = HttpClient()..connectionTimeout = _timeout;
    try {
      final vRequest = await vClient.getUrl(vUri).timeout(_timeout);
      final vResponse = await vRequest.close().timeout(_timeout);
      final vBody = await vResponse.transform(utf8.decoder).join().timeout(_timeout);
      if (vResponse.statusCode != 200) {
        developer.log('cours : réponse ${vResponse.statusCode}', name: 'jalon.cours');

        return null;
      }

      return parseQuote(vBody, pTicker);
    } on Object catch (pError) {
      developer.log('cours : échec (${pError.runtimeType})', name: 'jalon.cours');

      return null;
    } finally {
      vClient.close(force: true);
    }
  }
}
