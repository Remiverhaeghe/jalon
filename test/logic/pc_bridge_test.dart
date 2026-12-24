import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pc_bridge.dart';

void main() {
  test('seules les adresses du réseau privé sont acceptées', () {
    expect(isPrivateAddress('192.168.1.20'), isTrue);
    expect(isPrivateAddress(' 10.0.0.5 '), isTrue);
    expect(isPrivateAddress('172.16.0.1'), isTrue);
    expect(isPrivateAddress('172.31.255.254'), isTrue);
    expect(isPrivateAddress('172.15.0.1'), isFalse);
    expect(isPrivateAddress('172.32.0.1'), isFalse);
    expect(isPrivateAddress('192.169.1.1'), isFalse);
    expect(isPrivateAddress('8.8.8.8'), isFalse);
    expect(isPrivateAddress('192.168.1'), isFalse);
    expect(isPrivateAddress('192.168.1.256'), isFalse);
    expect(isPrivateAddress('192.168.01.2'), isFalse);
    expect(isPrivateAddress('pc.maison'), isFalse);
  });

  test('un pont est prêt avec une adresse privée, un port valide et un jeton assez long', () {
    expect(const PcBridge(host: '192.168.1.20', token: 'abcdefgh').isValid, isTrue);
    expect(const PcBridge(host: '192.168.1.20', token: 'abcdefg').isValid, isFalse);
    expect(const PcBridge(host: '8.8.8.8', token: 'abcdefgh').isValid, isFalse);
    expect(const PcBridge(host: '192.168.1.20', port: 1023, token: 'abcdefgh').isValid, isFalse);
    expect(const PcBridge(host: '192.168.1.20', port: 1024, token: 'abcdefgh').isValid, isTrue);
    expect(const PcBridge(host: '192.168.1.20', port: 65535, token: 'abcdefgh').isValid, isTrue);
    expect(const PcBridge(host: '192.168.1.20', port: 65536, token: 'abcdefgh').isValid, isFalse);
  });

  test('le réglage se relit tel qu\'il a été écrit', () {
    const vBridge = PcBridge(host: '192.168.1.20', port: 9000, token: 'jeton-fictif');

    final vRead = parsePcBridge(pcBridgeJson(vBridge));

    expect(vRead.host, '192.168.1.20');
    expect(vRead.port, 9000);
    expect(vRead.token, 'jeton-fictif');
  });

  test('un fichier abîmé ou incomplet redonne un pont vide ou par défaut', () {
    expect(parsePcBridge('pas du json').host, '');
    expect(parsePcBridge('[1, 2]').token, '');
    final vPartial = parsePcBridge('{"host": 12, "port": "x"}');
    expect(vPartial.host, '');
    expect(vPartial.port, defaultBridgePort);
  });

  test('le nom du fichier porte le sujet, la date et l\'heure', () {
    expect(
      bridgeFileName('echeances', 'json', DateTime(2026, 3, 4, 5, 6, 7)),
      'jalon-echeances-20260304-050607.json',
    );
  });

  test('la date de la dernière récupération se garde et se relit', () {
    final vBridge = const PcBridge(
      host: '192.168.1.20',
      token: 'jeton-fictif',
    ).withLastFetch(DateTime(2026, 12, 24, 15));
    final vBack = parsePcBridge(pcBridgeJson(vBridge));

    expect(vBack.lastFetch, DateTime(2026, 12, 24, 15));
    expect(vBack.host, '192.168.1.20');
    expect(parsePcBridge('{"host":"192.168.1.20","lastFetch":"pas une date"}').lastFetch, isNull);
  });
}
