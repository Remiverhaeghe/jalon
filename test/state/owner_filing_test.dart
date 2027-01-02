import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/contact_role.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/state/my_name_store.dart';
import 'package:jalon/state/owner_filing.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/paper_store.dart';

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

  test('un contact (conseillère, locataire) ne crée ni proche ni dossier', () async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setMyName('Alice Exemple');
    final vPapers = await _papers();

    final vFiling = await ownerForName(
      vSettings,
      vPapers,
      'Léa Fictive',
      pContact: ContactKind.banker,
    );

    expect(vFiling.contact, ContactKind.banker);
    expect(vFiling.created, isNull);
    expect(vSettings.profiles, isEmpty);
    expect(vPapers.folders, isEmpty);
  });

  test('mon nom reste le mien même quand un mot de rôle l\'entoure', () async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setMyName('Alice Exemple');
    final vPapers = await _papers();

    final vFiling = await ownerForName(
      vSettings,
      vPapers,
      'Alice Exemple',
      pContact: ContactKind.tenant,
    );

    expect(vFiling.contact, isNull);
    expect(vFiling.ownerId, Profile.meId);
  });

  test('sans « Qui suis-je ? », un contact reste un contact', () async {
    final vPapers = await _papers();

    final vFiling = await ownerForName(null, vPapers, 'Léa Fictive', pContact: ContactKind.banker);

    expect(vFiling.contact, ContactKind.banker);
  });
}
