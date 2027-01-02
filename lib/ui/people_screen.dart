import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/paper_contact.dart';
import '../logic/owner_match.dart';
import '../logic/people.dart';
import '../logic/people_alerts.dart';
import '../logic/profiles.dart';
import '../logic/savs_form.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/text_clipboard.dart';
import 'folder_screen.dart';
import 'person_sheet_screen.dart';
import 'savs_screen.dart';
import 'vault_screen.dart';
import 'borne_mark.dart';

String personRoleLabel(AppLocalizations pTexts, PersonRole pRole) => switch (pRole) {
  PersonRole.concerned => pTexts.peopleRoleConcerned,
  PersonRole.parent => pTexts.peopleRoleParent,
  PersonRole.sibling => pTexts.peopleRoleSibling,
  PersonRole.spouse => pTexts.peopleRoleSpouse,
  PersonRole.child => pTexts.peopleRoleChild,
  PersonRole.family => pTexts.peopleRoleFamily,
  PersonRole.friend => pTexts.peopleRoleFriend,
  PersonRole.banker => pTexts.peopleRoleBanker,
  PersonRole.tenant => pTexts.peopleRoleTenant,
  PersonRole.landlord => pTexts.peopleRoleLandlord,
  PersonRole.professional => pTexts.peopleRoleProfessional,
  PersonRole.other => pTexts.peopleRoleOther,
};

/// La fiche d'une personne en lignes « étiquette : valeur », prête à recopier dans un dossier.
String personCard(AppLocalizations pTexts, Person pPerson) {
  final vLines = <String>[
    '${pTexts.peopleLastName} : ${pPerson.lastName.toUpperCase()}',
    '${pTexts.peopleFirstName} : ${pPerson.firstName}',
    if (pPerson.birthDate != null)
      '${pTexts.peopleBirthDate} : ${formatFrenchDate(pPerson.birthDate!)}',
    if (pPerson.birthPlace.isNotEmpty) '${pTexts.peopleBirthPlace} : ${pPerson.birthPlace}',
    if (pPerson.address.isNotEmpty) '${pTexts.peopleAddress} : ${pPerson.address}',
    if (pPerson.phone.isNotEmpty) '${pTexts.peoplePhone} : ${pPerson.phone}',
    if (pPerson.mobile.isNotEmpty) '${pTexts.peopleMobile} : ${pPerson.mobile}',
    if (pPerson.email.isNotEmpty) '${pTexts.peopleEmail} : ${pPerson.email}',
  ];

  return vLines.join('\n');
}

/// Les proches de la personne accompagnée (elle-même, parents, frères et sœurs, conjoint) avec de
/// quoi les identifier. Les fiches restent dans les réglages du téléphone, derrière le code de
/// l'appli, et ne sont jamais envoyées.
class PeopleScreen extends StatefulWidget {
  const PeopleScreen({
    super.key,
    required this.settings,
    this.clipboard = const SystemClipboard(),
    this.newId,
    this.papers,
  });

  final SettingsController settings;

  /// Papiers, pour ouvrir le dossier d'une fiche ; sans eux, pas de lien vers les papiers.
  final PapersController? papers;
  final TextClipboard clipboard;

  /// Générateur d'identifiants, fixé dans les tests.
  final String Function()? newId;

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  Future<void> _edit(Person? pPerson) async {
    final vPerson = await showDialog<Person>(
      context: context,
      builder: (_) => _PersonDialog(
        person: pPerson,
        id:
            pPerson?.id ??
            (widget.newId ?? () => DateTime.now().microsecondsSinceEpoch.toString())(),
      ),
    );
    if (vPerson != null) {
      await widget.settings.setPerson(vPerson);
    }
  }

  /// Le lien de la fiche avec le foyer, quand elle peut y entrer ; null pour un contact (banque,
  /// locataire…), la personne concernée ou une fiche déjà dans les proches.
  ProfileRelation? _relationOf(Person pPerson) {
    if (isContactRole(pPerson.role) || pPerson.role == PersonRole.concerned) {
      return null;
    }
    if (widget.settings.profiles.any((pProfile) => sameName(pProfile.name, pPerson.displayName))) {
      return null;
    }

    return switch (pPerson.role) {
      PersonRole.spouse => ProfileRelation.spouse,
      PersonRole.child => ProfileRelation.child,
      PersonRole.sibling => ProfileRelation.sibling,
      PersonRole.parent => ProfileRelation.parent,
      _ => ProfileRelation.other,
    };
  }

  Future<void> _promote(Person pPerson, ProfileRelation pRelation) async {
    final vId = (widget.newId ?? () => DateTime.now().microsecondsSinceEpoch.toString())();
    await widget.settings.setProfile(
      Profile.named(
        id: 'p$vId',
        lastName: pPerson.lastName,
        firstName: pPerson.firstName,
        relation: pRelation,
        birthDate: pPerson.role == PersonRole.child ? pPerson.birthDate : null,
      ),
    );
  }

