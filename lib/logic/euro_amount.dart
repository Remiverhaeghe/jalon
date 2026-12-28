/// Montants écrits à la française sur un papier (« 1 234,56 », « 1.234,56 », « 1234 ») lus en
/// centimes ; null quand ce n'est pas un montant.
library;

int? parseEuroCents(String pText) {
  final vText = pText.replaceAll(RegExp(r'[\s\u00a0\u202f]'), '');
  if (!RegExp(r'^\d[\d.,]*$').hasMatch(vText)) {
    return null;
  }
  final vComma = vText.lastIndexOf(',');
  if (vComma >= 0) {
    final vDecimals = vText.substring(vComma + 1);
    if (vDecimals.isEmpty || vDecimals.length > 2 || vDecimals.contains('.')) {
      return null;
    }
    final vWhole = int.tryParse(vText.substring(0, vComma).replaceAll('.', ''));

    return vWhole == null ? null : vWhole * 100 + int.parse(vDecimals.padRight(2, '0'));
  }
  final vDot = vText.lastIndexOf('.');
  if (vDot >= 0 && vText.length - vDot - 1 == 2 && vText.indexOf('.') == vDot) {
    return int.tryParse(vText.replaceAll('.', ''));
  }
  final vWhole = int.tryParse(vText.replaceAll('.', ''));

  return vWhole == null ? null : vWhole * 100;
}
