/// Où vivent les données : fichiers sur le téléphone, stockage du navigateur pour la version web.
///
/// Le bon fichier est choisi à la compilation : la version web ne peut ni lire de fichier ni
/// programmer de notification, et la version Android ne connaît pas le stockage du navigateur.
library;

export 'app_services_io.dart' if (dart.library.js_interop) 'app_services_web.dart';
