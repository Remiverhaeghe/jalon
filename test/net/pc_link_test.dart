import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/net/pc_link.dart';

void main() {
  const vLink = HttpPcLink();

  test('une adresse hors du réseau de la maison est refusée avant tout envoi', () {
    expect(
      vLink.send(const PcBridge(host: '8.8.8.8', token: 'abcdefgh'), 'a.txt', [1]),
      throwsA(isA<PcLinkException>()),
    );
  });

  test('un fichier trop gros est refusé avant tout envoi', () {
    const vBridge = PcBridge(host: '192.168.1.20', token: 'abcdefgh');

    expect(
      vLink.send(vBridge, 'a.txt', List.filled(maxBridgeBytes + 1, 0)),
      throwsA(
        isA<PcLinkException>().having((pError) => pError.reason, 'raison', 'fichier trop gros'),
      ),
    );
  });

  test('lire la boîte du PC refuse aussi une adresse hors du réseau de la maison', () {
    const vBridge = PcBridge(host: '8.8.8.8', token: 'abcdefgh');

    expect(vLink.listBox(vBridge), throwsA(isA<PcLinkException>()));
    expect(vLink.fetch(vBridge, 'a.csv'), throwsA(isA<PcLinkException>()));
    expect(vLink.markDone(vBridge, 'a.csv'), throwsA(isA<PcLinkException>()));
  });

  test('le motif se lit tel quel', () {
    expect(const PcLinkException('jeton refusé').toString(), 'jeton refusé');
  });
}
