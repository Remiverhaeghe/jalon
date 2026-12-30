/// Suivi des chèques énergie : à qui chacun est envoyé, ce que les factures en déduisent, et un
/// feu par chèque (vert : tout est utilisé, orange : pas encore tout vu sur une facture, gris : pas
/// encore envoyé).
library;

/// À qui le chèque est remis.
enum ChequeRecipient {
  supplier(checkable: true),
  online(checkable: true),
  fuel(checkable: false),
  landlord(checkable: false),
  home(checkable: false);

  const ChequeRecipient({required this.checkable});

  /// Vrai quand une facture doit montrer la déduction (fournisseur, site en ligne).
  final bool checkable;
}

/// Un chèque envoyé.
class ChequeSent {
  const ChequeSent({required this.to, required this.on});

  final ChequeRecipient to;
  final DateTime on;
}

/// Une déduction vue sur une facture rangée.
class ChequeDeduction {
  const ChequeDeduction({required this.paperId, required this.month, required this.cents});

  final String paperId;
  final DateTime month;
  final int cents;
}

/// Les envois et les déductions connus, rangés dans les réglages.
class ChequeBook {
  const ChequeBook({
    this.sent = const {},
    this.deductions = const [],
    this.amounts = const {},
    this.checks = const {},
  });

  /// Montant de chaque chèque lu sur son courrier, en centimes, par identifiant du papier.
  final Map<String, int> amounts;

  /// Envoi de chaque chèque, par identifiant du papier du chèque.
  final Map<String, ChequeSent> sent;
  final List<ChequeDeduction> deductions;

  /// Résultat du contrôle de cohérence de chaque facture : vrai quand tout concorde.
  final Map<String, bool> checks;

  ChequeBook _copy({
    Map<String, ChequeSent>? pSent,
    List<ChequeDeduction>? pDeductions,
    Map<String, int>? pAmounts,
    Map<String, bool>? pChecks,
  }) => ChequeBook(
    sent: pSent ?? sent,
    deductions: pDeductions ?? deductions,
    amounts: pAmounts ?? amounts,
    checks: pChecks ?? checks,
  );

  ChequeBook withSent(String pPaperId, ChequeSent? pSent) {
    final vNext = {...sent};
    if (pSent == null) {
      vNext.remove(pPaperId);
    } else {
      vNext[pPaperId] = pSent;
    }

    return _copy(pSent: vNext);
  }

  ChequeBook withAmount(String pPaperId, int pCents) =>
      _copy(pAmounts: {...amounts, pPaperId: pCents});

  /// Note le résultat du contrôle d'une facture ; null l'efface.
  ChequeBook withCheck(String pPaperId, bool? pOk) {
    final vNext = {...checks};
    if (pOk == null) {
      vNext.remove(pPaperId);
    } else {
      vNext[pPaperId] = pOk;
    }

    return _copy(pChecks: vNext);
  }

  /// Ajoute (ou remplace, pour la même facture) une déduction.
  ChequeBook withDeduction(ChequeDeduction pOne) =>
      _copy(pDeductions: [...deductions.where((pOld) => pOld.paperId != pOne.paperId), pOne]);

  ChequeBook withoutDeduction(String pPaperId) =>
      _copy(pDeductions: [...deductions.where((pOld) => pOld.paperId != pPaperId)]);

  Map<String, Object?> toJson() => {
    'amounts': amounts,
    'checks': checks,
    'sent': {
      for (final vEntry in sent.entries)
        vEntry.key: {'to': vEntry.value.to.name, 'on': vEntry.value.on.toIso8601String()},
    },
    'deductions': [
      for (final vOne in deductions)
        {'paper': vOne.paperId, 'month': vOne.month.toIso8601String(), 'cents': vOne.cents},
    ],
  };

  static ChequeBook fromJson(Object? pJson) {
    if (pJson is! Map) {
      return const ChequeBook();
    }
    final vSent = <String, ChequeSent>{};
    final vRaw = pJson['sent'];
    if (vRaw is Map) {
      for (final vEntry in vRaw.entries) {
        final vValue = vEntry.value;
        if (vEntry.key is String && vValue is Map) {
          final vTo = ChequeRecipient.values.where((pOne) => pOne.name == vValue['to']);
          final vOn = DateTime.tryParse('${vValue['on']}');
          if (vTo.isNotEmpty && vOn != null) {
            vSent[vEntry.key as String] = ChequeSent(to: vTo.first, on: vOn);
          }
        }
      }
    }
    final vDeductions = <ChequeDeduction>[];
    final vList = pJson['deductions'];
    if (vList is List) {
      for (final vOne in vList) {
        if (vOne is Map && vOne['paper'] is String && vOne['cents'] is int) {
          final vMonth = DateTime.tryParse('${vOne['month']}');
          if (vMonth != null) {
            vDeductions.add(
              ChequeDeduction(
                paperId: vOne['paper'] as String,
                month: vMonth,
                cents: vOne['cents'] as int,
              ),
            );
          }
        }
      }
    }

    final vAmounts = <String, int>{};
    final vAmountsRaw = pJson['amounts'];
    if (vAmountsRaw is Map) {
      for (final vEntry in vAmountsRaw.entries) {
        if (vEntry.key is String && vEntry.value is int) {
          vAmounts[vEntry.key as String] = vEntry.value as int;
        }
      }
    }

    final vChecks = <String, bool>{};
    final vChecksRaw = pJson['checks'];
    if (vChecksRaw is Map) {
      for (final vEntry in vChecksRaw.entries) {
        if (vEntry.key is String && vEntry.value is bool) {
          vChecks[vEntry.key as String] = vEntry.value as bool;
        }
      }
    }

    return ChequeBook(sent: vSent, deductions: vDeductions, amounts: vAmounts, checks: vChecks);
  }
}

/// Le feu d'un chèque.
enum ChequeLight { notSent, sentUnchecked, waiting, partial, used }

/// Où en est un chèque de [pAmountCents] reçu en [pYear].
class ChequeStatus {
  const ChequeStatus({required this.light, required this.usedCents});

  final ChequeLight light;
  final int usedCents;
}

/// Feu d'un chèque : seules les déductions des factures de l'année du chèque et de la suivante comptent.
ChequeStatus chequeStatus({
  required String pPaperId,
  required int pYear,
  required int pAmountCents,
  required ChequeBook pBook,
}) {
  final vSent = pBook.sent[pPaperId];
  if (vSent == null) {
    return const ChequeStatus(light: ChequeLight.notSent, usedCents: 0);
  }
  final vUsed = pBook.deductions
      .where((pOne) => pOne.month.year == pYear || pOne.month.year == pYear + 1)
      .fold<int>(0, (pSum, pOne) => pSum + pOne.cents);
  if (!vSent.to.checkable) {
    return ChequeStatus(light: ChequeLight.sentUnchecked, usedCents: vUsed);
  }
  if (vUsed <= 0) {
    return const ChequeStatus(light: ChequeLight.waiting, usedCents: 0);
  }

  return ChequeStatus(
    light: vUsed >= pAmountCents ? ChequeLight.used : ChequeLight.partial,
    usedCents: vUsed,
  );
}