  /// Ouvre une fiche préremplie avec le nom du dossier [pName] : le premier mot est le prénom.
  Future<void> _createFor(String pName) {
    final vWords = pName.trim().split(RegExp(r'\s+'));
    final vId = (widget.newId ?? () => DateTime.now().microsecondsSinceEpoch.toString())();

    return _edit(
      Person(
        id: vId,
        role: PersonRole.family,
        firstName: vWords.first,
        lastName: vWords.skip(1).join(' '),
      ),
    );
  }

  Widget _alerts(AppLocalizations pTexts, List<PeopleAlert> pAlerts) {
    return Card(
      key: const Key('people-alerts'),
      child: Column(
        children: [
          for (final vAlert in pAlerts)
            ListTile(
              key: Key(
                vAlert.kind == PeopleAlertKind.folderNoPerson
                    ? 'people-alert-folder-${vAlert.id}'
                    : 'people-alert-phone-${vAlert.id}',
              ),
              leading: Icon(
                vAlert.kind == PeopleAlertKind.folderNoPerson
                    ? Icons.person_add_alt
                    : Icons.phone_disabled_outlined,
                color: Colors.orange.shade800,
              ),
              title: Text(
                vAlert.kind == PeopleAlertKind.folderNoPerson
                    ? pTexts.peopleAlertNoPerson(vAlert.name)
                    : pTexts.peopleAlertNoPhone(vAlert.name),
              ),
              onTap: () => vAlert.kind == PeopleAlertKind.folderNoPerson
                  ? _createFor(vAlert.name)
                  : _edit(widget.settings.people.where((pOne) => pOne.id == vAlert.id).first),
            ),
        ],
      ),
    );
  }

  Future<void> _copy(Person pPerson) async {
    final vTexts = AppLocalizations.of(context);
    final vMessenger = ScaffoldMessenger.of(context);
    await widget.clipboard.write(personCard(vTexts, pPerson));
    vMessenger.showSnackBar(SnackBar(content: Text(vTexts.peopleCopied)));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.peopleTitle),
        actions: [
          IconButton(
            key: const Key('open-savs'),
            tooltip: vTexts.savsOpen,
            icon: const Icon(Icons.description_outlined),
            onPressed: () => Navigator.of(
              pContext,
            ).push(MaterialPageRoute<void>(builder: (_) => SavsScreen(settings: widget.settings))),
          ),
          IconButton(
            key: const Key('open-mdph'),
            tooltip: vTexts.mdphOpen,
            icon: const Icon(Icons.assignment_outlined),
            onPressed: () => Navigator.of(pContext).push(
              MaterialPageRoute<void>(
                builder: (_) => SavsScreen(settings: widget.settings, spec: mdphSpec),
              ),
            ),
          ),
          IconButton(
            key: const Key('open-vault'),
            tooltip: vTexts.vaultOpen,
            icon: const Icon(Icons.lock_outline),
            onPressed: () => Navigator.of(
              pContext,
            ).push(MaterialPageRoute<void>(builder: (_) => VaultScreen(settings: widget.settings))),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('person-add'),
        onPressed: () => _edit(null),
        icon: const Icon(Icons.person_add_alt),
        label: Text(vTexts.peopleAdd),
      ),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (pBuilder, _) {
          final vPeople = sortedPeople(widget.settings.people);
          final vAlerts = peopleAlerts(vPeople, widget.papers?.folders ?? const []);

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
            children: [
              if (vAlerts.isNotEmpty) _alerts(vTexts, vAlerts),
              if (vPeople.isEmpty)
                EmptyNote(
                  text: vTexts.peopleEmpty,
                  icon: Icons.groups_outlined,
                  family: DueFamily.subscription,
                ),
              for (final vPerson in vPeople)
                Card(
                  child: ListTile(
                    key: Key('person-${vPerson.id}'),
                    leading: Tooltip(
                      message: vPerson.missingCount == 0
                          ? vTexts.peopleComplete
                          : vTexts.peopleMissing(vPerson.missingCount),
                      child: Badge(
                        key: Key('person-missing-${vPerson.id}'),
                        isLabelVisible: vPerson.missingCount > 0,
                        label: Text('${vPerson.missingCount}'),
                        backgroundColor: Colors.orange.shade800,
                        child: Icon(
                          vPerson.missingCount == 0
                              ? Icons.check_circle_outline
                              : Icons.person_outline,
                        ),
                      ),
                    ),
                    title: Text(vPerson.displayName.isEmpty ? '—' : vPerson.displayName),
                    subtitle: Text(
                      [
                        personRoleLabel(vTexts, vPerson.role),
                        if (vPerson.mobile.isNotEmpty) vPerson.mobile,
                      ].join(' · '),
                    ),
                    onTap: () => _edit(vPerson),
                    trailing: Wrap(
                      children: [
                        IconButton(
                          key: Key('person-sheet-open-${vPerson.id}'),
                          tooltip: vTexts.personSheetOpen,
                          icon: const Icon(Icons.badge_outlined),
                          onPressed: () => Navigator.of(pContext).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PersonSheetScreen(
                                person: vPerson,
                                settings: widget.settings,
                                papers: widget.papers,
                                clipboard: widget.clipboard,
                              ),
                            ),
                          ),
                        ),
                        if (widget.papers case final PapersController vPapers
                            when folderOfPerson(vPapers.folders, vPerson) != null)
                          IconButton(
                            key: Key('person-papers-${vPerson.id}'),
                            tooltip: vTexts.peopleOpenPapers,
                            icon: const Icon(Icons.folder_open_outlined),
                            onPressed: () => Navigator.of(pContext).push(
                              MaterialPageRoute<void>(
                                builder: (_) => FolderScreen(
                                  papers: vPapers,
                                  folderId: folderOfPerson(vPapers.folders, vPerson)!.id,
                                  settings: widget.settings,
                                ),
                              ),
                            ),
                          ),
                        if (_relationOf(vPerson) case final ProfileRelation vRelation
                            when vPerson.displayName.isNotEmpty)
                          IconButton(
                            key: Key('person-promote-${vPerson.id}'),
                            tooltip: vTexts.peoplePromote,
                            icon: const Icon(Icons.group_add_outlined),
                            onPressed: () => _promote(vPerson, vRelation),
                          ),
                        IconButton(
                          key: Key('person-copy-${vPerson.id}'),
                          tooltip: vTexts.peopleCopy,
                          icon: const Icon(Icons.copy),
                          onPressed: () => _copy(vPerson),
                        ),
                        IconButton(
                          key: Key('person-delete-${vPerson.id}'),
                          tooltip: vTexts.peopleDelete,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => widget.settings.removePerson(vPerson.id),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(padding: const EdgeInsets.all(8), child: Text(vTexts.peopleHint)),
            ],
          );
        },
      ),
    );
  }
}

