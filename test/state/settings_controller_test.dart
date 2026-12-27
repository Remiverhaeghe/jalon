import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/custom_categories.dart';
import 'package:jalon/logic/money.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/declaration_checklist.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/state/tax_notice_settings.dart';
import 'package:jalon/storage/settings_store.dart';

void main() {
  profilesTests();
  test('masquer les montants se range, se relit et change l\'affichage', () async {
    addTearDown(() => hideAmounts = false);
    final vStore = MemorySettingsStore();
    final vSettings = SettingsController(vStore);
    await vSettings.load();
    expect(vSettings.amountsHidden, isFalse);

    await vSettings.setAmountsHidden(pOn: true);
    expect(vSettings.amountsHidden, isTrue);
    expect(formatMoney(100), '••• €');

    hideAmounts = false;
    final vAgain = SettingsController(vStore);
    await vAgain.load();
    expect(vAgain.amountsHidden, isTrue);
    expect(formatMoney(100), '••• €');
  });
  group('code d\'ouverture', () {
    var vNow = DateTime(2026, 12, 7, 10);

    SettingsController make(MemorySettingsStore pStore) =>
        SettingsController(pStore, clock: () => vNow, pinIterations: 1000);

    setUp(() => vNow = DateTime(2026, 12, 7, 10));

    test('sans code, rien n\'est demandé', () async {
      final vSettings = make(MemorySettingsStore());
      await vSettings.load();

      expect(vSettings.hasPin, isFalse);
      expect(await vSettings.tryPin('0000'), PinResult.ok);
    });

    test(
      'un code invalide est refusé, un code valide est rangé sans être écrit en clair',
      () async {
        final vStore = MemorySettingsStore();
        final vSettings = make(vStore);

        expect(await vSettings.setPin('12'), isFalse);
        expect(vSettings.hasPin, isFalse);
        expect(await vSettings.setPin('4821'), isTrue);

        expect(vSettings.hasPin, isTrue);
        expect(vStore.saved['pin'], isNot('4821'));
        expect(await vSettings.tryPin('4821'), PinResult.ok);
        expect(await vSettings.tryPin('1111'), PinResult.wrong);
      },
    );

    test('le thème et le code se rangent ensemble sans s\'effacer', () async {
      final vStore = MemorySettingsStore();
      final vSettings = make(vStore);
      await vSettings.setPin('4821');
      await vSettings.setThemeMode(ThemeMode.dark);

      final vAgain = make(vStore);
      await vAgain.load();

      expect(vAgain.hasPin, isTrue);
      expect(vAgain.themeMode, ThemeMode.dark);
      expect(await vAgain.tryPin('4821'), PinResult.ok);
    });

    test('cinq échecs imposent une attente, qui passe avec le temps', () async {
      final vSettings = make(MemorySettingsStore());
      await vSettings.setPin('4821');

      for (var vTry = 0; vTry < 5; vTry++) {
        expect(await vSettings.tryPin('0000'), PinResult.wrong);
      }

      expect(vSettings.waitSeconds, greaterThan(0));
      expect(await vSettings.tryPin('4821'), PinResult.waiting);

      vNow = vNow.add(const Duration(seconds: 31));

      expect(vSettings.waitSeconds, 0);
      expect(await vSettings.tryPin('4821'), PinResult.ok);
    });

    test('fermer l\'appli ne remet pas les échecs à zéro', () async {
      final vStore = MemorySettingsStore();
      final vSettings = make(vStore);
      await vSettings.setPin('4821');
      for (var vTry = 0; vTry < 5; vTry++) {
        await vSettings.tryPin('0000');
      }

      final vAgain = make(vStore);
      await vAgain.load();

      expect(vAgain.waitSeconds, greaterThan(0));
    });

    test('un bon code remet les échecs à zéro', () async {
      final vStore = MemorySettingsStore();
      final vSettings = make(vStore);
      await vSettings.setPin('4821');
      await vSettings.tryPin('0000');
      await vSettings.tryPin('4821');

      expect(vStore.saved.containsKey('pinFails'), isFalse);
    });

    test('retirer le code le supprime des réglages', () async {
      final vStore = MemorySettingsStore();
      final vSettings = make(vStore);
      await vSettings.setPin('4821');

      await vSettings.clearPin();

      expect(vSettings.hasPin, isFalse);
      expect(vStore.saved.containsKey('pin'), isFalse);
    });
  });

  test(
    'une famille de dépenses à soi se garde, se sauvegarde et oublie ses choix en partant',
    () async {
      final vStore = MemorySettingsStore();
      final vSettings = SettingsController(vStore);
      await vSettings.load();
      addTearDown(() => applyCustomCategories(const []));
      await vSettings.setCustomCategory(
        StatementCategory.custom1,
        const CustomCategory(slot: StatementCategory.custom1, name: 'Chat', words: ['veto']),
      );
      await vSettings.setStatementRule('clinique', StatementCategory.custom1);
      await vSettings.setStatementBudget(StatementCategory.custom1, 5000);

      final vReload = SettingsController(vStore);
      await vReload.load();
      expect(vReload.customCategories.single.name, 'Chat');
      expect(customCategoryName(StatementCategory.custom1), 'Chat');
      expect(SettingsController.backupKeys, contains('customCategories'));

      await vReload.setCustomCategory(StatementCategory.custom1, null);
      expect(vReload.customCategories, isEmpty);
      expect(vReload.statementRules, isEmpty);
      expect(vReload.statementBudgets, isEmpty);
      expect(customCategoryName(StatementCategory.custom1), isNull);
    },
  );

  test('sans réglage rangé, le thème suit le téléphone', () async {
    final vSettings = SettingsController(MemorySettingsStore());

    await vSettings.load();

    expect(vSettings.themeMode, ThemeMode.system);
  });

  test('le thème choisi est rangé puis retrouvé', () async {
    final vStore = MemorySettingsStore();
    final vSettings = SettingsController(vStore);

    await vSettings.setThemeMode(ThemeMode.dark);
    final vAgain = SettingsController(vStore);
    await vAgain.load();

    expect(vStore.saved, {'theme': 'dark'});
    expect(vAgain.themeMode, ThemeMode.dark);
  });

  test('un thème inconnu dans le fichier redonne celui du téléphone', () async {
    final vSettings = SettingsController(MemorySettingsStore({'theme': 'violet'}));

    await vSettings.load();

    expect(vSettings.themeMode, ThemeMode.system);
  });

  test('un rangement qui échoue garde le choix pour la session', () async {
    final vSettings = SettingsController(_BrokenSettingsStore());

    await vSettings.setThemeMode(ThemeMode.light);

    expect(vSettings.themeMode, ThemeMode.light);
  });

  test('la pause des rappels se garde, et se retire', () async {
    final vStore = MemorySettingsStore();
    final vSettings = SettingsController(vStore);
    await vSettings.load();
    expect(vSettings.pausedUntil, isNull);

    await vSettings.setPausedUntil(DateTime(2026, 12, 24, 15));

    final vAgain = SettingsController(vStore);
    await vAgain.load();
    expect(vAgain.pausedUntil, DateTime(2026, 12, 24));

    await vAgain.setPausedUntil(null);

    expect(vAgain.pausedUntil, isNull);
  });

  test('le délai de relance vaut 15 jours tant qu\'on n\'en choisit pas un autre', () async {
    final vStore = MemorySettingsStore();
    final vSettings = SettingsController(vStore);
    await vSettings.load();
    expect(vSettings.followUpDays, 15);

    await vSettings.setFollowUpDays(7);

    final vAgain = SettingsController(vStore);
    await vAgain.load();
    expect(vAgain.followUpDays, 7);
    expect(SettingsController.backupKeys, contains('followUpDays'));
  });

  test(
    'la notification de relance est active tant qu\'on ne la coupe pas, et se sauvegarde',
    () async {
      final vStore = MemorySettingsStore();
      final vSettings = SettingsController(vStore);
      await vSettings.load();
      expect(vSettings.followUpNotify, isTrue);

      await vSettings.setFollowUpNotify(pOn: false);

      final vAgain = SettingsController(vStore);
      await vAgain.load();
      expect(vAgain.followUpNotify, isFalse);
      expect(SettingsController.backupKeys, contains('followUpNotify'));
    },
  );
}

