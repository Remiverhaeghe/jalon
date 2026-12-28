/// Lecture d'une pièce d'identité sur son texte (reconnaissance de texte d'une photo ou d'un scan) :
/// la sorte de pièce et sa fin de validité. Jamais de numéro ni de nom : seule la date est gardée.
library;

import 'identity_documents.dart';
import 'tax_notice.dart';

/// Ce qu'on lit d'une pièce : chaque valeur est nulle quand rien de sûr n'est lu.
typedef IdentityReading = ({IdentityKind? kind, DateTime? expires});

/// La sorte de pièce d'après son titre imprimé.
IdentityKind? readIdentityKind(String pText) {
  final vText = foldKeepingLayout(pText);
  if (RegExp(r'passeport|passport').hasMatch(vText)) {
    return IdentityKind.passport;
  }
  if (RegExp(r'permis de conduire|driving licen[cs]e').hasMatch(vText)) {
    return IdentityKind.drivingLicence;
  }
  if (RegExp(r"carte nationale d.identite|identity card|carte d.identite").hasMatch(vText)) {
    return IdentityKind.idCard;
  }

  return null;
}

final _label = RegExp(
  r"(?:date\s+d.expiration|date\s+de\s+fin\s+de\s+validite|fin\s+de\s+validite|valable\s+jusqu|expiry\s+date|date\s+of\s+expiry|expir(?:e|ation)\s+date)",
);
final _date = RegExp(r'(\d{1,2})\s*[./\s-]\s*(\d{1,2})\s*[./\s-]\s*(\d{4})');

/// La fin de validité : la date écrite après « date d'expiration », « valable jusqu'au »…, entre 2000
/// et 2100 ; null sans date sûre.
DateTime? readIdentityExpiry(String pText) {
  final vText = foldKeepingLayout(pText);
  for (final vLabel in _label.allMatches(vText)) {
    final vEnd = vLabel.end + 40 < vText.length ? vLabel.end + 40 : vText.length;
    final vDate = _date.firstMatch(vText.substring(vLabel.end, vEnd));
    if (vDate == null) {
      continue;
    }
    final vDay = int.parse(vDate.group(1)!);
    final vMonth = int.parse(vDate.group(2)!);
    final vYear = int.parse(vDate.group(3)!);
    if (vYear < 2000 || vYear > 2100 || vMonth < 1 || vMonth > 12 || vDay < 1 || vDay > 31) {
      continue;
    }
    final vResult = DateTime(vYear, vMonth, vDay);
    if (vResult.month == vMonth) {
      return vResult;
    }
  }

  return null;
}

/// Sorte et fin de validité de [pText].
IdentityReading readIdentity(String pText) =>
    (kind: readIdentityKind(pText), expires: readIdentityExpiry(pText));
