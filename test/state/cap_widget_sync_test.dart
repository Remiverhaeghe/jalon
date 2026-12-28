import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/money.dart';
import 'package:jalon/logic/month_cap.dart';
import 'package:jalon/state/cap_widget_sync.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/widget_store.dart';

void main() {
  test('le fichier du widget suit le cap, le masquage, et n\'est écrit que s\'il change', () async {
    addTearDown(() => hideAmounts = false);
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vStore = MemoryWidgetStore();
    syncCapWidget(vSettings, vStore, pClock: () => DateTime(2026, 12, 22));
    await Future<void>.delayed(Duration.zero);

    expect(vStore.last, {'v': 1});
    final vFirst = vStore.writes;

    await vSettings.setRawSetting(
      monthCapKey,
      MonthCap(month: DateTime(2026, 12), perDayCents: 4200, daysLeft: 9).toJson(),
    );
    await Future<void>.delayed(Duration.zero);
    expect(vStore.last!['perDayCents'], 4200);

    await vSettings.setAmountsHidden(pOn: true);
    await Future<void>.delayed(Duration.zero);
    expect(vStore.last, {'v': 1, 'hidden': true});

    final vBefore = vStore.writes;
    await vSettings.setRawSetting('autre', 1);
    await Future<void>.delayed(Duration.zero);
    expect(vStore.writes, vBefore);
    expect(vBefore, greaterThan(vFirst));
  });
}
