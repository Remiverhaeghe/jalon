import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../logic/app_version.dart';
import '../storage/file_sharer.dart';

/// Journal de l'appli : ce qu'elle a tenté, le plus récent en haut, filtrable par sujet, à
/// partager ou à effacer. Il part aussi avec « Tout envoyer au PC ».
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, required this.log, this.sharer = const SystemFileSharer()});

  final ActivityLog log;
  final FileSharer sharer;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String? _topic;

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
    final vEntries = widget.log.entries(pTopic: _topic);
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
          Text(vTexts.activityHint, style: Theme.of(pContext).textTheme.bodySmall),
          Text(
            'Jalon $appVersionFull',
            key: const Key('activity-version'),
            style: Theme.of(pContext).textTheme.bodySmall,
          ),
          if (vTopics.length > 1)
            Wrap(
              spacing: 8,
              children: [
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
              title: Text(vEntry.message),
              subtitle: Text('${vTime.format(vEntry.at)} · ${vEntry.topic}'),
            ),
        ],
      ),
    );
  }
}
