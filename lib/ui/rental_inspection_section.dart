import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/rental.dart';
import '../logic/rental_inspection.dart';
import '../logic/text_pdf.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/proof_store.dart';
import 'rental_inspection_screen.dart';

/// Lignes de la fiche PDF d'un état des lieux ; une ligne qui commence par « # » est un intertitre.
List<String> inspectionPdfLines(
  AppLocalizations pTexts,
  RentalInspection pInspection,
  RentalInspection? pEntry,
  String pLocale,
) {
  final vDate = DateFormat.yMMMMd(pLocale);
  final rLines = <String>[
    '# ${inspectionKindText(pTexts, pInspection.kind)} · ${vDate.format(pInspection.date)}',
    if (pInspection.tenant.isNotEmpty) pTexts.inspectionPdfTenant(pInspection.tenant),
    '',
    for (final vRoom in pInspection.rooms)
      '${vRoom.name} : ${roomStateText(pTexts, vRoom.state)}'
          '${vRoom.note.isEmpty ? '' : ' · ${vRoom.note}'}',
  ];
  if (pInspection.notes.isNotEmpty) {
    rLines
      ..add('')
      ..add(pInspection.notes);
  }
  if (pEntry != null && pInspection.kind == InspectionKind.exit) {
    final vWorse = worsenedRooms(pEntry, pInspection);
    rLines
      ..add('')
      ..add('# ${pTexts.inspectionPdfCompare(vDate.format(pEntry.date))}')
      ..addAll(
        vWorse.isEmpty
            ? [pTexts.inspectionNoChange]
            : [
                for (final vRoom in vWorse)
                  '${vRoom.name} : ${roomStateText(pTexts, vRoom.state)}'
                      '${vRoom.note.isEmpty ? '' : ' · ${vRoom.note}'}',
              ],
      );
  }
  rLines
    ..add('')
    ..add(pTexts.inspectionPdfSign);

  return rLines;
}

/// Les états des lieux d'un logement : entrée et sortie, pièce par pièce, avec photos, comparés
/// pour voir ce qui s'est dégradé, et partageables en PDF.
class RentalInspectionSection extends StatelessWidget {
  const RentalInspectionSection({
    super.key,
    required this.settings,
    required this.unit,
    required this.now,
    required this.sharer,
    this.proofs,
  });

  final SettingsController settings;
  final RentalUnit unit;
  final DateTime now;
  final FileSharer sharer;
  final ProofStore? proofs;

  RentalData get _data => settings.rental;

  Future<void> _edit(BuildContext pContext, RentalInspection pInspection) async {
    final vResult = await Navigator.of(pContext).push<RentalInspection>(
      MaterialPageRoute(
        builder: (_) => RentalInspectionScreen(inspection: pInspection, proofs: proofs),
      ),
    );
    if (vResult != null) {
      await settings.setRental(_data.withInspection(vResult));
    }
  }

  Future<void> _add(BuildContext pContext) {
    final vLease = currentTenant();

    return _edit(
      pContext,
      RentalInspection(
        id: now.microsecondsSinceEpoch.toString(),
        unitId: unit.id,
        kind: InspectionKind.entry,
        date: DateTime(now.year, now.month, now.day),
        tenant: vLease,
      ),
    );
  }

  /// Nom du locataire du bail le plus récent du logement, pour préremplir.
  String currentTenant() {
    final vLeases = _data.leases.where((pLease) => pLease.unitId == unit.id).toList()
      ..sort((pA, pB) => pB.start.compareTo(pA.start));

    return vLeases.isEmpty ? '' : vLeases.first.tenant;
  }

  Future<void> _share(BuildContext pContext, RentalInspection pInspection) async {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vEntry = pInspection.kind == InspectionKind.exit
        ? entryFor(_data.inspections, pInspection)
        : null;
    final vBytes = await buildTextPdf(
      vTexts.inspectionPdfTitle(unit.name),
      inspectionPdfLines(vTexts, pInspection, vEntry, vLocale),
    );
    await sharer.shareBytes(
      'etat-des-lieux-${pInspection.kind.name}-${pInspection.id}.pdf',
      vBytes,
      pMime: 'application/pdf',
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vFormat = DateFormat.yMd(Localizations.localeOf(pContext).toString());
    final vAll = _data.inspectionsOf(unit.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final vOne in vAll)
          ListTile(
            key: Key('inspection-${vOne.id}'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(
              vOne.kind == InspectionKind.entry ? Icons.login_outlined : Icons.logout_outlined,
            ),
            title: Text(
              vTexts.inspectionRow(
                inspectionKindText(vTexts, vOne.kind),
                vFormat.format(vOne.date),
                vOne.rooms.length,
              ),
            ),
            subtitle: switch (vOne.kind == InspectionKind.exit ? entryFor(vAll, vOne) : null) {
              final RentalInspection vEntry
                  when worsenedRooms(vEntry, vOne).isNotEmpty =>
                Text(vTexts.inspectionWorse(worsenedRooms(vEntry, vOne).length)),
              _ => null,
            },
            trailing: IconButton(
              key: Key('inspection-share-${vOne.id}'),
              tooltip: vTexts.inspectionPdf,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: () => _share(pContext, vOne),
            ),
            onTap: () => _edit(pContext, vOne),
          ),
        TextButton.icon(
          key: Key('inspection-add-${unit.id}'),
          onPressed: () => _add(pContext),
          icon: const Icon(Icons.fact_check_outlined),
          label: Text(vTexts.inspectionAdd),
        ),
      ],
    );
  }
}
