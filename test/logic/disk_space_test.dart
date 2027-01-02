import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/disk_space.dart';

void main() {
  test('df donne les octets libres : la colonne disponible, en Ko', () {
    const vOutput = '''
Filesystem     1K-blocks     Used Available Use% Mounted on
/dev/block/dm-9 113000000 60000000  52000000  54% /data
''';

    expect(parseDfFreeBytes(vOutput), 52000000 * 1024);
  });

  test('un nom de système de fichiers passé à la ligne se lit quand même', () {
    const vOutput = '''
Filesystem     1K-blocks     Used Available Use% Mounted on
/dev/block/mapper/userdata-long-name
               113000000 60000000  1000  54% /data
''';

    expect(parseDfFreeBytes(vOutput), 1000 * 1024);
  });

  test('une sortie vide, trop courte ou illisible ne donne rien', () {
    expect(parseDfFreeBytes(''), isNull);
    expect(parseDfFreeBytes('Filesystem 1K-blocks Used Available'), isNull);
    expect(parseDfFreeBytes('Filesystem\n/dev a b'), isNull);
    expect(parseDfFreeBytes('Filesystem\n/dev a b c d e'), isNull);
    expect(parseDfFreeBytes('Filesystem\n/dev 1 2 -5 4% /data'), isNull);
  });

  test('le niveau suit l\'espace libre : confortable, moins d\'1 Go, moins de 200 Mo', () {
    const vMega = 1024 * 1024;

    expect(const DiskSpace(usedBytes: 1).level, DiskLevel.ok);
    expect(const DiskSpace(usedBytes: 1, freeBytes: 1024 * vMega).level, DiskLevel.ok);
    expect(const DiskSpace(usedBytes: 1, freeBytes: 1023 * vMega).level, DiskLevel.low);
    expect(const DiskSpace(usedBytes: 1, freeBytes: 200 * vMega).level, DiskLevel.low);
    expect(const DiskSpace(usedBytes: 1, freeBytes: 199 * vMega).level, DiskLevel.critical);
  });
}