class _PersonDialog extends StatefulWidget {
  const _PersonDialog({required this.person, required this.id});

  final Person? person;
  final String id;

  @override
  State<_PersonDialog> createState() => _PersonDialogState();
}

class _PersonDialogState extends State<_PersonDialog> {
  late PersonRole _role = widget.person?.role ?? PersonRole.parent;
  late final _last = TextEditingController(text: widget.person?.lastName);
  late final _first = TextEditingController(text: widget.person?.firstName);
  late final _birth = TextEditingController(
    text: widget.person?.birthDate == null ? '' : formatFrenchDate(widget.person!.birthDate!),
  );
  late final _place = TextEditingController(text: widget.person?.birthPlace);
  late final _address = TextEditingController(text: widget.person?.address);
  late final _phone = TextEditingController(text: widget.person?.phone);
  late final _mobile = TextEditingController(text: widget.person?.mobile);
  late final _email = TextEditingController(text: widget.person?.email);

  @override
  void dispose() {
    _last.dispose();
    _first.dispose();
    _birth.dispose();
    _place.dispose();
    _address.dispose();
    _phone.dispose();
    _mobile.dispose();
    _email.dispose();
    super.dispose();
  }

  Widget _field(
    String pKey,
    TextEditingController pController,
    String pLabel, {
    int lines = 1,
    String? hint,
  }) => TextField(
    key: Key(pKey),
    controller: pController,
    maxLines: lines,
    decoration: InputDecoration(labelText: pLabel, helperText: hint),
  );

  void _save() {
    Navigator.of(context).pop(
      Person(
        id: widget.id,
        role: _role,
        lastName: _last.text.trim(),
        firstName: _first.text.trim(),
        birthDate: parseFrenchDate(_birth.text),
        birthPlace: _place.text.trim(),
        address: _address.text.trim(),
        phone: _phone.text.trim(),
        mobile: _mobile.text.trim(),
        email: _email.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.peopleAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<PersonRole>(
              key: const Key('person-role'),
              initialValue: _role,
              decoration: InputDecoration(labelText: vTexts.peopleRole),
              items: [
                for (final vRole in PersonRole.values)
                  DropdownMenuItem(value: vRole, child: Text(personRoleLabel(vTexts, vRole))),
              ],
              onChanged: (pRole) => setState(() => _role = pRole ?? _role),
            ),
            _field('person-last', _last, vTexts.peopleLastName),
            _field('person-first', _first, vTexts.peopleFirstName),
            _field(
              'person-birth',
              _birth,
              vTexts.peopleBirthDate,
              hint: vTexts.peopleBirthDateHint,
            ),
            _field('person-place', _place, vTexts.peopleBirthPlace),
            _field('person-address', _address, vTexts.peopleAddress, lines: 2),
            _field('person-phone', _phone, vTexts.peoplePhone),
            _field('person-mobile', _mobile, vTexts.peopleMobile),
            _field('person-email', _email, vTexts.peopleEmail),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.peopleCancel)),
        FilledButton(
          key: const Key('person-save'),
          onPressed: _save,
          child: Text(vTexts.peopleSave),
        ),
      ],
    );
  }
}
