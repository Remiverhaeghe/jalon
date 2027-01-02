import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/car.dart';
import 'package:jalon/logic/health_claims.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/savings.dart';
import 'package:jalon/logic/vault.dart';
import 'package:jalon/logic/profiles.dart';

import '../support/fakes.dart';

void main() {
  const vFrere = Profile(id: 'frere', name: 'Mon frère');

  group('Profile', () {
    test('se range et se relit', () {
      expect(Profile.fromJson(vFrere.toJson())?.name, 'Mon frère');
      expect(profilesFromJson(profilesToJson([vFrere])).single.id, 'frere');
    });

    test('un proche saisi en deux champs garde nom, prénom et lien', () {
      final vNamed = Profile.named(
        id: 'a',
        lastName: ' Exemple ',
        firstName: 'Camille',
        relation: ProfileRelation.sibling,
      );

      expect(vNamed.name, 'Camille Exemple');
      final vBack = Profile.fromJson(vNamed.toJson())!;
      expect(vBack.lastName, 'Exemple');
      expect(vBack.firstName, 'Camille');
      expect(vBack.relation, ProfileRelation.sibling);
    });

    test('un proche d\'avant les deux champs se relit sans nom, prénom ni lien', () {
      final vOld = Profile.fromJson({'id': 'a', 'name': 'Mon frère'})!;

      expect(vOld.name, 'Mon frère');
      expect(vOld.lastName, isEmpty);
      expect(vOld.relation, isNull);
      expect(Profile.fromJson({'id': 'a', 'name': 'x', 'relation': 'inconnu'})!.relation, isNull);
      expect(vOld.toJson().containsKey('relation'), isFalse);
    });

    test('un prénom seul suffit au nom', () {
      expect(Profile.named(id: 'a', lastName: '', firstName: 'Papa').name, 'Papa');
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

  group('données personnelles', () {
    test('le propriétaire se range et se relit pour les soins, l\'épargne et le coffre', () {
      final vClaim = HealthClaim(
        id: 'c',
        label: 'Dentiste',
        date: DateTime(2026, 12, 1),
        paidCents: 5000,
        ownerId: 'frere',
      );
      const vGoal = SavingsGoal(id: 'g', name: 'Voyage', targetCents: 1000, ownerId: 'frere');
      const vEntry = VaultEntry(id: 'v', label: 'Mutuelle', value: '123', ownerId: 'frere');

      expect(HealthClaim.fromJson(vClaim.toJson())!.ownerId, 'frere');
      expect(HealthClaim.fromJson(vClaim.withRefund(100).toJson())!.ownerId, 'frere');
      expect(SavingsGoal.fromJson(vGoal.toJson())!.ownerId, 'frere');
      expect(SavingsGoal.fromJson(vGoal.copyWith(name: 'X').toJson())!.ownerId, 'frere');
      expect(VaultEntry.fromJson(vEntry.toJson())!.ownerId, 'frere');
      expect(vEntry.toJson()['owner'], 'frere');
    });

    test('une voiture garde son propriétaire, même modifiée', () {
      final vCar = Car(
        id: 'c',
        name: 'Clio',
        fuel: CarFuel.values.first,
        firstRegistration: DateTime(2018, 5, 4),
        ownerId: 'frere',
      );

      expect(Car.fromJson(vCar.toJson())!.ownerId, 'frere');
      expect(vCar.copyWith(name: 'Zoé').ownerId, 'frere');
      expect(vCar.copyWith(ownerId: '').ownerId, '');
      expect(Car.fromJson({...vCar.toJson()}..remove('owner'))!.ownerId, '');
    });

    test('sans propriétaire noté, c\'est « moi »', () {
      expect(
        HealthClaim.fromJson({'id': 'c', 'label': 'a', 'date': '2026-12-01', 'paid': 1})!.ownerId,
        '',
      );
      expect(SavingsGoal.fromJson({'id': 'g', 'name': 'a', 'target': 5})!.ownerId, '');
      expect(VaultEntry.fromJson({'id': 'v', 'label': 'a', 'value': 'b'})!.ownerId, '');
    });

    test('ownerForNew et inView', () {
      expect(ownerForNew(const ProfileView.only('frere')), 'frere');
      expect(ownerForNew(const ProfileView.all()), Profile.meId);
      expect(inView(['a', 'b'], const ProfileView.only('x'), (pS) => pS == 'a' ? 'x' : ''), ['a']);
    });
  });
}
