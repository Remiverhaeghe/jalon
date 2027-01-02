import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/disk_space.dart';
import '../logic/storage_usage.dart' show formatBytes;
import 'theme.dart';

/// Sur l'accueil : ce que pèsent les données de l'appli et ce qu'il reste sur le disque, avec un
/// feu (vert, orange sous 1 Go, rouge sous 200 Mo). Rien ne s'affiche sans sonde ou en cas d'erreur.
class StorageIndicator extends StatefulWidget {
  const StorageIndicator({super.key, required this.probe});

  final DiskProbe probe;

  @override
  State<StorageIndicator> createState() => _StorageIndicatorState();
}

class _StorageIndicatorState extends State<StorageIndicator> {
  late final Future<DiskSpace?> _usage = _read();

  Future<DiskSpace?> _read() async {
    try {
      return await widget.probe.read();
    } on Object {
      return null;
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vColors = Theme.of(pContext).extension<JalonColors>() ?? JalonColors.night;

    return FutureBuilder<DiskSpace?>(
      future: _usage,
      builder: (pBuilder, pSnapshot) {
        final vUsage = pSnapshot.data;
        if (vUsage == null) {
          return const SizedBox.shrink();
        }
        final vLight = switch (vUsage.level) {
          DiskLevel.ok => Colors.green.shade400,
          DiskLevel.low => Colors.amber.shade600,
          DiskLevel.critical => Theme.of(pContext).colorScheme.error,
        };

        return Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Row(
            key: const Key('storage-indicator'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.sd_storage_outlined, size: 18, color: vColors.muted),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  [
                    vTexts.storageUsed(formatBytes(vUsage.usedBytes, pLanguage: vLanguage)),
                    if (vUsage.freeBytes != null)
                      vTexts.storageFree(formatBytes(vUsage.freeBytes!, pLanguage: vLanguage)),
                  ].join(' · '),
                  style: Theme.of(pContext).textTheme.bodySmall?.copyWith(color: vColors.muted),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.circle,
                size: 12,
                key: Key('storage-light-${vUsage.level.name}'),
                color: vLight,
              ),
            ],
          ),
        );
      },
    );
  }
}
