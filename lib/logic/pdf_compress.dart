/// Quand alléger un PDF scanné : un scan photographié pèse souvent plusieurs Mo par page, alors
/// qu'une page lisible tient en quelques centaines de Ko. Les PDF qui ont du texte, déjà légers ou
/// trop longs ne sont jamais touchés.
library;

/// Poids par page au-dessous duquel un PDF est déjà assez léger.
const compressMinBytesPerPage = 400 * 1024;

/// Pages au plus : au-delà, dessiner toutes les pages demanderait trop de mémoire au téléphone.
const compressMaxPages = 30;

/// Gain minimum pour garder la version allégée : elle doit peser 80 % de l'original au plus.
const compressKeepPercent = 80;

/// Vrai quand un PDF de [pBytes] octets et [pPages] pages, avec ou sans texte, vaut d'être allégé.
bool worthCompressing({required int pBytes, required int pPages, required bool pHasText}) =>
    !pHasText &&
    pPages >= 1 &&
    pPages <= compressMaxPages &&
    pBytes > pPages * compressMinBytesPerPage;

/// Vrai quand la version allégée ([pAfter] octets) gagne assez sur l'original ([pBefore]).
bool keepCompressed(int pBefore, int pAfter) =>
    pAfter > 0 && pAfter * 100 <= pBefore * compressKeepPercent;
