/// Cours de bourse : ce que Jalon lit d'un service de cours et ce qu'il en fait. Seuls les codes des
/// titres sortent du téléphone, jamais un montant ni un nombre de parts.
library;

import 'dart:convert';

/// Le seul serveur interrogé pour les cours (Financial Modeling Prep, avec une clé gratuite que
/// l'utilisateur crée lui-même).
const quoteHost = 'financialmodelingprep.com';

/// Vrai pour l'adresse du service de cours : HTTPS et ce seul serveur.
bool isQuoteUri(Uri pUri) => pUri.scheme == 'https' && pUri.host == quoteHost;

final _ticker = RegExp(r'^[A-Za-z0-9.\-^=]{1,15}$');
final _key = RegExp(r'^[A-Za-z0-9]{16,64}$');

/// Vrai pour un code de titre sans rien d'autre que lettres, chiffres et . - ^ =.
bool isTicker(String pText) => _ticker.hasMatch(pText.trim());

/// Vrai pour une clé du service : lettres et chiffres seulement.
bool isQuoteKey(String pText) => _key.hasMatch(pText.trim());

/// Adresse de la requête de cours du titre [pTicker] avec la clé [pKey] ; null si l'un des deux
/// n'est pas valide. La clé voyage dans l'adresse, qui n'est jamais journalisée.
Uri? quoteUri(String pTicker, String pKey) {
  if (!isTicker(pTicker) || !isQuoteKey(pKey)) {
    return null;
  }

  return Uri.https(quoteHost, '/stable/quote', {
    'symbol': pTicker.trim(),
    'apikey': pKey.trim(),
  });
}

const _euroSuffixes = ['.PA', '.AS', '.BR', '.LS', '.MI', '.MC', '.DE', '.HE', '.VI', '.IR', '.AT'];

/// La devise d'un titre d'après sa place de cotation : EUR pour les places de la zone euro, sinon
/// vide (le cours est alors laissé).
String currencyOfTicker(String pTicker) {
  final vUpper = pTicker.trim().toUpperCase();

  return _euroSuffixes.any(vUpper.endsWith) ? 'EUR' : '';
}

/// Le dernier cours : en centimes de la devise donnée.
class Quote {
  const Quote({required this.priceCents, required this.currency});

  final int priceCents;
  final String currency;
}

/// Lit le dernier cours du titre [pTicker] dans la réponse [pBody] du service ; null quand elle ne
/// ressemble pas à un cours.
Quote? parseQuote(String pBody, String pTicker) {
  try {
    final vList = jsonDecode(pBody) as List<Object?>;
    final vPrice = (vList.first! as Map<String, Object?>)['price'];
    if (vPrice is! num || vPrice <= 0) {
      return null;
    }

    return Quote(priceCents: (vPrice * 100).round(), currency: currencyOfTicker(pTicker));
  } on Object {
    return null;
  }
}

/// Valeur de [pSharesMilli] millièmes de part au cours [pPriceCents] (centimes la part).
int quotedValueCents(int pSharesMilli, int pPriceCents) => (pSharesMilli * pPriceCents / 1000).round();
