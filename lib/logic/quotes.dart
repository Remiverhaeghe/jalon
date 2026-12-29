/// Cours de bourse : ce que Jalon lit d'un service de cours et ce qu'il en fait. Seuls les codes des
/// titres sortent du téléphone, jamais un montant ni un nombre de parts.
library;

import 'dart:convert';

/// Le seul serveur interrogé pour les cours.
const quoteHost = 'query1.finance.yahoo.com';

/// Vrai pour l'adresse du service de cours : HTTPS et ce seul serveur.
bool isQuoteUri(Uri pUri) => pUri.scheme == 'https' && pUri.host == quoteHost;

final _ticker = RegExp(r'^[A-Za-z0-9.\-^=]{1,15}$');

/// Vrai pour un code de titre sans rien d'autre que lettres, chiffres et . - ^ =.
bool isTicker(String pText) => _ticker.hasMatch(pText.trim());

/// Adresse de la requête de cours du titre [pTicker] ; null pour un code non valide.
Uri? quoteUri(String pTicker) {
  final vTicker = pTicker.trim();
  if (!isTicker(vTicker)) {
    return null;
  }

  return Uri.https(quoteHost, '/v8/finance/chart/$vTicker', {'range': '1d', 'interval': '1d'});
}

/// Le dernier cours : en centimes de la devise donnée.
class Quote {
  const Quote({required this.priceCents, required this.currency});

  final int priceCents;
  final String currency;
}

/// Lit le dernier cours dans la réponse [pBody] du service ; null quand elle ne ressemble pas à
/// un cours.
Quote? parseQuote(String pBody) {
  try {
    final vRoot = jsonDecode(pBody);
    final vResult = ((vRoot as Map<String, Object?>)['chart']! as Map<String, Object?>)['result'];
    final vMeta = ((vResult! as List<Object?>).first! as Map<String, Object?>)['meta']!
        as Map<String, Object?>;
    final vPrice = vMeta['regularMarketPrice'];
    final vCurrency = vMeta['currency'];
    if (vPrice is! num || vPrice <= 0 || vCurrency is! String) {
      return null;
    }

    return Quote(priceCents: (vPrice * 100).round(), currency: vCurrency);
  } on Object {
    return null;
  }
}

/// Valeur de [pSharesMilli] millièmes de part au cours [pPriceCents] (centimes la part).
int quotedValueCents(int pSharesMilli, int pPriceCents) => (pSharesMilli * pPriceCents / 1000).round();
