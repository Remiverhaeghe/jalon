import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/calendar.dart';
import '../logic/due.dart';
import '../state/items_controller.dart';
import 'due_row.dart';
import 'family_shape.dart';
import 'theme.dart';

/// Calendrier d'un mois : chaque jour montre les formes de ses échéances, et toucher un jour
/// détaille ce qui tombe ce jour-là.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.items});

  final ItemsController items;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    _selected = dayOf(widget.items.now);
    _month = DateTime(_selected.year, _selected.month);
  }

  void _shift(int pMonths) {
    setState(() {
      _month = DateTime(_month.year, _month.month + pMonths);
      _selected = _month;
    });
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vDays = monthGrid(_month);
    final vGroups = groupByDay(eventsBetween(widget.items.items, vDays.first, vDays.last));
    final vToday = dayOf(widget.items.now);
    final vWeekdays = [
      for (var vIndex = 0; vIndex < 7; vIndex++)
        DateFormat.E(vLocale).format(DateTime(2024, 1, 1 + vIndex)),
    ];
    final vSelectedEvents = vGroups[_selected] ?? const [];

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.calendarTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  tooltip: vTexts.previousMonth,
                  onPressed: () => _shift(-1),
                ),
                Expanded(
                  child: Text(
                    DateFormat.yMMMM(vLocale).format(_month),
                    textAlign: TextAlign.center,
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  tooltip: vTexts.nextMonth,
                  onPressed: () => _shift(1),
                ),
              ],
            ),
            Row(
              children: [
                for (final vName in vWeekdays)
                  Expanded(
                    child: Text(
                      vName,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: vColors.muted),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            for (var vWeek = 0; vWeek < vDays.length ~/ 7; vWeek++)
              Row(
                children: [
                  for (final vDay in vDays.sublist(vWeek * 7, vWeek * 7 + 7))
                    Expanded(
                      child: _DayCell(
                        day: vDay,
                        inMonth: vDay.month == _month.month,
                        today: vDay == vToday,
                        selected: vDay == _selected,
                        events: vGroups[vDay] ?? const [],
                        onTap: () => setState(() => _selected = vDay),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 16),
            Text(
              DateFormat.yMMMMEEEEd(vLocale).format(_selected),
              style: Theme.of(pContext).textTheme.titleSmall,
            ),
            if (vSelectedEvents.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(vTexts.calendarEmptyDay, style: TextStyle(color: vColors.muted)),
              ),
            for (final vEvent in vSelectedEvents) DueRow(items: widget.items, event: vEvent),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.today,
    required this.selected,
    required this.events,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool today;
  final bool selected;
  final List<DueEvent> events;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vFamilies = <DueFamily>{for (final vEvent in events) vEvent.item.family};
    final vLabel = '${DateFormat.yMMMMd(vLocale).format(day)}, ${vTexts.wheelCenterCount(events.length)}';

    return Semantics(
      button: true,
      selected: selected,
      label: vLabel,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 52,
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: selected ? vColors.surface : null,
            border: today ? Border.all(color: vColors.muted) : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: TextStyle(color: inMonth ? vColors.text : vColors.muted),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [for (final vFamily in vFamilies) FamilyMark(family: vFamily, size: 14)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
