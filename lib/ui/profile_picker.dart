import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/people.dart' show formatFrenchDate, parseFrenchDate;
import '../logic/profiles.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/relative_setup.dart';
import '../state/settings_controller.dart';

/// Ouvre la fiche d'un proche ([profile] nul pour en ajouter un) : enregistrer, ou le retirer, ses
/// échéances et ses dossiers repassant alors à « moi ».
Future<void> editProfile(
  BuildContext pContext, {
  required SettingsController settings,
  required ItemsController items,
  PapersController? papers,
  Profile? profile,
}) async {
  final vForm = await showDialog<_ProfileForm>(
    context: pContext,
    builder: (pDialog) => _ProfileDialog(profile: profile),
  );
  if (vForm == null) {
    return;
  }
  if (vForm.action == 'remove' && profile != null) {
    await items.replaceAll(reassignOwner(items.allItems, profile.id));
    if (papers != null) {
      for (final vFolder in papers.folders.where((pFolder) => pFolder.ownerId == profile.id)) {
        await papers.setFolderOwner(vFolder.id, Profile.meId);
      }
    }
    await settings.removeProfile(profile.id);
    items.view = settings.profileView;
  } else if (vForm.action == 'save' && vForm.hasName) {
    final vId = profile?.id ?? 'p${items.now.microsecondsSinceEpoch}';
    final vSaved = Profile.named(
      id: vId,
      lastName: vForm.lastName,
      firstName: vForm.firstName,
      relation: vForm.relation,
      birthDate: parseFrenchDate(vForm.birth),
    );
    await settings.setProfile(vSaved);
    if (profile == null && papers != null) {
      await setUpRelative(pSettings: settings, pPapers: papers, pProfile: vSaved);
    }
    if (profile == null) {
      final vView = ProfileView.only(vId);
      items.view = vView;
      await settings.setProfileView(vView);
    }
  }
}

/// Rangée de pastilles « Moi / proches / Tous » en haut de l'accueil : elle change le profil dont on
/// voit les échéances, les totaux et les listes. Sans proche, seule une pastille « + » apparaît.
class ProfilePicker extends StatefulWidget {
  const ProfilePicker({
    super.key,
    required this.settings,
    required this.items,
    this.papers,
    this.showAdd = true,
  });

  final SettingsController settings;
  final ItemsController items;

  /// Dossiers de papiers : ceux d'un proche retiré repassent à « moi ».
  final PapersController? papers;

  /// Montre le bouton « Ajouter un proche » ; caché là où la fiche de la personne le propose.
  final bool showAdd;

  @override
  State<ProfilePicker> createState() => _ProfilePickerState();
}

