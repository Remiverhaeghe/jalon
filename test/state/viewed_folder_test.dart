import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/viewed_folder.dart';
import 'package:jalon/storage/paper_store.dart';


void main() {
  const vProfiles = [Profile(id: 'p1', name: 'Anne Exemple')];

  test('un proche sans dossier reçoit le sien, une seule fois', () async {
    final vPapers = PapersController(MemoryPaperStore());
    await vPapers.load();

    expect(await ensureViewedFolder(vPapers, const ProfileView.only('p1'), vProfiles), isTrue);
    expect(await ensureViewedFolder(vPapers, const ProfileView.only('p1'), vProfiles), isFalse);

    expect(vPapers.folders, hasLength(1));
    expect(vPapers.folders.single.name, 'Anne Exemple');
    expect(vPapers.folders.single.ownerId, 'p1');
  });

  test('moi, la vue « tous » et un profil inconnu ne créent rien', () async {
    final vPapers = PapersController(MemoryPaperStore());
    await vPapers.load();

    expect(
      await ensureViewedFolder(vPapers, const ProfileView.only(Profile.meId), vProfiles),
      isFalse,
    );
    expect(await ensureViewedFolder(vPapers, const ProfileView.all(), vProfiles), isFalse);
    expect(await ensureViewedFolder(vPapers, const ProfileView.only('x'), vProfiles), isFalse);
    expect(vPapers.folders, isEmpty);
  });
}
