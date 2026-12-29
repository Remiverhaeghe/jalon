// Le lien de cours de la plate-forme : HTTPS direct sur le téléphone ; le navigateur n'a pas le
// droit d'interroger ce service, le cours reste alors à la main.
export 'quote_link_io.dart' if (dart.library.js_interop) 'quote_link_web.dart';
