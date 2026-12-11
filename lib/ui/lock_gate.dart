import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/settings_controller.dart';

/// Délai passé hors de l'appli au-delà duquel le code est redemandé.
const lockAfter = Duration(minutes: 1);

/// Garde l'appli derrière le code d'ouverture quand il y en a un : au lancement, et au retour
/// d'une absence de plus d'une minute.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.settings, required this.child, this.clock});

  final SettingsController settings;
  final Widget child;
  final DateTime Function()? clock;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  late var _locked = widget.settings.hasPin;
  DateTime? _leftAt;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState pState) {
    if (pState == AppLifecycleState.paused) {
      _leftAt = _now();
    } else if (pState == AppLifecycleState.resumed) {
      final vLeft = _leftAt;
      _leftAt = null;
      if (widget.settings.hasPin && vLeft != null && _now().difference(vLeft) >= lockAfter) {
        setState(() => _locked = true);
      }
    }
  }

  @override
  Widget build(BuildContext pContext) => ListenableBuilder(
    listenable: widget.settings,
    builder: (pBuilder, _) {
      if (!widget.settings.hasPin || !_locked) {
        return widget.child;
      }

      return LockScreen(
        settings: widget.settings,
        onUnlocked: () => setState(() => _locked = false),
      );
    },
  );
}

/// Écran du code : un champ de chiffres, l'attente quand trop d'essais ont échoué.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.settings, required this.onUnlocked});

  final SettingsController settings;
  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _controller = TextEditingController();
  PinResult? _last;
  Timer? _ticker;
  var _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // L'empreinte est proposée dès l'ouverture de l'écran, une seule fois
    if (!_asked && widget.settings.fingerprintOn) {
      _asked = true;
      _fingerprint();
    }
  }

  Future<void> _fingerprint() async {
    final vReason = AppLocalizations.of(context).lockFingerprintReason;
    if (await widget.settings.tryFingerprint(vReason) && mounted) {
      widget.onUnlocked();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final vResult = await widget.settings.tryPin(_controller.text);
    if (!mounted) {
      return;
    }
    if (vResult == PinResult.ok) {
      widget.onUnlocked();

      return;
    }
    _controller.clear();
    setState(() => _last = vResult);
    _ticker?.cancel();
    if (widget.settings.waitSeconds > 0) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (pTimer) {
        if (!mounted || widget.settings.waitSeconds == 0) {
          pTimer.cancel();
        }
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vWait = widget.settings.waitSeconds;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 40),
                  const SizedBox(height: 16),
                  Text(vTexts.lockTitle, style: Theme.of(pContext).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('lock-pin'),
                    controller: _controller,
                    autofocus: true,
                    obscureText: true,
                    enabled: vWait == 0,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 8,
                    decoration: InputDecoration(labelText: vTexts.lockPin, counterText: ''),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    key: const Key('lock-open'),
                    onPressed: vWait == 0 ? _submit : null,
                    child: Text(vTexts.lockOpen),
                  ),
                  if (widget.settings.fingerprintOn && vWait == 0)
                    TextButton.icon(
                      key: const Key('lock-fingerprint'),
                      onPressed: _fingerprint,
                      icon: const Icon(Icons.fingerprint),
                      label: Text(vTexts.lockFingerprint),
                    ),
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      vWait > 0
                          ? vTexts.lockWait(vWait)
                          : (_last == PinResult.wrong ? vTexts.lockWrong : ''),
                      key: const Key('lock-message'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
