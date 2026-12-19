import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import '../logic/activity_log.dart';
import '../logic/pc_bridge.dart';
import 'pc_link.dart';

/// Port du récepteur de synchronisation (`tool/synchro/recevoir_synchro.py`).
const syncPort = 8766;

/// Échange de la dernière version chiffrée avec le PC ; remplacé par une fausse dans les tests.
abstract interface class SyncLink {
  /// Texte chiffré gardé par le PC, ou null quand il n'y en a pas encore.
  Future<String?> fetch(PcBridge pBridge);

  Future<void> store(PcBridge pBridge, String pSealed);
}

/// HTTP sur le réseau de la maison, jamais ailleurs. Le jeton part dans l'en-tête et n'est jamais
/// noté dans le journal ; ce qui voyage est déjà chiffré par le mot de passe de synchronisation.
class HttpSyncLink implements SyncLink {
  const HttpSyncLink();

  static const _timeout = Duration(seconds: 8);

  Future<(int, String)> _call(PcBridge pBridge, String pMethod, {String? pBody}) async {
    if (!pBridge.isValid) {
      throw const PcLinkException('adresse ou jeton non valide');
    }
    final vBytes = pBody == null ? null : utf8.encode(pBody);
    if (vBytes != null && vBytes.length > maxBridgeBytes) {
      throw const PcLinkException('fichier trop gros');
    }
    final vClient = HttpClient()..connectionTimeout = _timeout;
    try {
      final vUri = Uri(
        scheme: 'http',
        host: pBridge.host.trim(),
        port: syncPort,
        path: '/synchro',
        queryParameters: {'appli': bridgeApp},
      );
      final vRequest = await vClient.openUrl(pMethod, vUri).timeout(_timeout);
      vRequest.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${pBridge.token.trim()}');
      if (vBytes != null) {
        vRequest.headers.contentType = ContentType('application', 'json', charset: 'utf-8');
        vRequest.contentLength = vBytes.length;
        vRequest.add(vBytes);
      }
      final vResponse = await vRequest.close().timeout(_timeout);
      final vText = await utf8.decodeStream(vResponse).timeout(_timeout);
      developer.log('synchro $pMethod : ${vResponse.statusCode}', name: 'jalon.synchro');

      return (vResponse.statusCode, vText);
    } on SocketException catch (pError) {
      noteActivity('synchro', 'récepteur injoignable (code ${pError.osError?.errorCode})');
      throw PcLinkException('injoignable (${pError.osError?.message ?? pError.message})');
    } on TimeoutException {
      noteActivity('synchro', 'pas de réponse du récepteur');
      throw const PcLinkException('pas de réponse (le récepteur tourne-t-il ?)');
    } finally {
      vClient.close(force: true);
    }
  }

  @override
  Future<String?> fetch(PcBridge pBridge) async {
    final (vCode, vText) = await _call(pBridge, 'GET');
    if (vCode == 404) {
      return null;
    }
    _check(vCode);

    return vText;
  }

  @override
  Future<void> store(PcBridge pBridge, String pSealed) async {
    final (vCode, _) = await _call(pBridge, 'PUT', pBody: pSealed);
    _check(vCode);
  }

  void _check(int pCode) {
    if (pCode == 401) {
      noteActivity('synchro', 'jeton refusé par le récepteur', pLevel: LogLevel.error);
      throw const PcLinkException('jeton refusé par le récepteur');
    }
    if (pCode != 200) {
      noteActivity('synchro', 'le récepteur a répondu $pCode');
      throw PcLinkException('le récepteur a répondu $pCode');
    }
  }
}
