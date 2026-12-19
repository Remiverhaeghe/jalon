import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/profiles.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';

/// Rangée de pastilles « Moi / proches / Tous » en haut de l'accueil : elle change le profil dont on
/// voit les échéances, les totaux et les listes. Sans proche, seule une pastille « + » apparaît.
class ProfilePicker extends StatefulWidget {
  const ProfilePicker({super.key, required this.settings, required this.items, this.papers});

  final SettingsController settings;
  final ItemsController items;

  /// Dossiers de papiers : ceux d'un proche retiré repassent à « moi ».
  final PapersController? papers;

  @override
  State<ProfilePicker> createState() => _ProfilePickerState();
}

class _ProfilePickerState extends State<ProfilePicker> {
  @override
  void initState() {
    super.initState();
    // Reprend le profil gardé aux réglages
    widget.items.view = widget.settings.profileView;
  }

  Future<void> _choose(ProfileView pView) async {
    widget.items.view = pView;
    await widget.settings.setProfileView(pView);
  }

  Future<void> _edit(Profile? pProfile) async {
    final vTexts = AppLocalizations.of(context);
    final vName = TextEditingController(text: pProfile?.name ?? '');
    final vAction = await showDialog<String>(
      context: context,
      builder: (pDialog) => AlertDialog(
        title: Text(pProfile == null ? vTexts.profileAdd : vTexts.profileEdit),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('profile-name'),
              controller: vName,
              autofocus: true,
              decoration: InputDecoration(labelText: vTexts.profileName),
            ),
            if (pProfile != null) ...[
              const SizedBox(height: 8),
              Text(vTexts.profileRemoveHint),
            ],
          ],
        ),
        actions: [
          if (pProfile != null)
            TextButton(
              key: const Key('profile-remove'),
              onPressed: () => Navigator.of(pDialog).pop('remove'),
              child: Text(vTexts.profileRemove),
            ),
          TextButton(onPressed: () => Navigator.of(pDialog).pop(), child: Text(vTexts.cancel)),
          FilledButton(
            key: const Key('profile-save'),
            onPressed: () => Navigator.of(pDialog).pop('save'),
            child: Text(vTexts.save),
          ),
        ],
      ),
    );
    final vNewName = vName.text.trim();
    vName.dispose();
    if (vAction == 'remove' && pProfile != null) {
      await widget.items.replaceAll(reassignOwner(widget.items.allItems, pProfile.id));
      final vPapers = widget.papers;
      if (vPapers != null) {
        for (final vFolder in vPapers.folders.where((pFolder) => pFolder.ownerId == pProfile.id)) {
          await vPapers.setFolderOwner(vFolder.id, Profile.meId);
        }
      }
      await widget.settings.removeProfile(pProfile.id);
      widget.items.view = widget.settings.profileView;
    } else if (vAction == 'save' && vNewName.isNotEmpty) {
      final vId = pProfile?.id ?? 'p${widget.items.now.microsecondsSinceEpoch}';
      await widget.settings.setProfile(Profile(id: vId, name: vNewName));
      if (pProfile == null) {
        await _choose(ProfileView.only(vId));
      }
    }
  }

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
              if (vProfiles.isEmpty)
                ActionChip(
                  key: const Key('profile-add'),
                  avatar: const Icon(Icons.person_add_alt, size: 18),
                  label: Text(vTexts.profileAdd),
                  onPressed: () => _edit(null),
                )
              else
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
