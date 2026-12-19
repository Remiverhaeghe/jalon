import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/rental.dart';
import '../logic/rental_copro.dart';
import '../state/settings_controller.dart';
import 'rental_dialogs.dart' show plainEuros;

/// Copropriété d'un logement : appels de fonds du syndic (un appel payé devient une charge de
/// copropriété de l'année) et assemblées générales.
class RentalCoproSection extends StatelessWidget {
  const RentalCoproSection({
    super.key,
    required this.settings,
    required this.unit,
    required this.now,
  });

  final SettingsController settings;
  final RentalUnit unit;
  final DateTime now;

  RentalData get _data => settings.rental;

  DateTime get _today => DateTime(now.year, now.month, now.day);

  String _newId() => now.microsecondsSinceEpoch.toString();

  Future<void> _editCall(BuildContext pContext, CoproCall pCall) async {
    final vResult = await showDialog<CoproCall>(
      context: pContext,
      builder: (_) => _CallDialog(call: pCall),
    );
    if (vResult != null) {
      await settings.setRental(_data.withCoproCall(vResult));
    }
  }

  Future<void> _editMeeting(BuildContext pContext, CoproMeeting pMeeting) async {
    final vResult = await showDialog<CoproMeeting>(
      context: pContext,
      builder: (_) => _MeetingDialog(meeting: pMeeting),
    );
    if (vResult != null) {
      await settings.setRental(_data.withCoproMeeting(vResult));
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vDay = DateFormat.yMd(Localizations.localeOf(pContext).languageCode);
    final vCalls = _data.coproCallsOf(unit.id);
    final vMeetings = _data.coproMeetingsOf(unit.id);
    final vNext = nextMeeting(vMeetings, now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final vCall in vCalls)
          ListTile(
            key: Key('copro-call-${vCall.id}'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(
              vCall.isPaid ? Icons.check_circle_outline : Icons.request_quote_outlined,
              color: vCall.isLate(now) ? Theme.of(pContext).colorScheme.error : null,
            ),
            title: Text(
              vTexts.coproCallRow(
                vCall.label.isEmpty ? vTexts.coproCall : vCall.label,
                formatMoney(vCall.amountCents),
              ),
            ),
            subtitle: Text(
              vCall.isPaid
                  ? vTexts.coproCallPaid(vDay.format(vCall.paidOn!))
                  : vCall.isLate(now)
                  ? vTexts.coproCallLate(vDay.format(vCall.dueOn))
                  : vTexts.coproCallDue(vDay.format(vCall.dueOn)),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: Key('copro-pay-${vCall.id}'),
                  tooltip: vCall.isPaid ? vTexts.coproUnpay : vTexts.coproPay,
                  icon: Icon(vCall.isPaid ? Icons.undo : Icons.done),
                  onPressed: () => settings.setRental(
                    _data.withCoproCall(
                      vCall.isPaid
                          ? vCall.copyWith(clearPaid: true)
                          : vCall.copyWith(paidOn: _today),
                    ),
                  ),
                ),
                IconButton(
                  key: Key('copro-remove-${vCall.id}'),
                  tooltip: vTexts.coproRemove,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => settings.setRental(_data.withoutCoproCall(vCall.id)),
                ),
              ],
            ),
            onTap: () => _editCall(pContext, vCall),
          ),
        TextButton.icon(
          key: Key('copro-add-call-${unit.id}'),
          onPressed: () => _editCall(
            pContext,
            CoproCall(id: _newId(), unitId: unit.id, dueOn: _today, amountCents: 0),
          ),
          icon: const Icon(Icons.request_quote_outlined),
          label: Text(vTexts.coproAddCall),
        ),
        if (vNext != null)
          Padding(
            key: Key('copro-next-${unit.id}'),
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(vTexts.coproNextMeeting(vDay.format(vNext.date))),
          ),
        for (final vOne in vMeetings)
          ListTile(
            key: Key('copro-meeting-${vOne.id}'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: const Icon(Icons.groups_outlined),
            title: Text(vTexts.coproMeetingRow(vDay.format(vOne.date))),
            subtitle: vOne.note.isEmpty ? null : Text(vOne.note),
            trailing: IconButton(
              key: Key('copro-meeting-remove-${vOne.id}'),
              tooltip: vTexts.coproRemove,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => settings.setRental(_data.withoutCoproMeeting(vOne.id)),
            ),
            onTap: () => _editMeeting(pContext, vOne),
          ),
        TextButton.icon(
          key: Key('copro-add-meeting-${unit.id}'),
          onPressed: () =>
              _editMeeting(pContext, CoproMeeting(id: _newId(), unitId: unit.id, date: _today)),
          icon: const Icon(Icons.groups_outlined),
          label: Text(vTexts.coproAddMeeting),
        ),
      ],
    );
  }
}

class _CallDialog extends StatefulWidget {
  const _CallDialog({required this.call});

  final CoproCall call;

  @override
  State<_CallDialog> createState() => _CallDialogState();
}

class _CallDialogState extends State<_CallDialog> {
  late final _label = TextEditingController(text: widget.call.label);
  late final _amount = TextEditingController(
    text: widget.call.amountCents == 0 ? '' : plainEuros(widget.call.amountCents),
  );
  late var _due = widget.call.dueOn;

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (vPicked != null) {
      setState(() => _due = vPicked);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vDay = DateFormat.yMd(Localizations.localeOf(pContext).languageCode);

    return AlertDialog(
      title: Text(vTexts.coproCall),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('copro-label'),
            controller: _label,
            decoration: InputDecoration(labelText: vTexts.coproCallLabel),
          ),
          TextField(
            key: const Key('copro-amount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: vTexts.coproCallAmount),
          ),
          ListTile(
            key: const Key('copro-due'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(vDay.format(_due)),
            onTap: _pick,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('copro-save'),
          onPressed: () {
            final vCents = parseCents(_amount.text);
            if (vCents == null || vCents <= 0) {
              return;
            }
            Navigator.pop(
              pContext,
              CoproCall(
                id: widget.call.id,
                unitId: widget.call.unitId,
                dueOn: _due,
                amountCents: vCents,
                label: _label.text.trim(),
                paidOn: widget.call.paidOn,
              ),
            );
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

class _MeetingDialog extends StatefulWidget {
  const _MeetingDialog({required this.meeting});

  final CoproMeeting meeting;

  @override
  State<_MeetingDialog> createState() => _MeetingDialogState();
}

class _MeetingDialogState extends State<_MeetingDialog> {
  late final _note = TextEditingController(text: widget.meeting.note);
  late var _date = widget.meeting.date;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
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

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vDay = DateFormat.yMd(Localizations.localeOf(pContext).languageCode);

    return AlertDialog(
      title: Text(vTexts.coproMeeting),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('copro-meeting-date'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(vDay.format(_date)),
            onTap: _pick,
          ),
          TextField(
            key: const Key('copro-meeting-note'),
            controller: _note,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(labelText: vTexts.coproMeetingNote),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('copro-meeting-save'),
          onPressed: () => Navigator.pop(
            pContext,
            CoproMeeting(
              id: widget.meeting.id,
              unitId: widget.meeting.unitId,
              date: _date,
              note: _note.text.trim(),
            ),
          ),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
