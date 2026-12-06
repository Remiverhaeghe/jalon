import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import 'theme.dart';
import 'wheel_painter.dart';

/// Accueil « à venir ». Au lot 0, le cadran est vide : les échéances arrivent avec le lot 1.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vStyles = Theme.of(pContext).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.appTitle)),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  label: vTexts.wheelLabel,
                  child: SizedBox(
                    width: 260,
                    height: 260,
                    child: CustomPaint(
                      painter: WheelPainter(track: vColors.track),
                      child: Center(
                        child: Text(
                          vTexts.wheelCenterCount(0),
                          style: vStyles.titleMedium?.copyWith(color: vColors.muted),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(vTexts.homeEmptyTitle, style: vStyles.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  vTexts.homeEmptyBody,
                  textAlign: TextAlign.center,
                  style: vStyles.bodyMedium?.copyWith(color: vColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
