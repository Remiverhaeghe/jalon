import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/logic/quotes.dart';
import 'package:jalon/logic/real_worth.dart';
import 'package:jalon/net/quote_link.dart';
import 'package:jalon/state/holding_costs_store.dart';
import 'package:jalon/state/holdings_store.dart';
import 'package:jalon/state/quotes_runner.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';

import '../support/fakes.dart';

class _FakeQuotes implements QuoteLink {
  _FakeQuotes(this.answers);

  final Map<String, Quote?> answers;
  final asked = <String>[];
  String? savedKey;

  @override
  Future<bool> hasKey() async => savedKey != null;

  @override
  Future<void> saveKey(String pKey) async => savedKey = pKey;

  @override
  Future<Quote?> fetch(String pTicker) async {
    asked.add(pTicker);

    return answers[pTicker];
  }
}

Future<SettingsController> _settings() async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  for (final vId in ['a', 'b', 'c']) {
    await vSettings.setHolding(
      Holding(
        id: vId,
        name: 'Titre $vId',
        kind: HoldingKind.blocked,
        cents: 1000,
        place: HoldingPlace.stocks,
      ),
    );
    await vSettings.setHoldingCosts(
      HoldingCosts(holdingId: vId, ticker: 'T$vId', sharesMilli: 2000),
    );
  }

  return vSettings;
}

void main() {
  test('éteints au départ, les cours ne contactent rien', () async {
    final vSettings = await _settings();
    final vLink = _FakeQuotes({});

    final vRun = await refreshQuotes(vSettings, vLink, fixedNow);

    expect(vLink.asked, isEmpty);
    expect(vRun.updated, 0);
  });

  test('un cours en euros met la valeur à jour, une autre devise ou un échec la laisse', () async {
    final vSettings = await _settings();
    await vSettings.setQuotesEnabled(true);
    final vLink = _FakeQuotes({
      'Ta': const Quote(priceCents: 5000, currency: 'EUR'),
      'Tb': const Quote(priceCents: 5000, currency: 'USD'),
    });

    final vRun = await refreshQuotes(vSettings, vLink, fixedNow);

    expect((vRun.updated, vRun.skipped, vRun.failed), (1, 1, 1));
    expect(vSettings.holdings.firstWhere((pOne) => pOne.id == 'a').cents, 10000);
    expect(vSettings.holdings.firstWhere((pOne) => pOne.id == 'b').cents, 1000);
    expect(vSettings.netWorthHistory.last.netCents, 12000);
  });
}
