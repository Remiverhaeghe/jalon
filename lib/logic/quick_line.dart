import 'item.dart';

/// Ce que la saisie d'une seule ligne a permis de lire : chaque champ reste nul quand la ligne n'en
/// parle pas.
class QuickEntry {
  const QuickEntry({required this.name, this.amountCents, this.period, this.renewal});

  final String name;
  final int? amountCents;
  final BillingPeriod? period;
  final DateTime? renewal;
}

const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// Lit une ligne comme « Netflix 13,99 par mois le 20 » : le montant, le rythme (par mois, par
/// trimestre, par an) et le jour de renouvellement (« le 20 », « le 20/12 », « le 20 décembre »).
/// Ce qui reste devient le nom. Un jour passé est reporté au mois ou à l'année suivante.
QuickEntry parseQuickLine(String pLine, DateTime pNow) {
  var vRest = ' ${pLine.trim()} ';
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);

  DateTime? vRenewal;
  final vSlash = RegExp(r'\ble\s+(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?', caseSensitive: false);
  final vWords = RegExp(
    r'\ble\s+(\d{1,2})(?:er)?\s+(' + _months.join('|') + r')(?:\s+(\d{4}))?',
    caseSensitive: false,
  );
  final vDay = RegExp(r'\ble\s+(\d{1,2})(?:er)?\b', caseSensitive: false);
  if (vSlash.firstMatch(vRest) case final RegExpMatch vMatch) {
    vRenewal = _resolve(
      int.parse(vMatch[1]!),
      int.parse(vMatch[2]!),
      vMatch[3] == null ? null : _year(vMatch[3]!),
      vToday,
    );
    vRest = vRest.replaceFirst(vSlash, ' ');
  } else if (vWords.firstMatch(vRest) case final RegExpMatch vMatch) {
    vRenewal = _resolve(
      int.parse(vMatch[1]!),
      _months.indexOf(vMatch[2]!.toLowerCase()) + 1,
      vMatch[3] == null ? null : int.parse(vMatch[3]!),
      vToday,
    );
    vRest = vRest.replaceFirst(vWords, ' ');
  } else if (vDay.firstMatch(vRest) case final RegExpMatch vMatch) {
    vRenewal = _resolveDay(int.parse(vMatch[1]!), vToday);
    vRest = vRest.replaceFirst(vDay, ' ');
  }

  BillingPeriod? vPeriod;
  final vPeriods = <BillingPeriod, RegExp>{
    BillingPeriod.monthly: RegExp(
      r'(?:\bpar\s+mois\b|\bchaque\s+mois\b|/\s*mois\b|\bmensuel(?:le)?s?\b)',
      caseSensitive: false,
    ),
    BillingPeriod.quarterly: RegExp(
      r'(?:\bpar\s+trimestre\b|\bchaque\s+trimestre\b|/\s*trimestre\b|\btrimestriel(?:le)?s?\b)',
      caseSensitive: false,
    ),
    BillingPeriod.yearly: RegExp(
      r'(?:\bpar\s+an(?:n[ée]e)?\b|\bchaque\s+ann[ée]e\b|/\s*an\b|\bannuel(?:le)?s?\b)',
      caseSensitive: false,
    ),
  };
  for (final vEntry in vPeriods.entries) {
    if (vEntry.value.hasMatch(vRest)) {
      vPeriod = vEntry.key;
      vRest = vRest.replaceFirst(vEntry.value, ' ');
      break;
    }
  }

  int? vCents;
  final vAmount = RegExp(r'(\d+(?:[.,]\d{1,2})?)\s*(?:€|euros?|eur\b)?', caseSensitive: false);
  if (vAmount.firstMatch(vRest) case final RegExpMatch vMatch) {
    final vValue = double.tryParse(vMatch[1]!.replaceAll(',', '.'));
    if (vValue != null) {
      vCents = (vValue * 100).round();
      vRest = vRest.replaceFirst(vAmount, ' ');
    }
  }

  final vName = vRest
      .replaceAll(RegExp(r'[,;:]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceAll(RegExp(r'^(?:à|de|pour|soit|-|–)\s+|\s+(?:à|de|pour|soit|-|–)$'), '')
      .trim();

  return QuickEntry(name: vName, amountCents: vCents, period: vPeriod, renewal: vRenewal);
}

int _year(String pText) {
  final vYear = int.parse(pText);

  return vYear < 100 ? 2000 + vYear : vYear;
}

DateTime? _resolveDay(int pDay, DateTime pToday) {
  if (pDay < 1 || pDay > 31) {
    return null;
  }
  var vMonth = pToday.month;
  var vYear = pToday.year;
  if (pDay < pToday.day) {
    vMonth++;
    if (vMonth > 12) {
      vMonth = 1;
      vYear++;
    }
  }

  return _clamp(vYear, vMonth, pDay);
}

DateTime? _resolve(int pDay, int pMonth, int? pYear, DateTime pToday) {
  if (pDay < 1 || pDay > 31 || pMonth < 1 || pMonth > 12) {
    return null;
  }
  if (pYear != null) {
    return _clamp(pYear, pMonth, pDay);
  }
  final vThisYear = _clamp(pToday.year, pMonth, pDay);

  return vThisYear.isBefore(pToday) ? _clamp(pToday.year + 1, pMonth, pDay) : vThisYear;
}

/// Ramène un jour trop grand (31 en février) au dernier jour du mois.
DateTime _clamp(int pYear, int pMonth, int pDay) {
  final vLast = DateTime(pYear, pMonth + 1, 0).day;

  return DateTime(pYear, pMonth, pDay > vLast ? vLast : pDay);
}
