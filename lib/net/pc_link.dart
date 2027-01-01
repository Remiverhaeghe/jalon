import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:typed_data';

import '../logic/pc_bridge.dart';
import '../logic/activity_log.dart';

/// Pourquoi un dépôt a échoué, dans une phrase que l'on peut afficher.
class PcLinkException implements Exception {
  const PcLinkException(this.reason);

  final String reason;

  @override
  String toString() => reason;
}

/// Un fichier que le PC garde pour le téléphone (dossier `a-envoyer` du récepteur).
class PcBoxFile {
  const PcBoxFile(this.name, this.size);

  final String name;
  final int size;
}

/// Échange avec l'ordinateur de la maison ; remplacé par une fausse dans les tests.
abstract interface class PcLink {
  Future<void> send(PcBridge pBridge, String pFileName, List<int> pBytes);

  /// Fichiers que le PC garde pour Jalon.
  Future<List<PcBoxFile>> listBox(PcBridge pBridge);

  /// Un fichier de cette liste.
  Future<Uint8List> fetch(PcBridge pBridge, String pFileName);

  /// Dit au PC que ce fichier de la boîte est rangé : il passe dans le dossier `historique`, daté,
  /// sans rien effacer.
  Future<void> markDone(PcBridge pBridge, String pFileName);
}

/// HTTP sur le réseau de la maison, jamais ailleurs : l'adresse est vérifiée avant chaque envoi.
/// Le jeton part dans l'en-tête et n'est jamais noté dans le journal. Aucune redirection n'est
/// suivie : une réponse qui renverrait vers une autre adresse ne reçoit pas le jeton.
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
      vRequest.followRedirects = false;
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
        noteActivity('pont', 'le récepteur a répondu ${vResponse.statusCode} (POST /depot)');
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

  @override
  Future<List<PcBoxFile>> listBox(PcBridge pBridge) async {
    final vBody = await _get(pBridge, '/boite', {'appli': bridgeApp});
    try {
      final vList = jsonDecode(utf8.decode(vBody));
      if (vList is! List) {
        throw const FormatException();
      }

      return [
        for (final vEntry in vList)
          if (vEntry is Map<String, Object?> && vEntry['nom'] is String && vEntry['taille'] is int)
            PcBoxFile(vEntry['nom']! as String, vEntry['taille']! as int),
      ];
    } on FormatException {
      noteActivity('pont', 'liste du récepteur illisible');
      throw const PcLinkException('liste illisible');
    }
  }

  @override
  Future<Uint8List> fetch(PcBridge pBridge, String pFileName) async {
    final vBody = await _get(pBridge, '/boite/fichier', {'appli': bridgeApp, 'nom': pFileName});
    noteActivity('pont', 'fichier récupéré (${vBody.length} octets)');

    return vBody;
  }

  @override
  Future<void> markDone(PcBridge pBridge, String pFileName) async {
    if (!pBridge.isValid) {
      throw const PcLinkException('adresse, port ou jeton non valide');
    }
    final vClient = HttpClient()..connectionTimeout = _timeout;
    try {
      final vUri = Uri(
        scheme: 'http',
        host: pBridge.host.trim(),
        port: pBridge.port,
        path: '/boite/traite',
        queryParameters: {'appli': bridgeApp, 'nom': pFileName},
      );
      final vRequest = await vClient.postUrl(vUri).timeout(_timeout);
      vRequest.followRedirects = false;
      vRequest.headers
        ..set(HttpHeaders.authorizationHeader, 'Bearer ${pBridge.token.trim()}')
        ..contentLength = 0;
      final vResponse = await vRequest.close().timeout(_timeout);
      await vResponse.drain<void>();
      if (vResponse.statusCode != 200) {
        noteActivity('pont', 'le récepteur a répondu ${vResponse.statusCode} au rangement');
        throw PcLinkException('le récepteur a répondu ${vResponse.statusCode}');
      }
      noteActivity('pont', 'fichier passé dans l\'historique du PC');
    } on SocketException catch (pError) {
      throw PcLinkException('injoignable (${pError.osError?.message ?? pError.message})');
    } on TimeoutException {
      throw const PcLinkException('pas de réponse (le récepteur tourne-t-il ?)');
    } finally {
      vClient.close(force: true);
    }
  }

  /// Lecture sur le réseau de la maison seulement ; le jeton part dans l'en-tête, jamais noté.
  Future<Uint8List> _get(PcBridge pBridge, String pPath, Map<String, String> pQuery) async {
    if (!pBridge.isValid) {
      throw const PcLinkException('adresse, port ou jeton non valide');
    }
    final vClient = HttpClient()..connectionTimeout = _timeout;
    try {
      final vUri = Uri(
        scheme: 'http',
        host: pBridge.host.trim(),
        port: pBridge.port,
        path: pPath,
        queryParameters: pQuery,
      );
      final vRequest = await vClient.getUrl(vUri).timeout(_timeout);
      vRequest.followRedirects = false;
      vRequest.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${pBridge.token.trim()}');
      final vResponse = await vRequest.close().timeout(_timeout);
      if (vResponse.statusCode == 401) {
        await vResponse.drain<void>();
        noteActivity('pont', 'jeton refusé par le récepteur', pLevel: LogLevel.error);
        throw const PcLinkException('jeton refusé par le récepteur');
      }
      if (vResponse.statusCode != 200) {
        await vResponse.drain<void>();
        noteActivity('pont', 'le récepteur a répondu ${vResponse.statusCode} (GET $pPath)');
        throw PcLinkException('le récepteur a répondu ${vResponse.statusCode}');
      }
      final vBuilder = BytesBuilder(copy: false);
      await for (final vChunk in vResponse.timeout(_timeout)) {
        vBuilder.add(vChunk);
        if (vBuilder.length > maxBridgeBytes) {
          throw const PcLinkException('fichier trop gros');
        }
      }

      return vBuilder.takeBytes();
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
