import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/state/my_name_store.dart';
import 'package:jalon/state/owner_filing.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/paper_store.dart';

import '../support/fakes.dart';

Future<PapersController> _papers() async {
  final vPapers = PapersController(MemoryPaperStore(const PaperData()));
  await vPapers.load();

  return vPapers;
}

void main() {
  test('sans réglages, le dossier va chez « moi »', () async {
    final vPapers = await _papers();

    final vFolder = await folderForName(null, vPapers, 'Paul Fictif');

    expect(vFolder.name, 'Paul Fictif');
    expect(vFolder.ownerId, Profile.meId);
  });

  test('un nom inconnu crée un proche et range le dossier chez lui', () async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setMyName('Alice Exemple');
    final vPapers = await _papers();

    final vFolder = await folderForName(vSettings, vPapers, 'Paul Fictif');

    expect(vSettings.profiles.map((pProfile) => pProfile.name), ['Paul Fictif']);
    expect(vFolder.ownerId, vSettings.profiles.single.id);
  });

  test('mon propre nom range le dossier chez « moi », sans nouveau proche', () async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setMyName('Alice Exemple');
    final vPapers = await _papers();

    final vFolder = await folderForName(vSettings, vPapers, 'Alice Exemple');

    expect(vSettings.profiles, isEmpty);
    expect(vFolder.ownerId, Profile.meId);
  });
}
