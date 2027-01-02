import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/owner_match.dart';
import '../logic/people.dart';
import '../state/settings_controller.dart';
import 'borne_mark.dart';
import 'people_screen.dart' show personRoleLabel;
import 'person_dialog.dart';

/// Appelle le numéro [pPhone] avec l'appli du téléphone ; faux quand rien ne s'ouvre. Rien ne passe
/// par Internet : l'appli donne seulement le numéro au téléphone.
Future<bool> dialNumber(String pPhone) async {
  try {
    return await launchUrl(Uri(scheme: 'tel', path: pPhone.replaceAll(' ', '')));
  } on Object {
    return false;
  }
}

IconData _roleIcon(PersonRole pRole) => switch (pRole) {
  PersonRole.banker => Icons.account_balance_outlined,
  PersonRole.tenant => Icons.key_outlined,
  PersonRole.landlord => Icons.home_work_outlined,
  _ => Icons.badge_outlined,
};

/// Les contacts qui ne sont pas du foyer : banque, locataires, bailleur, notaire, médecin. Ils ne
/// servent jamais à classer un papier ; on les cherche, on les appelle, on corrige leur fiche.
class ContactsScreen extends StatefulWidget {
  const ContactsScreen({
    super.key,
    required this.settings,
    this.newId,
    this.dialer = dialNumber,
  });

  final SettingsController settings;
  final String Function()? newId;
  final Future<bool> Function(String pPhone) dialer;

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  String _query = '';

  Future<void> _edit(Person? pPerson) async {
    final vPerson = await showDialog<Person>(
      context: context,
      builder: (_) => PersonDialog(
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

  Future<void> _call(Person pPerson) async {
    final vMessenger = ScaffoldMessenger.of(context);
    final vFailed = AppLocalizations.of(context).contactsCallFailed;
    final vPhone = pPerson.mobile.isNotEmpty ? pPerson.mobile : pPerson.phone;
    if (!await widget.dialer(vPhone)) {
      vMessenger.showSnackBar(SnackBar(content: Text(vFailed)));
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.contactsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('contact-add'),
        onPressed: () => _edit(null),
        icon: const Icon(Icons.person_add_alt),
        label: Text(vTexts.contactsAdd),
      ),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (pBuilder, _) {
          final vWords = nameWords(_query);
          final vContacts = [
            for (final vPerson in sortedPeople(widget.settings.people))
              if (isContactRole(vPerson.role) &&
                  nameWords(
                    '${vPerson.displayName} ${personRoleLabel(vTexts, vPerson.role)}',
                  ).containsAll(vWords))
                vPerson,
          ];

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
            children: [
              TextField(
                key: const Key('contacts-search'),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: vTexts.contactsSearch,
                ),
                onChanged: (pValue) => setState(() => _query = pValue),
              ),
              if (vContacts.isEmpty)
                EmptyNote(
                  text: vTexts.contactsEmpty,
                  icon: Icons.contacts_outlined,
                  family: DueFamily.subscription,
                ),
              for (final vPerson in vContacts)
                Card(
                  child: ListTile(
                    key: Key('contact-${vPerson.id}'),
                    leading: Icon(_roleIcon(vPerson.role)),
                    title: Text(vPerson.displayName.isEmpty ? '—' : vPerson.displayName),
                    subtitle: Text(
                      [
                        personRoleLabel(vTexts, vPerson.role),
                        if (vPerson.mobile.isNotEmpty) vPerson.mobile else vPerson.phone,
                      ].where((pPart) => pPart.isNotEmpty).join(' · '),
                    ),
                    onTap: () => _edit(vPerson),
                    trailing: Wrap(
                      children: [
                        if (vPerson.mobile.isNotEmpty || vPerson.phone.isNotEmpty)
                          IconButton(
                            key: Key('contact-call-${vPerson.id}'),
                            tooltip: vTexts.contactsCall,
                            icon: const Icon(Icons.call_outlined),
                            onPressed: () => _call(vPerson),
                          ),
                        IconButton(
                          key: Key('contact-delete-${vPerson.id}'),
                          tooltip: vTexts.peopleDelete,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => widget.settings.removePerson(vPerson.id),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
