import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Visite guidée en cinq écrans : ajouter, le cadran, les rappels, les papiers, la vie privée.
class TourScreen extends StatefulWidget {
  const TourScreen({super.key});

  @override
  State<TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends State<TourScreen> {
  static const _pageCount = 5;

  final _controller = PageController();
  var _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _go(int pPage) => _controller.animateToPage(
    pPage,
    duration: const Duration(milliseconds: 250),
    curve: Curves.ease,
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vSteps = [
      (Icons.add_circle_outline, vTexts.tourStep1Title, vTexts.tourStep1Body),
      (Icons.donut_large_outlined, vTexts.tourStep2Title, vTexts.tourStep2Body),
      (Icons.notifications_outlined, vTexts.tourStep3Title, vTexts.tourStep3Body),
      (Icons.folder_open_outlined, vTexts.tourStep4Title, vTexts.tourStep4Body),
      (Icons.lock_outline, vTexts.tourStep5Title, vTexts.tourStep5Body),
    ];
    final vLast = _page == _pageCount - 1;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.tourTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (pPage) => setState(() => _page = pPage),
                children: [
                  for (final vStep in vSteps)
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(vStep.$1, size: 48),
                          const SizedBox(height: 16),
                          Text(vStep.$2, style: Theme.of(pContext).textTheme.headlineSmall),
                          const SizedBox(height: 12),
                          Text(vStep.$3, style: Theme.of(pContext).textTheme.bodyLarge),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    key: const Key('tour-back'),
                    onPressed: _page == 0 ? null : () => _go(_page - 1),
                    child: Text(vTexts.tourBack),
                  ),
                  Text(vTexts.tourPage(_page + 1, _pageCount)),
                  FilledButton(
                    key: Key(vLast ? 'tour-done' : 'tour-next'),
                    onPressed: vLast ? () => Navigator.of(pContext).pop() : () => _go(_page + 1),
                    child: Text(vLast ? vTexts.tourDone : vTexts.tourNext),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