class _BrokenSettingsStore implements SettingsStore {
  @override
  Future<Map<String, Object?>> load() async => {};

  @override
  Future<void> save(Map<String, Object?> pSettings) async => throw StateError('disque plein');
}

void profilesTests() {
  test('la liste avant de déclarer se garde et part dans la sauvegarde', () async {
    final vStore = MemorySettingsStore();
    final vSettings = SettingsController(vStore);
    await vSettings.load();
    await vSettings.setDeclarationCheck(2026, DeclarationStep.notice, pChecked: true);
    final vAgain = SettingsController(vStore);
    await vAgain.load();

    expect(vAgain.declarationChecks(2026), {DeclarationStep.notice});
    expect(SettingsController.backupKeys, contains('declChecks'));
  });

  test(
    'les proches et le profil montré se rangent, et un proche retiré rend la main à « moi »',
    () async {
      final vStore = MemorySettingsStore();
      final vSettings = SettingsController(vStore);
      await vSettings.load();
      expect(vSettings.profileView.ownerId, Profile.meId);

      await vSettings.setProfile(const Profile(id: 'frere', name: 'Frère'));
      await vSettings.setProfile(const Profile(id: 'frere', name: 'Mon frère'));
      await vSettings.setProfileView(const ProfileView.only('frere'));

      final vAgain = SettingsController(vStore);
      await vAgain.load();
      expect(vAgain.profiles.single.name, 'Mon frère');
      expect(vAgain.profileView.ownerId, 'frere');
      expect(SettingsController.backupKeys, contains('profiles'));
      expect(SettingsController.backupKeys, isNot(contains('profileView')));

      await vAgain.removeProfile('frere');
      expect(vAgain.profiles, isEmpty);
      expect(vAgain.profileView.ownerId, Profile.meId);
    },
  );
  test(
    'l\'acompte mensuel se garde, ne descend pas sous zéro et part dans la sauvegarde',
    () async {
      final vStore = MemorySettingsStore();
      final vSettings = SettingsController(vStore);
      await vSettings.load();

      expect(vSettings.taxInstallmentCents, 0);

      await vSettings.setTaxInstallmentCents(8000);
      final vAgain = SettingsController(vStore);
      await vAgain.load();

      expect(vAgain.taxInstallmentCents, 8000);
      expect(SettingsController.backupKeys, contains('taxInstallment'));

      await vAgain.setTaxInstallmentCents(-5);
      await vAgain.setTaxRatePercent(11.5);

      expect(vAgain.taxInstallmentCents, 0);
      expect(vAgain.taxRatePercent, 11.5);
      expect(SettingsController.backupKeys, contains('taxRate'));

      await vAgain.setTaxRatePercent(-1);

      expect(vAgain.taxRatePercent, 0);
    },
  );
  test('le taux du conjoint et sa part des loyers se gardent et restent bornés', () async {
    final vStore = MemorySettingsStore();
    final vSettings = SettingsController(vStore);
    await vSettings.load();

    expect(vSettings.taxRateSpousePercent, 0);
    expect(vSettings.taxSpouseSharePercent, 0);

    await vSettings.setTaxSpouse(pRate: 20, pSharePercent: 50);
    final vAgain = SettingsController(vStore);
    await vAgain.load();

    expect(vAgain.taxRateSpousePercent, 20);
    expect(vAgain.taxSpouseSharePercent, 50);
    expect(SettingsController.backupKeys, containsAll(['taxRateSpouse', 'taxSpouseShare']));

    await vAgain.setTaxSpouse(pRate: -3, pSharePercent: 250);

    expect(vAgain.taxRateSpousePercent, 0);
    expect(vAgain.taxSpouseSharePercent, 100);
  });
}
