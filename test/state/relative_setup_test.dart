import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/relative_setup.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';

void main() {
  final vProfile = Profile.named(
    id: 'p1',
    lastName: 'Fictive',
    firstName: 'Léa',
    relation: ProfileRelation.child,
    birthDate: DateTime(2020, 5, 4),
  );

  Future<(SettingsController, PapersController)> open([PaperData? pData]) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vPapers = PapersController(MemoryPaperStore(pData ?? const PaperData()));
    await vPapers.load();

    return (vSettings, vPapers);
  }

  test('un nouveau proche reçoit son dossier et sa fiche préremplie', () async {
    final (vSettings, vPapers) = await open();

    final vDone = await setUpRelative(pSettings: vSettings, pPapers: vPapers, pProfile: vProfile);

    expect(vDone, (folder: true, card: true));
    expect(vPapers.folders.single.ownerId, 'p1');
    expect(vPapers.folders.single.name, 'Léa Fictive');
    final vCard = vSettings.people.single;
    expect(vCard.role, PersonRole.child);
    expect(vCard.lastName, 'Fictive');
    expect(vCard.birthDate, DateTime(2020, 5, 4));
  });

  test('un dossier et une fiche déjà là ne sont ni doublés ni écrasés', () async {
    final (vSettings, vPapers) = await open(
      const PaperData(
        folders: [PaperFolder(id: 'f', name: 'Autre nom', ownerId: 'p1')],
      ),
    );
    await vSettings.setPerson(
      const Person(id: 'x', role: PersonRole.friend, lastName: 'Fictive', firstName: 'Léa'),
    );

    final vDone = await setUpRelative(pSettings: vSettings, pPapers: vPapers, pProfile: vProfile);

    expect(vDone, (folder: false, card: false));
    expect(vPapers.folders.length, 1);
    expect(vSettings.people.single.role, PersonRole.friend);
  });
}
