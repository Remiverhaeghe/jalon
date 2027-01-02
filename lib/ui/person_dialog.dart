import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/people.dart';
import 'people_screen.dart' show personRoleLabel;

/// La fiche d'une personne à saisir ou à corriger : lien, nom, prénom, naissance, adresse,
/// téléphones et e-mail. Rend la fiche enregistrée, ou rien si on annule.
class PersonDialog extends StatefulWidget {
  const PersonDialog({super.key, required this.person, required this.id});

  final Person? person;
  final String id;

  @override
  State<PersonDialog> createState() => PersonDialogState();
}

class PersonDialogState extends State<PersonDialog> {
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
