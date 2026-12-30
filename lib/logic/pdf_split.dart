import 'paper_reader.dart';
import 'papers.dart';

/// Pages [first] à [last] (comprises, comptées depuis 0) qui forment un même papier.
typedef PageRun = ({int first, int last, PaperKind? kind});

/// Numéro de page d'une page de papier « page 2/5 », « page 2 sur 5 » ou « 2 / 5 » : le rang lu,
/// ou null quand rien de sûr n'est écrit.
final _pageOf = RegExp(r'\bpage\s*(\d{1,3})\s*(?:/|sur|de)\s*\d{1,3}\b');

/// Texte presque vide : une page blanche ou un verso, rattachée au papier qui précède.
const _blankLength = 12;

int? _pageNumber(String pPlain) {
  final vMatch = _pageOf.firstMatch(pPlain);

  return vMatch == null ? null : int.parse(vMatch.group(1)!);
}

/// Coupe les pages d'un PDF général en papiers : [pPages] est le texte de chaque page dans l'ordre.
///
/// Une page ouvre un nouveau papier quand sa sorte lue diffère de celle du papier en cours, ou
/// quand elle se présente comme la page 1 d'un document de même sorte (deux bulletins de suite).
/// Une page blanche, sans sorte reconnue, ou qui dit « page 2/3 » se rattache toujours au papier
/// qui précède : mieux vaut un papier trop long qu'un papier coupé en deux.
List<PageRun> splitPages(List<String> pPages) {
  final rRuns = <PageRun>[];
  PaperKind? vKind;
  var vFirst = 0;
  for (var vAt = 0; vAt < pPages.length; vAt++) {
    final vPlain = plainText(pPages[vAt]);
    final vRead = vPlain.length < _blankLength ? null : readPaperKind(vPlain);
    final vNumber = _pageNumber(vPlain);
    final vKnown = vRead == null || vRead == PaperKind.other ? null : vRead;
    final vStarts =
        vAt > 0 &&
        vKnown != null &&
        vKind != null &&
        (vNumber == 1 || (vNumber == null && vKnown != vKind));
    if (vStarts) {
      rRuns.add((first: vFirst, last: vAt - 1, kind: vKind));
      vFirst = vAt;
      vKind = vKnown;
    } else {
      vKind ??= vKnown;
    }
  }
  if (pPages.isNotEmpty) {
    rRuns.add((first: vFirst, last: pPages.length - 1, kind: vKind));
  }

  return rRuns;
}
