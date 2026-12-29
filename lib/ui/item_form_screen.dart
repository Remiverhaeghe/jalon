import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/contract_reader.dart';
import '../logic/invoice_fill.dart';
import '../logic/invoice_reader.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../logic/quick_line.dart';
import '../logic/templates.dart';
import '../storage/proof_store.dart';
import '../state/items_controller.dart';
import 'due_text.dart';

/// Formulaire d'un élément : création, ou modification quand [existing] est donné. Les champs
/// suivent la famille : abonnement, entretien ou garantie.
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({
    super.key,
    required this.items,
    required this.family,
    this.existing,
    this.initialText,
  });

  final ItemsController items;
  final DueFamily family;
  final JalonItem? existing;

  /// Texte d'un courrier ou d'une facture reçu par le partage d'une autre appli : il remplit le
  /// formulaire à l'ouverture, comme la lecture d'une photo.
  final String? initialText;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _notice;
  late final TextEditingController _note;
  late final TextEditingController _group;
  late final TextEditingController _reference;
  late final TextEditingController _quick;
  late final TextEditingController _contact;
  late final TextEditingController _supplies;
  late final TextEditingController _everyMonths;
  late final TextEditingController _everyKm;
  late final TextEditingController _lastKm;
  late final TextEditingController _warrantyMonths;
  late final TextEditingController _lifeYears;
  late final TextEditingController _remind;
  late BillingPeriod _period;
  int? _hour;
  late DateTime _date;

  DueFamily get _family => widget.family;

  @override
  void initState() {
    super.initState();
    final vOld = widget.existing;
    final vNow = widget.items.now;
    final vToday = DateTime(vNow.year, vNow.month, vNow.day);
    _name = TextEditingController(text: vOld?.name ?? '');
    _amount = TextEditingController(
      text: vOld?.amountCents == null ? '' : _plainAmount(vOld!.amountCents!),
    );
    _notice = TextEditingController(text: vOld?.noticeDays?.toString() ?? '');
    _note = TextEditingController(text: vOld?.note ?? '');
    _group = TextEditingController(text: vOld?.group ?? '');
    _reference = TextEditingController(text: vOld?.reference ?? '');
    _quick = TextEditingController();
    if (widget.initialText case final String vShared when widget.existing == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _applyInvoiceText(AppLocalizations.of(context), ScaffoldMessenger.of(context), vShared);
        }
      });
    }
    _contact = TextEditingController(text: vOld?.contact ?? '');
    _supplies = TextEditingController(text: vOld?.supplies ?? '');
    _everyMonths = TextEditingController(text: vOld?.everyMonths?.toString() ?? '');
    _everyKm = TextEditingController(text: vOld?.everyKm?.toString() ?? '');
    _lastKm = TextEditingController();
    _warrantyMonths = TextEditingController(text: vOld?.warrantyMonths?.toString() ?? '');
    _lifeYears = TextEditingController(text: vOld?.lifeYears?.toString() ?? '');
    _remind = TextEditingController(
      text: (vOld?.remindDays ?? JalonItem.remindDaysFor(_family)).join(', '),
    );
    _period = vOld?.period ?? BillingPeriod.monthly;
    _hour = vOld?.remindHour;
    _date = switch (_family) {
      DueFamily.subscription => vOld?.renewal ?? vToday.add(const Duration(days: 30)),
      DueFamily.upkeep => vToday,
      DueFamily.warranty => vOld?.purchased ?? vToday,
    };
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _notice.dispose();
    _note.dispose();
    _reference.dispose();
    _quick.dispose();
    _contact.dispose();
    _supplies.dispose();
    _group.dispose();
    _everyMonths.dispose();
    _everyKm.dispose();
    _lastKm.dispose();
    _warrantyMonths.dispose();
    _lifeYears.dispose();
    _remind.dispose();
    super.dispose();
  }

  /// Montant remis dans le champ : « 38,40 » sans symbole ni séparateur de milliers.
  static String _plainAmount(int pCents) {
    final vText = '${pCents ~/ 100},${(pCents % 100).toString().padLeft(2, '0')}';

    return vText.endsWith(',00') ? vText.substring(0, vText.length - 3) : vText;
  }

  /// Remplit le formulaire avec les valeurs d'un modèle, que l'utilisateur ajuste ensuite.
  void _applyTemplate(AppLocalizations pTexts, ItemTemplate pTemplate) {
    setState(() {
      _name.text = templateName(pTexts, pTemplate.id);
      _period = pTemplate.period ?? _period;
      _notice.text = pTemplate.noticeDays?.toString() ?? _notice.text;
      _everyMonths.text = pTemplate.everyMonths?.toString() ?? _everyMonths.text;
      _everyKm.text = pTemplate.everyKm?.toString() ?? _everyKm.text;
      _warrantyMonths.text = pTemplate.warrantyMonths?.toString() ?? _warrantyMonths.text;
      if (pTemplate.remindDays case final List<int> vRemind) {
        _remind.text = vRemind.join(', ');
      }
    });
  }

  /// Remplit nom, montant, rythme et jour d'après la ligne de saisie rapide ; ce que la ligne ne dit
  /// pas reste tel quel.
  void _applyQuick() {
    final vEntry = parseQuickLine(_quick.text, widget.items.now);
    setState(() {
      if (vEntry.name.isNotEmpty) {
        _name.text = vEntry.name;
      }
      if (vEntry.amountCents case final int vCents) {
        _amount.text = _plainAmount(vCents);
      }
      _period = vEntry.period ?? _period;
      _date = vEntry.renewal ?? _date;
    });
  }

  /// Prend ou choisit la photo d'une facture et remplit le formulaire avec ce qui a été lu ; rien
  /// n'est enregistré avant que l'utilisateur valide.
  Future<void> _fillFromInvoice(AppLocalizations pTexts, ProofStore pStore) async {
    final vMessenger = ScaffoldMessenger.of(context);
    final vSource = await showModalBottomSheet<ProofSource>(
      context: context,
      builder: (pSheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('fill-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(pTexts.proofCamera),
              onTap: () => Navigator.of(pSheetContext).pop(ProofSource.camera),
            ),
            ListTile(
              key: const Key('fill-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(pTexts.proofGallery),
              onTap: () => Navigator.of(pSheetContext).pop(ProofSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (vSource == null) {
      return;
    }
    _applyInvoiceText(pTexts, vMessenger, await pStore.readPhoto(vSource));
  }

  /// Remplit le formulaire d'après le texte lu d'une facture ou d'un courrier ; rien n'est
  /// enregistré avant que l'utilisateur valide.
  void _applyInvoiceText(
    AppLocalizations pTexts,
    ScaffoldMessengerState pMessenger,
    String? vText,
  ) {
    final vMessenger = pMessenger;
    final vFill = vText == null
        ? const InvoiceFill()
        : invoiceFill(_family, readInvoice(vText, widget.items.now));
    // Un courrier d'abonnement peut aussi dire le préavis ou le rythme de paiement
    final vGuess = vText != null && _family == DueFamily.subscription
        ? readContract(vText)
        : const ContractGuess();
    if (!mounted) {
      return;
    }
    if (vFill.isEmpty && vGuess.isEmpty) {
      vMessenger.showSnackBar(SnackBar(content: Text(pTexts.invoiceNothing)));

      return;
    }
    setState(() {
      if (vFill.name case final String vName when _name.text.trim().isEmpty) {
        _name.text = vName;
      }
      if (vFill.amountCents case final int vCents) {
        _amount.text = _plainAmount(vCents);
      }
      _date = vFill.date ?? _date;
      if (vFill.noteLine case final String vLine when !_note.text.contains(vLine)) {
        _note.text = _note.text.trim().isEmpty ? vLine : '${_note.text.trim()}\n$vLine';
      }
      _applyGuess(pTexts, vGuess);
    });
    vMessenger.showSnackBar(SnackBar(content: Text(pTexts.invoiceFilled)));
  }

  /// Choisit un contrat PDF et remplit le préavis, le rythme et la note d'après son texte ; rien
  /// n'est enregistré avant que l'utilisateur valide.
  Future<void> _fillFromContract(AppLocalizations pTexts, ProofStore pStore) async {
    final vMessenger = ScaffoldMessenger.of(context);
    final vText = await pStore.readPhoto(ProofSource.pdf);
    if (!mounted) {
      return;
    }
    final vGuess = vText == null ? const ContractGuess() : readContract(vText);
    if (vGuess.isEmpty) {
      vMessenger.showSnackBar(SnackBar(content: Text(pTexts.contractNothing)));

      return;
    }
    setState(() => _applyGuess(pTexts, vGuess));
    vMessenger.showSnackBar(SnackBar(content: Text(pTexts.contractFilled)));
  }

  /// Reporte dans le formulaire ce qu'un texte dit du préavis, du rythme et de l'engagement.
  void _applyGuess(AppLocalizations pTexts, ContractGuess pGuess) {
    final vParts = [
      if (pGuess.commitmentMonths case final int vMonths) pTexts.contractNoteCommitment(vMonths),
      if (pGuess.autoRenew case final bool vAuto)
        vAuto ? pTexts.contractNoteAuto : pTexts.contractNoteNoAuto,
    ];
    if (pGuess.noticeDays case final int vDays) {
      _notice.text = vDays.toString();
    }
    for (final vPeriod in BillingPeriod.values) {
      if (vPeriod.months == pGuess.periodMonths) {
        _period = vPeriod;
      }
    }
    final vLine = vParts.join(' · ');
    if (vLine.isNotEmpty && !_note.text.contains(vLine)) {
      _note.text = _note.text.trim().isEmpty ? vLine : '${_note.text.trim()}\n$vLine';
    }
  }

  Future<void> _pickDate() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (vPicked != null) {
      setState(() => _date = vPicked);
    }
  }

  static int? _intOrNull(String pText) {
    final vText = pText.trim();

    return vText.isEmpty ? null : int.tryParse(vText);
  }

  JalonItem _build() {
    final vOld = widget.existing;
    final vId = vOld?.id ?? widget.items.newId();
    final vName = _name.text.trim();
    final vNote = _note.text.trim();
    final vGroup = _group.text.trim();
    final vReference = _reference.text.trim();
    final vContact = _contact.text.trim();
    final vStopped = vOld?.stopped ?? false;
    final vRemind = parseRemindDays(_remind.text) ?? JalonItem.remindDaysFor(_family);

    final vBuilt = switch (_family) {
      DueFamily.subscription => JalonItem(
        id: vId,
        family: _family,
        name: vName,
        note: vNote,
        group: vGroup,
        reference: vReference,
        contact: vContact,
        ownerId: vOld?.ownerId ?? '',
        stopped: vStopped,
        remindDays: vRemind,
        remindHour: _hour,
        amountCents: parseCents(_amount.text),
        period: _period,
        renewal: _date,
        noticeDays: _intOrNull(_notice.text),
        pausedUntil: vOld?.pausedUntil,
      ),
      DueFamily.upkeep => JalonItem(
        id: vId,
        family: _family,
        name: vName,
        note: vNote,
        group: vGroup,
        reference: vReference,
        contact: vContact,
        supplies: _supplies.text.trim(),
        ownerId: vOld?.ownerId ?? '',
        stopped: vStopped,
        remindDays: vRemind,
        remindHour: _hour,
        everyMonths: _intOrNull(_everyMonths.text),
        everyKm: _intOrNull(_everyKm.text),
        history: vOld?.history ?? [DoneEntry(date: _date, km: _intOrNull(_lastKm.text))],
      ),
      DueFamily.warranty => JalonItem(
        id: vId,
        family: _family,
        name: vName,
        note: vNote,
        group: vGroup,
        reference: vReference,
        contact: vContact,
        ownerId: vOld?.ownerId ?? '',
        stopped: vStopped,
        remindDays: vRemind,
        remindHour: _hour,
        purchased: _date,
        warrantyMonths: _intOrNull(_warrantyMonths.text),
        lifeYears: _intOrNull(_lifeYears.text),
        amountCents: parseCents(_amount.text),
      ),
    };

    return vOld?.snoozedUntil == null ? vBuilt : vBuilt.copyWith(snoozedUntil: vOld!.snoozedUntil);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final vNavigator = Navigator.of(context);
    await widget.items.save(_build());
    vNavigator.pop();
  }

  String _title(AppLocalizations pTexts) {
    final vNew = widget.existing == null;

    return switch (_family) {
      DueFamily.subscription => vNew ? pTexts.formNewTitle : pTexts.formEditTitle,
      DueFamily.upkeep => vNew ? pTexts.formNewUpkeepTitle : pTexts.formEditUpkeepTitle,
      DueFamily.warranty => vNew ? pTexts.formNewWarrantyTitle : pTexts.formEditWarrantyTitle,
    };
  }

  /// Entier positif obligatoire entre 1 et [pMax].
  FormFieldValidator<String> _required(String pError, int pMax) => (pValue) {
    final vNumber = _intOrNull(pValue ?? '');

    return vNumber == null || vNumber < 1 || vNumber > pMax ? pError : null;
  };

  /// Entier positif facultatif.
  FormFieldValidator<String> _optional(String pError, int pMax) => (pValue) {
    final vText = (pValue ?? '').trim();
    if (vText.isEmpty) {
      return null;
    }
    final vNumber = int.tryParse(vText);

    return vNumber == null || vNumber < 0 || vNumber > pMax ? pError : null;
  };

  List<Widget> _fields(AppLocalizations pTexts, String pLocale) {
    final vFormat = DateFormat.yMMMMd(pLocale);
    final vCreating = widget.existing == null;

    Widget gap() => const SizedBox(height: 16);

    Widget dateRow(String pLabel) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(pLabel),
      subtitle: Text(vFormat.format(_date)),
      trailing: TextButton(onPressed: _pickDate, child: Text(pTexts.pickDate)),
    );

    return switch (_family) {
      DueFamily.subscription => [
        TextFormField(
          controller: _amount,
          decoration: InputDecoration(labelText: pTexts.fieldAmount),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (pValue) => parseCents(pValue ?? '') == null ? pTexts.errorAmount : null,
        ),
        gap(),
        DropdownButtonFormField<BillingPeriod>(
          key: ValueKey(_period),
          initialValue: _period,
          decoration: InputDecoration(labelText: pTexts.fieldPeriod),
          items: [
            for (final vPeriod in BillingPeriod.values)
              DropdownMenuItem(value: vPeriod, child: Text(periodLabel(pTexts, vPeriod))),
          ],
          onChanged: (pValue) => setState(() => _period = pValue ?? _period),
        ),
        gap(),
        dateRow(pTexts.fieldRenewal),
        TextFormField(
          controller: _notice,
          decoration: InputDecoration(labelText: pTexts.fieldNotice),
          keyboardType: TextInputType.number,
          validator: _optional(pTexts.errorNotice, 365),
        ),
      ],
      DueFamily.upkeep => [
        TextFormField(
          controller: _everyMonths,
          decoration: InputDecoration(labelText: pTexts.fieldEveryMonths),
          keyboardType: TextInputType.number,
          validator: _required(pTexts.errorMonths, 240),
        ),
        gap(),
        TextFormField(
          controller: _everyKm,
          decoration: InputDecoration(labelText: pTexts.fieldEveryKm),
          keyboardType: TextInputType.number,
          validator: _optional(pTexts.errorKm, 1000000),
        ),
        if (vCreating) ...[
          gap(),
          dateRow(pTexts.fieldLastDone),
          TextFormField(
            controller: _lastKm,
            decoration: InputDecoration(labelText: pTexts.fieldLastKm),
            keyboardType: TextInputType.number,
            validator: _optional(pTexts.errorKm, 10000000),
          ),
        ],
      ],
      DueFamily.warranty => [
        dateRow(pTexts.fieldPurchased),
        TextFormField(
          controller: _warrantyMonths,
          decoration: InputDecoration(labelText: pTexts.fieldWarrantyMonths),
          keyboardType: TextInputType.number,
          validator: _required(pTexts.errorMonths, 240),
        ),
        Wrap(
          spacing: 8,
          children: [
            ActionChip(
              key: const Key('warranty-biennial'),
              label: Text(pTexts.warrantyBiennial),
              onPressed: () => setState(() => _warrantyMonths.text = '24'),
            ),
            ActionChip(
              key: const Key('warranty-decennial'),
              label: Text(pTexts.warrantyDecennial),
              onPressed: () => setState(() => _warrantyMonths.text = '120'),
            ),
          ],
        ),
        gap(),
        TextFormField(
          key: const Key('field-life-years'),
          controller: _lifeYears,
          decoration: InputDecoration(labelText: pTexts.fieldLifeYears),
          keyboardType: TextInputType.number,
          validator: _optional(pTexts.errorYears, 100),
        ),
        gap(),
        TextFormField(
          key: const Key('field-price'),
          controller: _amount,
          decoration: InputDecoration(labelText: pTexts.fieldPrice),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (pValue) => (pValue ?? '').trim().isNotEmpty && parseCents(pValue!) == null
              ? pTexts.errorAmount
              : null,
        ),
      ],
    };
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(_title(vTexts)),
        actions: [
          if (widget.items.proofs case final ProofStore vStore when widget.existing == null)
            IconButton(
              key: const Key('invoice-fill'),
              tooltip: vTexts.invoiceFillTooltip,
              icon: const Icon(Icons.document_scanner_outlined),
              onPressed: () => _fillFromInvoice(vTexts, vStore),
            ),
          if (widget.items.proofs case final ProofStore vStore
              when widget.existing == null && _family == DueFamily.subscription)
            IconButton(
              key: const Key('contract-fill'),
              tooltip: vTexts.contractFillTooltip,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: () => _fillFromContract(vTexts, vStore),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.existing == null && _family == DueFamily.subscription) ...[
                TextField(
                  key: const Key('quick-line'),
                  controller: _quick,
                  decoration: InputDecoration(
                    labelText: vTexts.quickLineLabel,
                    hintText: vTexts.quickLineHint,
                    suffixIcon: IconButton(
                      key: const Key('quick-apply'),
                      tooltip: vTexts.quickLineApply,
                      icon: const Icon(Icons.auto_fix_high_outlined),
                      onPressed: _applyQuick,
                    ),
                  ),
                  onSubmitted: (_) => _applyQuick(),
                ),
                const SizedBox(height: 16),
              ],
              if (widget.existing == null) ...[
                Text(vTexts.templatesTitle, style: Theme.of(pContext).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final vTemplate in templatesFor(_family))
                      ActionChip(
                        label: Text(templateName(vTexts, vTemplate.id)),
                        onPressed: () => _applyTemplate(vTexts, vTemplate),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: vTexts.fieldName),
                textCapitalization: TextCapitalization.sentences,
                validator: (pValue) => (pValue ?? '').trim().isEmpty ? vTexts.errorName : null,
              ),
              const SizedBox(height: 16),
              ..._fields(vTexts, vLocale),
              const SizedBox(height: 16),
              TextFormField(
                controller: _remind,
                decoration: InputDecoration(labelText: vTexts.fieldRemind),
                validator: (pValue) =>
                    parseRemindDays(pValue ?? '') == null ? vTexts.errorRemind : null,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(vTexts.itemHourTitle),
                  ChoiceChip(
                    key: const Key('item-hour-default'),
                    label: Text(vTexts.itemHourDefault),
                    selected: _hour == null,
                    onSelected: (_) => setState(() => _hour = null),
                  ),
                  for (final vHour in const [8, 12, 18])
                    ChoiceChip(
                      key: Key('item-hour-$vHour'),
                      label: Text(vTexts.reminderHourOption(vHour)),
                      selected: _hour == vHour,
                      onSelected: (_) => setState(() => _hour = vHour),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('field-group'),
                controller: _group,
                decoration: InputDecoration(
                  labelText: vTexts.fieldGroup,
                  helperText: vTexts.fieldGroupHint,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('field-reference'),
                controller: _reference,
                decoration: InputDecoration(labelText: vTexts.fieldReference),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('field-contact'),
                controller: _contact,
                decoration: InputDecoration(labelText: vTexts.fieldContact),
              ),
              const SizedBox(height: 16),
              if (_family == DueFamily.upkeep) ...[
                TextFormField(
                  key: const Key('field-supplies'),
                  controller: _supplies,
                  decoration: InputDecoration(
                    labelText: vTexts.fieldSupplies,
                    helperText: vTexts.fieldSuppliesHint,
                  ),
                  minLines: 2,
                  maxLines: 5,
                ),
                const SizedBox(height: 16),
              ],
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
