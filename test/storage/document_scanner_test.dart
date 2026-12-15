import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/storage/document_scanner.dart';

void main() {
  test('un fichier rendu en file:// ou en chemin simple donne le même chemin', () {
    expect(scannedPath('file:///data/user/0/cache/scan.pdf'), '/data/user/0/cache/scan.pdf');
    expect(scannedPath('/data/user/0/cache/page1.jpg'), '/data/user/0/cache/page1.jpg');
  });
}
