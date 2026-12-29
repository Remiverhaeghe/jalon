import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/borrowing.dart';
import '../logic/euro_amount.dart';
import '../logic/loans.dart';
import '../logic/money.dart';
import 'plain_expansion.dart';

/// Capacité d'emprunt : les revenus du mois, le taux et la durée donnent la mensualité encore
/// possible (35 % des revenus moins les crédits en cours) et le capital correspondant.
class BorrowingCard extends StatefulWidget {
  const BorrowingCard({super.key, required this.loans, required this.now});

  final List<Loan> loans;
  final DateTime now;

  @override
  State<BorrowingCard> createState() => _BorrowingCardState();
}

class _BorrowingCardState extends State<BorrowingCard> {
  final _income = TextEditingController();
  final _rate = TextEditingController(text: '3,50');
  final _years = TextEditingController(text: '20');
  ({int payment, int capital})? _result;

  @override
  void dispose() {
    _income.dispose();
    _rate.dispose();
    _years.dispose();
    super.dispose();
  }

  void _compute() {
    final vIncome = parseEuroCents(_income.text);
    final vRate = parseEuroCents(_rate.text);
    final vYears = int.tryParse(_years.text.trim());
    if (vIncome == null || vRate == null || vYears == null || vYears <= 0) {
      return;
    }
    final vRunning = widget.loans
        .where((pOne) => loanState(pOne, widget.now).paymentsLeft > 0)
        .fold(0, (pSum, pOne) => pSum + pOne.paymentCents);
    final vPayment = borrowingPayment(vIncome, vRunning);
    setState(
      () => _result = (payment: vPayment, capital: borrowingCapital(vPayment, vRate, vYears * 12)),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vResult = _result;

    return Card(
      key: const Key('borrowing-card'),
      child: PlainExpansion(
        icon: Icons.calculate_outlined,
        tilePadding: null,
        title: vTexts.borrowingTitle,
        childrenPadding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('borrowing-income'),
            controller: _income,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: vTexts.borrowingIncome),
          ),
          TextField(
            key: const Key('borrowing-rate'),
            controller: _rate,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: vTexts.borrowingRate),
          ),
          TextField(
            key: const Key('borrowing-years'),
            controller: _years,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: vTexts.borrowingYears),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('borrowing-run'),
            onPressed: _compute,
            child: Text(vTexts.incomeTaxRun),
          ),
          if (vResult != null) ...[
            ListTile(
              key: const Key('borrowing-payment'),
              title: Text(
                vTexts.borrowingPayment(formatMoney(vResult.payment, pLanguage: vLanguage)),
              ),
            ),
            ListTile(
              key: const Key('borrowing-capital'),
              title: Text(
                vTexts.borrowingCapital(formatMoney(vResult.capital, pLanguage: vLanguage)),
              ),
            ),
            Text(vTexts.borrowingNote, style: Theme.of(pContext).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
