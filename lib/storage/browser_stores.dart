import 'dart:convert';

import 'package:web/web.dart' as web;

import '../logic/item.dart';
import '../logic/pc_bridge.dart';
import 'item_codec.dart';
import 'item_store.dart';
import 'paper_store.dart';
import 'pc_bridge_store.dart';
import 'settings_store.dart';

/// Clés du stockage local du navigateur.
const itemsKey = 'jalon.elements';
const settingsKey = 'jalon.reglages';
const papersKey = 'jalon.papiers';

/// Éléments dans le stockage local du navigateur, au même format que le fichier du téléphone.
class BrowserItemStore implements ItemStore {
  @override
  Future<List<JalonItem>> load() async {
    final vText = web.window.localStorage.getItem(itemsKey);
    if (vText == null) {
      return const [];
    }
    try {
      return decodeItems(vText);
    } on FormatException {
      // Un contenu abîmé est mis de côté plutôt qu'écrasé à la prochaine sauvegarde
      web.window.localStorage.setItem('$itemsKey.abime', vText);

      return const [];
    }
  }

  @override
  Future<void> save(List<JalonItem> pItems) async {
    web.window.localStorage.setItem(itemsKey, encodeItems(pItems));
  }
}

/// Réglages dans le stockage local du navigateur.
class BrowserSettingsStore implements SettingsStore {
  @override
  Future<Map<String, Object?>> load() async {
    final vText = web.window.localStorage.getItem(settingsKey);
    if (vText == null) {
      return {};
    }
    try {
      final vJson = jsonDecode(vText);

      return vJson is Map<String, Object?> ? vJson : {};
    } on FormatException {
      return {};
    }
  }

  @override
  Future<void> save(Map<String, Object?> pSettings) async {
    web.window.localStorage.setItem(settingsKey, jsonEncode(pSettings));
  }
}

/// Papiers dans le stockage local du navigateur, au même format que le fichier du téléphone.
class BrowserPaperStore implements PaperStore {
  @override
  Future<PaperData> load() async {
    final vText = web.window.localStorage.getItem(papersKey);
    if (vText == null) {
      return const PaperData();
    }
    try {
      return decodePapers(vText);
    } on FormatException {
      web.window.localStorage.setItem('$papersKey.abime', vText);

      return const PaperData();
    }
  }

  @override
  Future<void> save(PaperData pData) async {
    web.window.localStorage.setItem(papersKey, encodePapers(pData));
  }
}

/// Réglage du PC dans le navigateur : l'adresse est celle de la page quand elle vient du récepteur,
/// le jeton reste ici et ne part dans aucune sauvegarde.
class BrowserPcBridgeStore implements PcBridgeStore {
  static const _key = 'jalon.pont';

  @override
  Future<PcBridge> load() async {
    final vText = web.window.localStorage.getItem(_key);
    final vSaved = vText == null ? const PcBridge() : parsePcBridge(vText);
    if (vSaved.host.isNotEmpty) {
      return vSaved;
    }
    final vLocation = web.window.location;

    return PcBridge(
      host: vLocation.hostname,
      port: int.tryParse(vLocation.port) ?? defaultBridgePort,
      token: vSaved.token,
    );
  }

  @override
  Future<void> save(PcBridge pBridge) async {
    web.window.localStorage.setItem(_key, pcBridgeJson(pBridge));
  }
}
