import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import '../logic/pc_bridge.dart';
import '../logic/activity_log.dart';

/// Pourquoi un dépôt a échoué, dans une phrase que l'on peut afficher.
class PcLinkException implements Exception {
  const PcLinkException(this.reason);

  final String reason;

  @override
  String toString() => reason;
}

/// Dépôt d'un fichier sur l'ordinateur de la maison ; remplacé par une fausse dans les tests.
abstract interface class PcLink {
  Future<void> send(PcBridge pBridge, String pFileName, List<int> pBytes);
}

/// HTTP sur le réseau de la maison, jamais ailleurs : l'adresse est vérifiée avant chaque envoi.
/// Le jeton part dans l'en-tête et n'est jamais noté dans le journal.
class HttpPcLink implements PcLink {
  const HttpPcLink();

  static const _timeout = Duration(seconds: 8);

  @override
  Future<void> send(PcBridge pBridge, String pFileName, List<int> pBytes) async {
    if (!pBridge.isValid) {
      throw const PcLinkException('adresse, port ou jeton non valide');
    }
    if (pBytes.length > maxBridgeBytes) {
      throw const PcLinkException('fichier trop gros');
    }
    final vClient = HttpClient()..connectionTimeout = _timeout;
    try {
      final vUri = Uri(
        scheme: 'http',
        host: pBridge.host.trim(),
        port: pBridge.port,
        path: '/depot',
        queryParameters: {'appli': bridgeApp, 'nom': pFileName},
      );
      final vRequest = await vClient.postUrl(vUri).timeout(_timeout);
      vRequest.headers
        ..set(HttpHeaders.authorizationHeader, 'Bearer ${pBridge.token.trim()}')
        ..contentType = ContentType('text', 'plain', charset: 'utf-8')
        ..contentLength = pBytes.length;
      vRequest.add(pBytes);
      final vResponse = await vRequest.close().timeout(_timeout);
      await vResponse.drain<void>();
      if (vResponse.statusCode == 401) {
        noteActivity('pont', 'jeton refusé par le récepteur', pLevel: LogLevel.error);
        throw const PcLinkException('jeton refusé par le récepteur');
      }
      if (vResponse.statusCode != 200) {
        noteActivity('pont', 'le récepteur a répondu ${vResponse.statusCode}');
        throw PcLinkException('le récepteur a répondu ${vResponse.statusCode}');
      }
      developer.log('$pFileName déposé (${pBytes.length} octets)', name: 'jalon.pont');
      noteActivity('pont', '$pFileName déposé (${pBytes.length} octets)');
    } on SocketException catch (pError) {
      noteActivity('pont', 'récepteur injoignable (code ${pError.osError?.errorCode})');
      throw PcLinkException('injoignable (${pError.osError?.message ?? pError.message})');
    } on TimeoutException {
      noteActivity('pont', 'pas de réponse du récepteur');
      throw const PcLinkException('pas de réponse (le récepteur tourne-t-il ?)');
    } finally {
      vClient.close(force: true);
    }
  }
}
