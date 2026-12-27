import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../logic/renegotiate.dart';
import 'figure_row.dart';

/// Contrats à renégocier : combien de pistes et ce qu'on peut récupérer par an, avec les trois plus
/// rentables. Absente sans piste.
class ReviewsRenegotiateSection extends StatelessWidget {
  const ReviewsRenegotiateSection({super.key, required this.items, required this.now});

  final List<JalonItem> items;
  final DateTime now;

  @override
  Widget build(BuildContext pContext) {
    final vLeads = renegotiateLeads(items, now);
    if (vLeads.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vTotal = vLeads.fold(0, (pSum, pLead) => pSum + pLead.yearlyCents);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FigureRow(
            key: const Key('reviews-renegotiate'),
            title: vTexts.renegTitle,
            figures: [
              Figure(label: vTexts.renegCount, value: '${vLeads.length}'),
              Figure(label: vTexts.renegGain, value: money(vTotal)),
            ],
          ),
          for (final vLead in vLeads.take(3))
            LineRow(
              key: Key('reneg-${vLead.item.id}'),
              label: vLead.item.name,
              value: money(vLead.yearlyCents),
              hint: [
                if (vLead.riseYearlyCents > 0) vTexts.renegRise,
                if (vLead.promoYearlyCents > 0) vTexts.renegPromo,
              ].join(' · '),
            ),
        ],
      ),
    );
  }
}
