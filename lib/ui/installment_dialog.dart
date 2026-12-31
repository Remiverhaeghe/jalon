import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/tax_installment.dart';
import '../logic/tax_notice.dart';

/// Acompte noté et taux de prélèvement du foyer.
typedef InstallmentChoice = ({
  int cents,
  double rate,
  double spouseRate,
  double spouseShare,
  int incomeCents,
  double parts,
});

/// Demande l'acompte mensuel du prélèvement à la source, pré-rempli avec [pCents], et le taux de
/// prélèvement [pRate] (en pourcent) qui sert à l'estimer d'après [pBaseCents], le revenu imposable
/// annuel des loyers. Renvoie null quand on renonce ou que la saisie est inutilisable ; 0 retire
/// l'acompte.
Future<InstallmentChoice?> askInstallment(
  BuildContext pContext, {
  required int pCents,
  required double pRate,
  required int pBaseCents,
  double pSpouseRate = 0,
  double pSpouseShare = 0,
  int pIncomeCents = 0,
  double pParts = 0,
  Future<String?> Function()? pReadPhoto,
}) => showDialog<InstallmentChoice>(
  context: pContext,
  builder: (_) => _InstallmentDialog(
    cents: pCents,
    rate: pRate,
    baseCents: pBaseCents,
    spouseRate: pSpouseRate,
    spouseShare: pSpouseShare,
    incomeCents: pIncomeCents,
    parts: pParts,
    readPhoto: pReadPhoto,
  ),
);

String _plain(int pCents) => (pCents / 100).toStringAsFixed(2).replaceAll('.', ',');

double? _parseRate(String pText) {
  final vText = pText.trim().replaceAll(',', '.').replaceAll('%', '');

  return vText.isEmpty ? 0 : double.tryParse(vText);
}

class _InstallmentDialog extends StatefulWidget {
  const _InstallmentDialog({
    required this.cents,
    required this.rate,
    required this.baseCents,
    required this.spouseRate,
    required this.spouseShare,
    required this.incomeCents,
    required this.parts,
    this.readPhoto,
  });

  final int cents;
  final double rate;
  final int baseCents;
  final double spouseRate;
  final double spouseShare;
  final int incomeCents;
  final double parts;

  /// Photo de l'avis d'impôt lue sur le téléphone ; absente, pas de bouton.
  final Future<String?> Function()? readPhoto;

  @override
  State<_InstallmentDialog> createState() => _InstallmentDialogState();
}

class _InstallmentDialogState extends State<_InstallmentDialog> {
  late final _amount = TextEditingController(text: widget.cents == 0 ? '' : _plain(widget.cents));
  late final _rate = TextEditingController(
    text: widget.rate == 0 ? '' : widget.rate.toString().replaceAll('.', ','),
  );

  late final _spouseRate = TextEditingController(
    text: widget.spouseRate == 0 ? '' : widget.spouseRate.toString().replaceAll('.', ','),
  );
  late final _spouseShare = TextEditingController(
    text: widget.spouseShare == 0 ? '' : widget.spouseShare.toString().replaceAll('.', ','),
  );

  late int _incomeCents = widget.incomeCents;
  late double _parts = widget.parts;
  String? _photoMessage;

  /// Photo de l'avis : le taux lu remplit le champ, à vérifier.
  Future<void> _fromPhoto(AppLocalizations pTexts) async {
    final vText = await widget.readPhoto!();
    if (!mounted || vText == null) {
      return;
    }
    final vFigures = readTaxNotice(vText);
    final vRate = vFigures.rate;
    setState(() {
      _incomeCents = vFigures.incomeCents ?? _incomeCents;
      _parts = vFigures.parts ?? _parts;
      if (vRate == null) {
        _photoMessage = pTexts.yearBudgetRatePhotoNone;

        return;
      }
      _rate.text = vRate.toString().replaceAll('.', ',');
      _photoMessage = pTexts.yearBudgetRatePhotoRead;
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    _rate.dispose();
    _spouseRate.dispose();
    _spouseShare.dispose();
    super.dispose();
  }

  int get _estimate => installmentEstimate(
    widget.baseCents,
    _parseRate(_rate.text) ?? 0,
    pSpouseRate: _parseRate(_spouseRate.text) ?? 0,
    pSpouseSharePercent: _parseRate(_spouseShare.text) ?? 0,
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.yearBudgetInstallmentTitle),
      content: SingleChildScrollView(
        child: ListenableBuilder(
          listenable: Listenable.merge([_rate, _spouseRate, _spouseShare]),
          builder: (pContext, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('installment-amount'),
                controller: _amount,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: vTexts.receiptAmountField,
                  helperText: vTexts.yearBudgetInstallmentHelp,
                  helperMaxLines: 3,
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              TextField(
                key: const Key('installment-rate'),
                controller: _rate,
                decoration: InputDecoration(
                  labelText: vTexts.yearBudgetRate,
                  helperText: vTexts.yearBudgetRateHelp,
                  helperMaxLines: 3,
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              if (widget.readPhoto != null)
                TextButton.icon(
                  key: const Key('installment-photo'),
                  onPressed: () => _fromPhoto(vTexts),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(vTexts.yearBudgetRatePhoto),
                ),
              if (_photoMessage case final String vMessage)
                Text(vMessage, key: const Key('installment-photo-message')),
              TextField(
                key: const Key('installment-spouse-rate'),
                controller: _spouseRate,
                decoration: InputDecoration(labelText: vTexts.yearBudgetSpouseRate),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              TextField(
                key: const Key('installment-spouse-share'),
                controller: _spouseShare,
                decoration: InputDecoration(
                  labelText: vTexts.yearBudgetSpouseShare,
                  helperText: vTexts.yearBudgetSpouseHelp,
                  helperMaxLines: 3,
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              if (_estimate > 0)
                TextButton(
                  key: const Key('installment-use'),
                  onPressed: () => setState(() => _amount.text = _plain(_estimate)),
                  child: Text(
                    vTexts.yearBudgetUseEstimate(
                      formatMoney(
                        _estimate,
                        pLanguage: Localizations.localeOf(pContext).languageCode,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('installment-save'),
          onPressed: () {
            final vText = _amount.text.trim();
            final vCents = vText.isEmpty ? 0 : parseCents(vText);
            final vRate = _parseRate(_rate.text);
            final vSpouseRate = _parseRate(_spouseRate.text);
            final vSpouseShare = _parseRate(_spouseShare.text);
            Navigator.of(pContext).pop(
              vCents == null || vRate == null || vSpouseRate == null || vSpouseShare == null
                  ? null
                  : (
                      cents: vCents,
                      rate: vRate,
                      spouseRate: vSpouseRate,
                      spouseShare: vSpouseShare,
                      incomeCents: _incomeCents,
                      parts: _parts,
                    ),
            );
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
