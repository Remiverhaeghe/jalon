import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import 'expandable_text.dart';

/// Un congé reçu : le jour de réception et si le préavis est réduit à un mois.
typedef NoticeChoice = ({DateTime received, bool reduced});

/// Demande le jour où le congé du locataire est reçu et si un motif ramène le préavis à un mois ;
/// null quand on renonce.
Future<NoticeChoice?> askNotice(BuildContext pContext, DateTime pToday) => showDialog<NoticeChoice>(
  context: pContext,
  builder: (_) => _NoticeDialog(today: pToday),
);

class _NoticeDialog extends StatefulWidget {
  const _NoticeDialog({required this.today});

  final DateTime today;

  @override
  State<_NoticeDialog> createState() => _NoticeDialogState();
}

class _NoticeDialogState extends State<_NoticeDialog> {
  late DateTime _received = DateTime(widget.today.year, widget.today.month, widget.today.day);
  var _reduced = false;

  Future<void> _pick() async {
    final vDay = await showDatePicker(
      context: context,
      initialDate: _received,
      firstDate: DateTime(widget.today.year - 1),
      lastDate: DateTime(widget.today.year + 1, 12, 31),
    );
    if (vDay != null) {
      setState(() => _received = vDay);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vFormat = DateFormat.yMd(Localizations.localeOf(pContext).languageCode);

    return AlertDialog(
      title: Text(vTexts.noticeTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('notice-date'),
            contentPadding: EdgeInsets.zero,
            title: Text(vTexts.noticeReceived),
            subtitle: Text(vFormat.format(_received)),
            trailing: const Icon(Icons.event),
            onTap: _pick,
          ),
          CheckboxListTile(
            key: const Key('notice-reduced'),
            contentPadding: EdgeInsets.zero,
            value: _reduced,
            onChanged: (pValue) => setState(() => _reduced = pValue ?? false),
            title: Text(vTexts.noticeReduced),
            subtitle: ExpandableText(vTexts.noticeReducedHint),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('notice-save'),
          onPressed: () => Navigator.of(pContext).pop((received: _received, reduced: _reduced)),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
