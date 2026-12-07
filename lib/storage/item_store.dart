import '../logic/item.dart';

/// Rangement des éléments ; remplacé par une version en mémoire dans les tests.
abstract interface class ItemStore {
  Future<List<JalonItem>> load();

  Future<void> save(List<JalonItem> pItems);
}

/// Rangement en mémoire, pour les tests.
class MemoryItemStore implements ItemStore {
  MemoryItemStore([List<JalonItem> pItems = const []]) : saved = pItems;

  /// Ce qui a été rangé en dernier.
  List<JalonItem> saved;

  /// Fait échouer la prochaine sauvegarde.
  bool failNextSave = false;

  @override
  Future<List<JalonItem>> load() async => saved;

  @override
  Future<void> save(List<JalonItem> pItems) async {
    if (failNextSave) {
      failNextSave = false;
      throw StateError('Sauvegarde impossible');
    }
    saved = pItems;
  }
}