class _ProfilePickerState extends State<ProfilePicker> {
  @override
  void initState() {
    super.initState();
    // Reprend le profil gardé aux réglages, après la construction : le changer pendant qu'un écran se
    // construit réveillerait ses écouteurs en pleine construction.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.items.view = widget.settings.profileView;
      }
    });
  }

  Future<void> _choose(ProfileView pView) async {
    widget.items.view = pView;
    await widget.settings.setProfileView(pView);
  }

  Future<void> _edit(Profile? pProfile) => editProfile(
    context,
    settings: widget.settings,
    items: widget.items,
    papers: widget.papers,
    profile: pProfile,
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return ListenableBuilder(
      listenable: Listenable.merge([widget.settings, widget.items]),
      builder: (pBuilderContext, _) {
        final vProfiles = widget.settings.profiles;
        final vView = widget.items.view;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Wrap(
            spacing: 8,
            children: [
              if (vProfiles.isNotEmpty) ...[
                ChoiceChip(
                  key: const Key('profile-me'),
                  label: Text(vTexts.profileMe),
                  selected: vView.ownerId == Profile.meId,
                  onSelected: (_) => _choose(const ProfileView.only(Profile.meId)),
                ),
                for (final vProfile in vProfiles)
                  GestureDetector(
                    onLongPress: () => _edit(vProfile),
                    child: ChoiceChip(
                      key: Key('profile-${vProfile.id}'),
                      label: Text(vProfile.name),
                      selected: vView.ownerId == vProfile.id,
                      onSelected: (_) => _choose(ProfileView.only(vProfile.id)),
                    ),
                  ),
                ChoiceChip(
                  key: const Key('profile-all'),
                  label: Text(vTexts.profileAll),
                  selected: vView.isAll,
                  onSelected: (_) => _choose(const ProfileView.all()),
                ),
              ],
              if (vProfiles.isEmpty && widget.showAdd)
                ActionChip(
                  key: const Key('profile-add'),
                  avatar: const Icon(Icons.person_add_alt, size: 18),
                  label: Text(vTexts.profileAdd),
                  onPressed: () => _edit(null),
                )
              else if (widget.showAdd)
                IconButton(
                  key: const Key('profile-add'),
                  tooltip: vTexts.profileAdd,
                  icon: const Icon(Icons.person_add_alt),
                  onPressed: () => _edit(null),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Boîte du nom d'un proche : le champ vit avec la boîte, qui rend l'action choisie et le nom.
class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({this.profile});

  final Profile? profile;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileForm {
  const _ProfileForm(this.action, this.lastName, this.firstName, this.relation, this.birth);

  final String action;
  final String lastName;
  final String firstName;
  final ProfileRelation relation;
  final String birth;

  bool get hasName => lastName.trim().isNotEmpty || firstName.trim().isNotEmpty;
}

/// Le lien d'un proche, dit avec les mots des fiches.
String profileRelationLabel(AppLocalizations pTexts, ProfileRelation pRelation) =>
    switch (pRelation) {
      ProfileRelation.spouse => pTexts.peopleRoleSpouse,
      ProfileRelation.child => pTexts.peopleRoleChild,
      ProfileRelation.sibling => pTexts.peopleRoleSibling,
      ProfileRelation.parent => pTexts.peopleRoleParent,
      ProfileRelation.other => pTexts.peopleRoleOther,
    };

class _ProfileDialogState extends State<_ProfileDialog> {
  // Un proche créé avant la saisie en deux champs garde son nom entier dans le prénom : rien ne
  // se perd, et le nom se corrige à la main.
  late final _last = TextEditingController(text: widget.profile?.lastName ?? '');
  late final _first = TextEditingController(
    text: widget.profile == null
        ? ''
        : (widget.profile!.lastName.isEmpty && widget.profile!.firstName.isEmpty
              ? widget.profile!.name
              : widget.profile!.firstName),
  );
  late final _birth = TextEditingController(
    text: widget.profile?.birthDate == null ? '' : formatFrenchDate(widget.profile!.birthDate!),
  );
  late ProfileRelation _relation = widget.profile?.relation ?? ProfileRelation.other;

  @override
  void dispose() {
    _last.dispose();
    _first.dispose();
    _birth.dispose();
    super.dispose();
  }

  _ProfileForm _form(String pAction) =>
      _ProfileForm(pAction, _last.text, _first.text, _relation, _birth.text);

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vProfile = widget.profile;

    return AlertDialog(
      title: Text(vProfile == null ? vTexts.profileAdd : vTexts.profileEdit),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('profile-last'),
              controller: _last,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: vTexts.peopleLastName),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('profile-first'),
              controller: _first,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: vTexts.peopleFirstName),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<ProfileRelation>(
              key: const Key('profile-relation'),
              initialValue: _relation,
              decoration: InputDecoration(labelText: vTexts.peopleRole),
              items: [
                for (final vRelation in ProfileRelation.values)
                  DropdownMenuItem(
                    value: vRelation,
                    child: Text(profileRelationLabel(vTexts, vRelation)),
                  ),
              ],
              onChanged: (pRelation) => setState(() => _relation = pRelation ?? _relation),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('profile-birth'),
              controller: _birth,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                labelText: vTexts.profileBirth,
                helperText: vTexts.profileBirthHint,
              ),
            ),
            if (vProfile != null) ...[const SizedBox(height: 8), Text(vTexts.profileRemoveHint)],
          ],
        ),
      ),
      actions: [
        if (vProfile != null)
          TextButton(
            key: const Key('profile-remove'),
            onPressed: () => Navigator.of(pContext).pop(_form('remove')),
            child: Text(vTexts.profileRemove),
          ),
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('profile-save'),
          onPressed: () => Navigator.of(pContext).pop(_form('save')),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
