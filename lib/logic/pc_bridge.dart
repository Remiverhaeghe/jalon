/// Pont vers un ordinateur du réseau de la maison : l'adresse, le port et le jeton du récepteur
/// (`recevoir_diagnostic.py`, le même que pour Home) auquel Jalon dépose ses fichiers.
library;

import 'dart:convert';

/// Port que le récepteur écoute par défaut.
const defaultBridgePort = 8765;

/// Taille maximale d'un fichier déposé ; le récepteur la refuse aussi.
const maxBridgeBytes = 25 * 1024 * 1024;

/// Dossier du récepteur où Jalon range ses fichiers.
const bridgeApp = 'jalon';

/// Adresse IPv4 d'un réseau privé (10.x, 172.16 à 172.31, 192.168.x) : Jalon ne dépose qu'à un
/// ordinateur de la maison, jamais à une adresse d'Internet.
bool isPrivateAddress(String pHost) {
  final vParts = pHost.trim().split('.');
  if (vParts.length != 4) {
    return false;
  }
  final vNumbers = <int>[];
  for (final vPart in vParts) {
    final vNumber = int.tryParse(vPart);
    if (vNumber == null || vNumber < 0 || vNumber > 255 || vPart != '$vNumber') {
      return false;
    }
    vNumbers.add(vNumber);
  }

  return vNumbers[0] == 10 ||
      (vNumbers[0] == 172 && vNumbers[1] >= 16 && vNumbers[1] <= 31) ||
      (vNumbers[0] == 192 && vNumbers[1] == 168);
}

class PcBridge {
  const PcBridge({
    this.host = '',
    this.port = defaultBridgePort,
    this.token = '',
    this.lastFetch,
  });

  final String host;
  final int port;
  final String token;

  /// Dernière récupération réussie sur le PC ; null tant qu'il n'y en a pas eu.
  final DateTime? lastFetch;

  PcBridge withLastFetch(DateTime pAt) =>
      PcBridge(host: host, port: port, token: token, lastFetch: pAt);

  /// Prêt à servir : une adresse du réseau de la maison, un port valide et un jeton.
  bool get isValid =>
      isPrivateAddress(host.trim()) && port >= 1024 && port <= 65535 && token.trim().length >= 8;
}

String pcBridgeJson(PcBridge pBridge) => const JsonEncoder.withIndent(
  '  ',
).convert({
  'version': 1,
  'host': pBridge.host,
  'port': pBridge.port,
  'token': pBridge.token,
  if (pBridge.lastFetch != null) 'lastFetch': pBridge.lastFetch!.toIso8601String(),
});

/// Relit le fichier ; un fichier abîmé redonne un pont vide.
PcBridge parsePcBridge(String pText) {
  try {
    final vDecoded = jsonDecode(pText);
    if (vDecoded is! Map<String, Object?>) {
      return const PcBridge();
    }
    final vHost = vDecoded['host'];
    final vPort = vDecoded['port'];
    final vToken = vDecoded['token'];
    final vFetch = vDecoded['lastFetch'];

    return PcBridge(
      host: vHost is String ? vHost : '',
      port: vPort is int ? vPort : defaultBridgePort,
      token: vToken is String ? vToken : '',
      lastFetch: vFetch is String ? DateTime.tryParse(vFetch) : null,
    );
  } on FormatException {
    return const PcBridge();
  }
}

/// Nom d'un fichier déposé : `jalon-<sujet>-aaaammjj-hhmmss.<extension>`, jamais deux fois le
/// même, pour ne rien écraser sur le PC.
String bridgeFileName(String pTopic, String pExtension, DateTime pAt) {
  String two(int pValue) => pValue.toString().padLeft(2, '0');

  return 'jalon-$pTopic-${pAt.year}${two(pAt.month)}${two(pAt.day)}-'
      '${two(pAt.hour)}${two(pAt.minute)}${two(pAt.second)}.$pExtension';
}
