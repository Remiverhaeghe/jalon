import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/folder_groups.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/profiles.dart';

void main() {
  test('moi d\'abord, puis les proches dans leur ordre, les orphelins chez moi', () {
    final vGroups = groupFoldersByOwner(
      const [
        PaperFolder(id: 'a', name: 'A', ownerId: 'p2'),
        PaperFolder(id: 'b', name: 'B'),
        PaperFolder(id: 'c', name: 'C', ownerId: 'p1'),
        PaperFolder(id: 'd', name: 'D', ownerId: 'perdu'),
        PaperFolder(id: 'e', name: 'E', ownerId: 'p2'),
      ],
      const [
        Profile(id: 'p1', name: 'Un'),
        Profile(id: 'p2', name: 'Deux'),
        Profile(id: 'p3', name: 'Trois'),
      ],
    );

    expect([for (final vGroup in vGroups) vGroup.ownerId], ['', 'p1', 'p2']);
    expect([for (final vFolder in vGroups[0].folders) vFolder.id], ['b', 'd']);
    expect([for (final vFolder in vGroups[2].folders) vFolder.id], ['a', 'e']);
  });

  test('sans dossier, aucun groupe', () {
    expect(groupFoldersByOwner(const [], const []), isEmpty);
  });
}
