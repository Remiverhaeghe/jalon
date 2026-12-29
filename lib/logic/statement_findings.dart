/// Ce qu'un seul relevé permet de remplir tout seul : les prélèvements qui reviennent chaque mois
/// (assurance, téléphone, énergie, mutuelle) et l'employeur d'après le virement du salaire. Un
/// prélèvement n'est repris que s'il est sûr : libellé de prélèvement, famille de factures ou de
/// santé, ni impôt ni prêt. Rien n'est gardé hors de l'écran, rien n'est journalisé.
library;

import 'due.dart';
import 'item.dart';
import 'statement.dart';
import 'statement_categories.dart';
import 'statement_item.dart';
import 'statement_recurring.dart';

/// Un prélèvement du relevé à suivre comme abonnement.
typedef FoundDebit = ({String key, int cents, DateTime date});

/// Ce qui est lu dans un relevé.
class StatementFindings {
  const StatementFindings({this.debits = const [], this.employer, this.salaryDate});

  final List<FoundDebit> debits;

  /// Employeur lu sur le virement de salaire ; null quand rien ne s'y reconnaît.
  final String? employer;

  /// Jour de ce virement.
  final DateTime? salaryDate;

  bool get isEmpty => debits.isEmpty && employer == null;
}

const _debitWords = ['prlv', 'prelevement'];
const _notDebit = ['dgfip', 'impot', 'tresor public', 'finances publiques', 'pret', 'echeance'];
const _salaryWords = ['salaire', 'paie', 'remuneration', 'traitement'];
const _salaryNoise = {
  'vir',
  'sepa',
  'inst',
  'de',
  'du',
  'salaire',
  'paie',
  'remuneration',
  'traitement',
  'virement',
  'recu',
  'mois',
  'ref',
  'motif',
};

/// L'employeur d'un libellé de virement de salaire : ce qui reste après les mots du virement, les
/// dates et les numéros. Null quand il ne reste rien d'assez long.
String? employerFromLabel(String pLabel) {
  final vWords = normalizeLabel(pLabel)
      .split(' ')
      .where(
        (pWord) =>
            pWord.length > 1 &&
            !_salaryNoise.contains(pWord) &&
            !RegExp(r'\d').hasMatch(pWord) &&
            !_months.contains(pWord),
      )
      .toList();
  if (vWords.isEmpty) {
    return null;
  }
  final vName = vWords.take(3).join(' ');

  return vName.length < 3 ? null : nameFromKey(vName);
}

const _months = {
  'janvier',
  'fevrier',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'aout',
  'septembre',
  'octobre',
  'novembre',
  'decembre',
};

/// Ce qu'on peut reprendre des [pLines] d'un relevé.
StatementFindings findInStatement(List<StatementLine> pLines) {
  final rDebits = <String, FoundDebit>{};
  DateTime? vSalaryDate;
  String? vEmployer;
  for (final vLine in pLines) {
    final vLabel = normalizeLabel(vLine.label);
    if (vLine.cents > 0) {
      if (_salaryWords.any(vLabel.contains) &&
          (vSalaryDate == null || vLine.date.isAfter(vSalaryDate))) {
        final vFound = employerFromLabel(vLine.label);
        if (vFound != null) {
          vEmployer = vFound;
          vSalaryDate = vLine.date;
        }
      }
      continue;
    }
    if (!_debitWords.any(vLabel.startsWith) || _notDebit.any(vLabel.contains)) {
      continue;
    }
    final vCategory = categorize(vLine.label, vLine.cents);
    if (vCategory != StatementCategory.bills && vCategory != StatementCategory.health) {
      continue;
    }
    final vKey = merchantKey(vLine.label);
    if (vKey.isEmpty) {
      continue;
    }
    final vId = '$vKey#${-vLine.cents}';
    final vOld = rDebits[vId];
    if (vOld == null || vLine.date.isAfter(vOld.date)) {
      rDebits[vId] = (key: vKey, cents: -vLine.cents, date: vLine.date);
    }
  }

  return StatementFindings(
    debits: rDebits.values.toList(),
    employer: vEmployer,
    salaryDate: vSalaryDate,
  );
}

/// L'abonnement mensuel d'un prélèvement lu, prochain paiement un mois après le dernier.
JalonItem itemFromDebit(FoundDebit pDebit, String pId) => JalonItem(
  id: pId,
  family: DueFamily.subscription,
  name: nameFromKey(pDebit.key),
  amountCents: pDebit.cents,
  period: BillingPeriod.monthly,
  renewal: DateTime(pDebit.date.year, pDebit.date.month + 1, pDebit.date.day),
);

/// Les prélèvements de [pFindings] que [pItems] ne suivent pas déjà.
List<FoundDebit> untrackedDebits(StatementFindings pFindings, Iterable<JalonItem> pItems) => [
  for (final vDebit in pFindings.debits)
    if (!isTracked(
      DetectedSubscription(
        key: vDebit.key,
        label: vDebit.key,
        cents: vDebit.cents,
        period: BillingPeriod.monthly,
        count: 1,
        last: vDebit.date,
        next: DateTime(vDebit.date.year, vDebit.date.month + 1, vDebit.date.day),
        category: StatementCategory.bills,
      ),
      pItems,
    ))
      vDebit,
];
