import 'item.dart';

/// Un proche dont on suit aussi les papiers et les échéances (un frère, un parent). « Moi » n'est
/// pas rangé : c'est le profil de départ, d'identifiant vide, qui reçoit tout ce qui existait avant.
class Profile {
  const Profile({required this.id, required this.name, this.birthDate});

  /// Identifiant du profil « moi » : vide, pour que les données d'avant les profils s'y rattachent
  /// sans migration.
  static const meId = '';

  final String id;
  final String name;

  /// Date de naissance d'un enfant : sans elle, le profil est celui d'un adulte.
  final DateTime? birthDate;

  bool get isChild => birthDate != null;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (birthDate != null) 'birth': dateToJson(birthDate!),
  };

  static Profile? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vName = pJson['name'];
    if (vId is! String || vId.isEmpty || vName is! String || vName.trim().isEmpty) {
      return null;
    }

    return Profile(id: vId, name: vName.trim(), birthDate: dateFromJson(pJson['birth']));
  }
}

List<Profile> profilesFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (Profile.fromJson(vRaw) case final Profile vProfile) vProfile,
];

List<Object?> profilesToJson(List<Profile> pProfiles) => [
  for (final vProfile in pProfiles) vProfile.toJson(),
];

/// Ce que l'écran montre : tous les profils ensemble, ou un seul.
class ProfileView {
  const ProfileView.all() : ownerId = null;
  const ProfileView.only(String this.ownerId);

  /// Profil montré ; null pour « tous ».
  final String? ownerId;

  bool get isAll => ownerId == null;

  /// Vrai quand un élément ou un dossier de [pOwnerId] doit s'afficher.
  bool shows(String pOwnerId) => ownerId == null || ownerId == pOwnerId;

  static ProfileView fromSaved(Object? pSaved, List<Profile> pProfiles) {
    if (pSaved == 'all') {
      return const ProfileView.all();
    }
    if (pSaved is String && pProfiles.any((vProfile) => vProfile.id == pSaved)) {
      return ProfileView.only(pSaved);
    }

    return const ProfileView.only(Profile.meId);
  }

  Object toSaved() => ownerId == null ? 'all' : ownerId!;
}

/// Profil à qui revient ce qu'on crée : le profil montré, ou « moi » quand tous le sont.
String ownerForNew(ProfileView pView) => pView.ownerId ?? Profile.meId;

/// Ce qui est du profil montré, selon [pOwnerOf].
List<T> inView<T>(List<T> pAll, ProfileView pView, String Function(T) pOwnerOf) => [
  for (final vOne in pAll)
    if (pView.shows(pOwnerOf(vOne))) vOne,
];

/// Les éléments du profil montré.
List<JalonItem> itemsOfView(List<JalonItem> pItems, ProfileView pView) => [
  for (final vItem in pItems)
    if (pView.shows(vItem.ownerId)) vItem,
];

/// Les éléments d'un proche qu'on retire repassent à « moi » : rien ne se perd.
List<JalonItem> reassignOwner(List<JalonItem> pItems, String pFromId) => [
  for (final vItem in pItems)
    if (vItem.ownerId == pFromId) vItem.copyWith(ownerId: Profile.meId) else vItem,
];

/// Nombre d'éléments par profil, dans l'ordre « moi » puis les proches ; sert aux pastilles de la
/// vue « tous ».
Map<String, int> countByOwner(List<JalonItem> pItems, List<Profile> pProfiles) {
  final rCounts = <String, int>{Profile.meId: 0, for (final vProfile in pProfiles) vProfile.id: 0};
  for (final vItem in pItems) {
    final vKey = rCounts.containsKey(vItem.ownerId) ? vItem.ownerId : Profile.meId;
    rCounts[vKey] = rCounts[vKey]! + 1;
  }

  return rCounts;
}
