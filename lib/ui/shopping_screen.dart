import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/upkeep_shopping.dart';
import '../state/items_controller.dart';
import '../storage/text_clipboard.dart';

/// Courses de l'entretien : les fournitures des entretiens des 30 prochains jours, à copier dans
/// une liste de courses.
class ShoppingScreen extends StatelessWidget {
  const ShoppingScreen({super.key, required this.items, this.clipboard = const SystemClipboard()});

  final ItemsController items;
  final TextClipboard clipboard;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vDate = DateFormat.yMd(Localizations.localeOf(pContext).languageCode);
    final vGroups = shoppingList(items.items, items.now);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.shoppingTitle)),
      body: vGroups.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(vTexts.shoppingEmpty, textAlign: TextAlign.center),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final vGroup in vGroups) ...[
                  Text(
                    vGroup.isLate(items.now)
                        ? vTexts.shoppingLate(vGroup.item.name)
                        : vTexts.shoppingFor(vGroup.item.name, vDate.format(vGroup.date)),
                    key: Key('shopping-${vGroup.item.id}'),
                    style: Theme.of(pContext).textTheme.titleSmall,
                  ),
                  for (final vOne in vGroup.supplies)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.check_box_outline_blank),
                      title: Text(vOne),
                    ),
                  const SizedBox(height: 12),
                ],
                FilledButton.icon(
                  key: const Key('shopping-copy'),
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(vTexts.shoppingCopy),
                  onPressed: () async {
                    final vMessenger = ScaffoldMessenger.of(pContext);
                    await clipboard.write(shoppingText(vGroups));
                    vMessenger.showSnackBar(SnackBar(content: Text(vTexts.shoppingCopied)));
                  },
                ),
              ],
            ),
    );
  }
}
