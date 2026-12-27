import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/shared_payload.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import '../storage/share_inbox.dart';
import 'due_text.dart';
import 'family_shape.dart';
import 'item_form_screen.dart';

/// Texte d'un partage reçu ; remplacé par un faux dans les tests.
typedef SharedTextReader = Future<String?> Function(SharedPayload pPayload);

/// Reprend ce qu'une autre appli a partagé, à l'ouverture et au retour sur l'appli : demande de
/// quelle famille il s'agit, puis ouvre le formulaire prérempli. Rien n'est enregistré avant la
/// validation.
class ShareListener extends StatefulWidget {
  const ShareListener({
    super.key,
    required this.inbox,
    required this.items,
    required this.child,
    this.reader = readSharedText,
    this.settings,
  });

  final ShareInbox inbox;
  final ItemsController items;
  final Widget child;
  final SharedTextReader reader;

  /// Réglages, pour la demande de masquage venue de la tuile des réglages rapides.
  final SettingsController? settings;

  @override
  State<ShareListener> createState() => _ShareListenerState();
}

class _ShareListenerState extends State<ShareListener> with WidgetsBindingObserver {
  var _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState pState) {
    if (pState == AppLifecycleState.resumed) {
      _check();
    }
  }

  Future<void> _check() async {
    if (_busy) {
      return;
    }
    _busy = true;
    try {
      final vPayload = await widget.inbox.take();
      if (vPayload == null || !mounted) {
        return;
      }
      if (vPayload.kind == SharedKind.hide) {
        await widget.settings?.setAmountsHidden(pOn: vPayload.hidden);

        return;
      }
      final vTexts = AppLocalizations.of(context);
      final vNavigator = Navigator.of(context);
      final vMessenger = ScaffoldMessenger.of(context);
      final vAdd = vPayload.kind == SharedKind.add;
      final vText = vAdd ? null : await widget.reader(vPayload);
      if (!mounted) {
        return;
      }
      if (!vAdd && (vText == null || vText.trim().isEmpty)) {
        vMessenger.showSnackBar(SnackBar(content: Text(vTexts.shareNothing)));

        return;
      }
      final vFamily = await showModalBottomSheet<DueFamily>(
        context: context,
        builder: (pSheet) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  vTexts.shareChooseFamily,
                  style: Theme.of(pSheet).textTheme.titleMedium,
                ),
              ),
              for (final vOne in DueFamily.values)
                ListTile(
                  key: Key('share-family-${vOne.name}'),
                  leading: FamilyMark(family: vOne),
                  title: Text(familyLabel(vTexts, vOne)),
                  onTap: () => Navigator.of(pSheet).pop(vOne),
                ),
            ],
          ),
        ),
      );
      if (vFamily != null) {
        await vNavigator.push(
          MaterialPageRoute<void>(
            builder: (_) =>
                ItemFormScreen(items: widget.items, family: vFamily, initialText: vText),
          ),
        );
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext pContext) => widget.child;
}
