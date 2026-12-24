import 'statement.dart';
import 'statement_categories.dart';

/// Une famille de dépenses créée par l'utilisateur : un nom et des mots du libellé qui y rangent
/// une ligne (« veto, croquettes »).
class CustomCategory {
  const CustomCategory({required this.slot, required this.name, this.words = const []});

  /// Place occupée parmi les six familles personnelles.
  final StatementCategory slot;
  final String name;

  /// Mots du libellé, en minuscules sans accents, comme les compare `categorize`.
  final List<String> words;

  Map<String, Object?> toJson() => {'slot': slot.name, 'name': name, 'words': words};

  static CustomCategory? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vSlot = StatementCategory.values.asNameMap()[pJson['slot']];
    final vName = pJson['name'];
    if (vSlot == null || !vSlot.isCustom || vName is! String || vName.trim().isEmpty) {
      return null;
    }
    final vWords = pJson['words'];

    return CustomCategory(
      slot: vSlot,
      name: vName.trim(),
      words: [if (vWords is List<Object?>) ...vWords.whereType<String>()],
    );
  }
}

/// Les familles de l'utilisateur lues dans les réglages ; une place ne sert qu'une fois.
List<CustomCategory> customCategoriesFromJson(Object? pJson) {
  final rSeen = <StatementCategory>{};

  return [
    if (pJson is List<Object?>)
      for (final vRaw in pJson)
        if (CustomCategory.fromJson(vRaw) case final CustomCategory vCategory
            when rSeen.add(vCategory.slot))
          vCategory,
  ];
}

List<Object?> customCategoriesToJson(List<CustomCategory> pCategories) => [
  for (final vCategory in pCategories) vCategory.toJson(),
];

/// Mots séparés par une virgule, un point-virgule ou un retour à la ligne, ramenés à la forme que
/// compare `categorize` ; les doublons et les vides tombent.
List<String> parseCategoryWords(String pText) {
  final rWords = <String>[];
  for (final vPart in pText.split(RegExp(r'[,;\n]'))) {
    final vWord = normalizeLabel(vPart).trim();
    if (vWord.isNotEmpty && !rWords.contains(vWord)) {
      rWords.add(vWord);
    }
  }

  return rWords;
}

/// Première place libre parmi les six, ou null quand elles sont toutes prises.
StatementCategory? freeCustomSlot(List<CustomCategory> pCategories) {
  final vTaken = {for (final vCategory in pCategories) vCategory.slot};
  for (final vSlot in StatementCategory.values) {
    if (vSlot.isCustom && !vTaken.contains(vSlot)) {
      return vSlot;
    }
  }

  return null;
}

/// Pose les familles de l'utilisateur là où `categorize` et les libellés les lisent.
void applyCustomCategories(List<CustomCategory> pCategories) {
  CustomCategoryRules.rules = [
    for (final vCategory in pCategories)
      if (vCategory.words.isNotEmpty) (vCategory.slot, vCategory.words),
  ];
  _names = {for (final vCategory in pCategories) vCategory.slot: vCategory.name};
}

var _names = const <StatementCategory, String>{};

/// Nom donné par l'utilisateur à sa famille ; null quand la place est libre.
String? customCategoryName(StatementCategory pCategory) => _names[pCategory];
