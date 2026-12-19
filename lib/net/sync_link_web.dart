import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../logic/activity_log.dart';
import '../logic/pc_bridge.dart';
import 'pc_link.dart';
import 'sync_link.dart';

/// Lien de synchronisation du navigateur.
SyncLink openSyncLink() => const BrowserSyncLink();

/// Le navigateur n'appelle que le récepteur qui l'a servi : une page en HTTPS ne peut pas écrire
/// vers une adresse HTTP de la maison, et la page servie par le récepteur (`--web`) est de la même
/// origine, donc sans autorisation croisée. Le jeton part dans l'en-tête, jamais dans l'adresse.
class BrowserSyncLink implements SyncLink {
  const BrowserSyncLink();

  Future<(int, String)> _call(PcBridge pBridge, String pMethod, {String? pBody}) async {
    final vLocation = web.window.location;
    if (vLocation.protocol != 'http:' || !isPrivateAddress(vLocation.hostname)) {
      throw const PcLinkException(
        'ouvre Jalon depuis le PC de la maison (adresse http://… du récepteur)',
      );
    }
    if (pBridge.token.trim().length < 8) {
      throw const PcLinkException('jeton non valide');
    }
    final vHeaders = {'Authorization': 'Bearer ${pBridge.token.trim()}'}.jsify()! as JSObject;
    try {
      final vInit = web.RequestInit(
        method: pMethod,
        headers: vHeaders,
        body: pBody?.toJS,
      );
      final vResponse = await web.window.fetch('/synchro?appli=$bridgeApp'.toJS, vInit).toDart;
      final vText = (await vResponse.text().toDart).toDart;

      return (vResponse.status, vText);
    } on Object {
      noteActivity('synchro', 'récepteur injoignable depuis le navigateur');
      throw const PcLinkException('injoignable (le récepteur tourne-t-il ?)');
    }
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
}
