import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../state/items_controller.dart';
import 'due_text.dart';

/// Formulaire d'un abonnement : création, ou modification quand [existing] est donné.
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, required this.items, this.existing});

  final ItemsController items;
  final JalonItem? existing;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _notice;
  late final TextEditingController _note;
  late BillingPeriod _period;
  late DateTime _renewal;

  @override
  void initState() {
    super.initState();
    final vOld = widget.existing;
    final vToday = widget.items.now;
    _name = TextEditingController(text: vOld?.name ?? '');
    _amount = TextEditingController(
      text: vOld?.amountCents == null ? '' : _plainAmount(vOld!.amountCents!),
    );
    _notice = TextEditingController(text: vOld?.noticeDays?.toString() ?? '');
    _note = TextEditingController(text: vOld?.note ?? '');
    _period = vOld?.period ?? BillingPeriod.monthly;
    _renewal =
        vOld?.renewal ?? DateTime(vToday.year, vToday.month, vToday.day).add(const Duration(days: 30));
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _notice.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Montant remis dans le champ : « 38,40 » sans symbole ni séparateur de milliers.
  static String _plainAmount(int pCents) {
    final vText = '${pCents ~/ 100},${(pCents % 100).toString().padLeft(2, '0')}';

    return vText.endsWith(',00') ? vText.substring(0, vText.length - 3) : vText;
  }

  Future<void> _pickDate() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _renewal,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (vPicked != null) {
      setState(() => _renewal = vPicked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final vOld = widget.existing;
    final vNoticeText = _notice.text.trim();
    final vItem = JalonItem(
      id: vOld?.id ?? widget.items.newId(),
      family: DueFamily.subscription,
      name: _name.text.trim(),
      note: _note.text.trim(),
      stopped: vOld?.stopped ?? false,
      remindDays: vOld?.remindDays ?? JalonItem.defaultRemindDays,
      amountCents: parseCents(_amount.text),
      period: _period,
      renewal: _renewal,
      noticeDays: vNoticeText.isEmpty ? null : int.parse(vNoticeText),
    );
    final vNavigator = Navigator.of(context);
    await widget.items.save(vItem);
    vNavigator.pop();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? vTexts.formNewTitle : vTexts.formEditTitle),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: vTexts.fieldName),
                textCapitalization: TextCapitalization.sentences,
                validator: (pValue) =>
                    (pValue ?? '').trim().isEmpty ? vTexts.errorName : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amount,
                decoration: InputDecoration(labelText: vTexts.fieldAmount),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (pValue) => parseCents(pValue ?? '') == null ? vTexts.errorAmount : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<BillingPeriod>(
                initialValue: _period,
                decoration: InputDecoration(labelText: vTexts.fieldPeriod),
                items: [
                  for (final vPeriod in BillingPeriod.values)
                    DropdownMenuItem(value: vPeriod, child: Text(periodLabel(vTexts, vPeriod))),
                ],
                onChanged: (pValue) => setState(() => _period = pValue ?? _period),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(vTexts.fieldRenewal),
                subtitle: Text(DateFormat.yMMMMd(vLocale).format(_renewal)),
                trailing: TextButton(onPressed: _pickDate, child: Text(vTexts.pickDate)),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notice,
                decoration: InputDecoration(labelText: vTexts.fieldNotice),
                keyboardType: TextInputType.number,
                validator: (pValue) {
                  final vText = (pValue ?? '').trim();
                  if (vText.isEmpty) {
                    return null;
                  }
                  final vDays = int.tryParse(vText);

                  return vDays == null || vDays < 0 || vDays > 365 ? vTexts.errorNotice : null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _note,
                decoration: InputDecoration(labelText: vTexts.fieldNote),
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: _submit, child: Text(vTexts.save)),
            ],
          ),
        ),
      ),
    );
  }
}
