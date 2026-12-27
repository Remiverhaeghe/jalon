import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../logic/app_version.dart';
import '../logic/problem_report.dart';
import '../logic/self_test.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'expandable_text.dart';

/// Journal de l'appli : ce qu'elle a tenté, le plus récent en haut, filtrable par sujet, à
/// partager ou à effacer. Il part aussi avec « Tout envoyer au PC ».
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({
    super.key,
    required this.log,
    this.sharer = const SystemFileSharer(),
    this.settings,
    this.facts = const [],
    this.crashLines = const [],
    this.checks = const [],
    this.clock = DateTime.now,
  });

  final ActivityLog log;
  final FileSharer sharer;

  /// Pour le réglage du journal détaillé ; sans lui, l'interrupteur n'apparaît pas.
  final SettingsController? settings;

  /// Lignes d'état des données (nombres seulement) pour le rapport de problème.
  final List<String> facts;

  /// Lignes du journal des plantages, reprises dans le rapport.
  final List<String> crashLines;

  /// Vérifications de « Tout tester » ; sans elles, le bouton n'apparaît pas.
  final List<SelfCheck> checks;
  final DateTime Function() clock;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String? _topic;
  var _problemsOnly = false;

  Future<void> _selfTest(AppLocalizations pTexts) async {
    final vResults = await runSelfTest(widget.checks);
    if (!mounted) {
      return;
    }
    final vLabels = {
      'data': pTexts.selfTestData,
      'pdf': pTexts.selfTestPdf,
      'journal': pTexts.selfTestJournal,
      'restore': pTexts.selfTestRestore,
      'photos': pTexts.selfTestPhotos,
    };
    setState(() {});
    await showDialog<void>(
      context: context,
      builder: (pDialog) => AlertDialog(
        title: Text(pTexts.selfTestTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final vResult in vResults)
              ListTile(
                key: Key('selftest-${vResult.id}'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  vResult.ok ? Icons.check_circle_outline : Icons.error_outline,
                  color: vResult.ok ? null : Theme.of(pDialog).colorScheme.error,
                ),
                title: Text(vLabels[vResult.id] ?? vResult.id),
                subtitle: Text(vResult.detail),
              ),
          ],
        ),
        actions: [
          FilledButton(
            key: const Key('selftest-close'),
            onPressed: () => Navigator.pop(pDialog),
            child: Text(pTexts.papersClose),
          ),
        ],
      ),
    );
  }

  Future<void> _shareReport() {
    final vNow = widget.clock();

    return widget.sharer.shareText(
      'jalon-rapport.txt',
      buildProblemReport(
        pLog: widget.log,
        pNow: vNow,
        pFacts: widget.facts,
        pCrashLines: widget.crashLines,
      ),
      pMime: 'text/plain',
    );
  }

  Future<void> _clear() async {
    await widget.log.clear();
    if (mounted) {
      setState(() => _topic = null);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vTime = DateFormat('dd/MM HH:mm:ss', Localizations.localeOf(pContext).toString());
    final vEntries = widget.log.entries(pTopic: _topic, pProblemsOnly: _problemsOnly);
    final vTopics = widget.log.topics;

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.activityTitle),
        actions: [
          IconButton(
            key: const Key('activity-share'),
            tooltip: vTexts.activityShare,
            icon: const Icon(Icons.ios_share),
            onPressed: widget.log.isEmpty
                ? null
                : () => widget.sharer.shareText(
                    'jalon-journal.txt',
                    withVersionHeader(widget.log.text),
                    pMime: 'text/plain',
                  ),
          ),
          IconButton(
            key: const Key('activity-report'),
            tooltip: vTexts.activityReport,
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: _shareReport,
          ),
          if (widget.checks.isNotEmpty)
            IconButton(
              key: const Key('activity-selftest'),
              tooltip: vTexts.activitySelfTest,
              icon: const Icon(Icons.health_and_safety_outlined),
              onPressed: () => _selfTest(vTexts),
            ),
          IconButton(
            key: const Key('activity-clear'),
            tooltip: vTexts.activityClear,
            icon: const Icon(Icons.delete_outline),
            onPressed: widget.log.isEmpty ? null : _clear,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          ExpandableText(vTexts.activityHint, style: Theme.of(pContext).textTheme.bodySmall),
          Text(
            'Jalon $appVersionFull',
            key: const Key('activity-version'),
            style: Theme.of(pContext).textTheme.bodySmall,
          ),
          if (widget.settings case final SettingsController vSettings)
            SwitchListTile(
              key: const Key('activity-detailed'),
              contentPadding: EdgeInsets.zero,
              title: Text(vTexts.activityDetailed),
              subtitle: Text(vTexts.activityDetailedHint),
              value: vSettings.detailedLog,
              onChanged: (pOn) async {
                await vSettings.setDetailedLog(pOn: pOn);
                if (mounted) {
                  setState(() {});
                }
              },
            ),
          if (vTopics.length > 1)
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  key: const Key('activity-errors'),
                  avatar: const Icon(Icons.error_outline, size: 18),
                  label: Text(vTexts.activityProblemsOnly),
                  selected: _problemsOnly,
                  onSelected: (pOn) => setState(() => _problemsOnly = pOn),
                ),
                ChoiceChip(
                  key: const Key('activity-all'),
                  label: Text(vTexts.activityAll),
                  selected: _topic == null,
                  onSelected: (_) => setState(() => _topic = null),
                ),
                for (final vTopic in vTopics)
                  ChoiceChip(
                    key: Key('activity-topic-$vTopic'),
                    label: Text(vTopic),
                    selected: _topic == vTopic,
                    onSelected: (_) => setState(() => _topic = vTopic),
                  ),
              ],
            ),
          if (vEntries.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(vTexts.activityEmpty, key: const Key('activity-empty')),
            ),
          for (final vEntry in vEntries)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: switch (vEntry.level) {
                LogLevel.error => Icon(
                  Icons.error_outline,
                  color: Theme.of(pContext).colorScheme.error,
                ),
                LogLevel.warning => const Icon(Icons.warning_amber_outlined),
                LogLevel.info => null,
              },
              title: Text(vEntry.message),
              subtitle: Text('${vTime.format(vEntry.at)} · ${vEntry.topic}'),
            ),
        ],
      ),
    );
  }
}
