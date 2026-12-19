import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/profiles.dart';

import '../support/fakes.dart';

void main() {
  const vFrere = Profile(id: 'frere', name: 'Mon frère');

  group('Profile', () {
    test('se range et se relit', () {
      expect(Profile.fromJson(vFrere.toJson())?.name, 'Mon frère');
      expect(profilesFromJson(profilesToJson([vFrere])).single.id, 'frere');
    });

    test('une entrée inutilisable est ignorée', () {
      expect(Profile.fromJson('x'), isNull);
      expect(Profile.fromJson({'id': '', 'name': 'a'}), isNull);
      expect(Profile.fromJson({'id': 'a', 'name': '  '}), isNull);
      expect(Profile.fromJson({'id': 1, 'name': 'a'}), isNull);
      expect(profilesFromJson('x'), isEmpty);
    });
  });

  group('ProfileView', () {
    test('« moi » par défaut, et si le proche choisi n\'existe plus', () {
      expect(ProfileView.fromSaved(null, [vFrere]).ownerId, Profile.meId);
      expect(ProfileView.fromSaved('parti', [vFrere]).ownerId, Profile.meId);
    });

    test('se relit : tous, ou un proche', () {
      expect(ProfileView.fromSaved('all', const []).isAll, isTrue);
      expect(ProfileView.fromSaved('frere', [vFrere]).ownerId, 'frere');
      expect(const ProfileView.all().toSaved(), 'all');
      expect(const ProfileView.only('frere').toSaved(), 'frere');
    });

    test('montre ce qui lui revient', () {
      expect(const ProfileView.all().shows('frere'), isTrue);
      expect(const ProfileView.only('frere').shows('frere'), isTrue);
      expect(const ProfileView.only('frere').shows(Profile.meId), isFalse);
    });
  });

  group('éléments par profil', () {
    final vMine = sampleUpkeep(pId: 'a');
    final vHis = sampleUpkeep(pId: 'b').copyWith(ownerId: 'frere');

    test('un élément d\'avant les profils est à « moi »', () {
      final vOld = JalonItem.fromJson(vMine.toJson())!;

      expect(vOld.ownerId, Profile.meId);
      expect(vMine.toJson().containsKey('owner'), isFalse);
    });

    test('le propriétaire se range et se relit', () {
      expect(JalonItem.fromJson(vHis.toJson())!.ownerId, 'frere');
      expect(JalonItem.fromJson({...vHis.toJson(), 'owner': 3})!.ownerId, '');
    });

    test('la vue filtre', () {
      final vAll = [vMine, vHis];

      expect(itemsOfView(vAll, const ProfileView.all()), hasLength(2));
      expect(itemsOfView(vAll, const ProfileView.only('frere')).single.id, 'b');
      expect(itemsOfView(vAll, const ProfileView.only(Profile.meId)).single.id, 'a');
    });

    test('retirer un proche rend ses éléments à « moi »', () {
      final vBack = reassignOwner([vMine, vHis], 'frere');

      expect(vBack.every((vItem) => vItem.ownerId == Profile.meId), isTrue);
    });

    test('le décompte rattache l\'inconnu à « moi »', () {
      final vLost = sampleUpkeep(pId: 'c').copyWith(ownerId: 'parti');
      final vCounts = countByOwner([vMine, vHis, vLost], [vFrere]);

      expect(vCounts, {Profile.meId: 2, 'frere': 1});
    });
  });

  group('dossiers de papiers', () {
    test('le propriétaire se range et se relit, vide pour « moi »', () {
      const vMine = PaperFolder(id: 'a', name: 'Moi');
      final vHis = vMine.withOwner('frere');

      expect(vMine.toJson().containsKey('owner'), isFalse);
      expect(PaperFolder.fromJson(vHis.toJson())!.ownerId, 'frere');
      expect(PaperFolder.fromJson(vMine.toJson())!.ownerId, '');
      expect(PaperFolder.fromJson({'id': 'a', 'name': 'x', 'owner': 2})!.ownerId, '');
    });
  });
}
