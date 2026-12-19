import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/incidents.dart';
import '../logic/money.dart';
import '../state/settings_controller.dart';
import '../storage/proof_store.dart';
import 'borne_mark.dart';
import 'incident_dialogs.dart';
import 'proof_viewer.dart';

/// Sinistres : le délai de déclaration à l'assureur, la date de déclaration et l'indemnité reçue à
/// la clôture.
class IncidentsScreen extends StatelessWidget {
  const IncidentsScreen({
    super.key,
    required this.settings,
    this.proofs,
    this.clock = DateTime.now,
  });

  final SettingsController settings;

  /// Rangement des photos ; sans lui (version web), les boutons photo n'apparaissent pas.
  final ProofStore? proofs;
  final DateTime Function() clock;

  DateTime get _today {
    final vNow = clock();

    return DateTime(vNow.year, vNow.month, vNow.day);
  }

  Future<void> _add(BuildContext pContext) async {
    final vChoice = await askIncident(pContext);
    if (vChoice == null) {
      return;
    }
    await settings.setIncidents([
      Incident(
        id: clock().microsecondsSinceEpoch.toString(),
        title: vChoice.title,
        kind: vChoice.kind,
        insurer: vChoice.insurer,
        discoveredOn: _today,
      ),
      ...settings.incidents,
    ]);
  }

  Future<void> _replace(Incident pIncident) => settings.setIncidents([
    for (final vOne in settings.incidents)
      if (vOne.id == pIncident.id) pIncident else vOne,
  ]);

  Future<void> _close(BuildContext pContext, Incident pIncident) async {
    final vCents = await askIncidentClose(pContext);
    if (vCents == null) {
      return;
    }
    await _replace(pIncident.copyWith(closedOn: _today, receivedCents: vCents));
  }

  Future<void> _remove(Incident pIncident) async {
    for (final vName in pIncident.photos) {
      await proofs?.remove(vName);
    }
    await settings.setIncidents([
      for (final vOne in settings.incidents)
        if (vOne.id != pIncident.id) vOne,
    ]);
  }

  /// Prend, choisit ou scanne une pièce et la joint au sinistre.
  Future<void> _addPhoto(BuildContext pContext, Incident pIncident, ProofStore pStore) async {
    final vTexts = AppLocalizations.of(pContext);
    final vSource = await showModalBottomSheet<ProofSource>(
      context: pContext,
      builder: (pSheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (vPick, vIcon, vLabel) in [
              (ProofSource.camera, Icons.photo_camera_outlined, vTexts.proofCamera),
              (ProofSource.gallery, Icons.photo_library_outlined, vTexts.proofGallery),
              (ProofSource.pdf, Icons.picture_as_pdf_outlined, vTexts.proofPdf),
            ])
              ListTile(
                key: Key('incident-attach-${vPick.name}'),
                leading: Icon(vIcon),
                title: Text(vLabel),
                onTap: () => Navigator.pop(pSheet, vPick),
              ),
          ],
        ),
      ),
    );
    if (vSource == null) {
      return;
    }
    final vName = await pStore.add(pIncident.id, vSource);
    if (vName != null) {
      await _replace(pIncident.copyWith(photos: [...pIncident.photos, vName]));
    }
  }

  Widget _thumbs(BuildContext pContext, Incident pIncident, ProofStore pStore) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final (vAt, vName) in pIncident.photos.indexed)
        Builder(
          builder: (pBuilder) {
            final vImage = isPdfProof(vName) ? null : pStore.image(vName);

            return InkWell(
              key: Key('incident-photo-${pIncident.id}-$vAt'),
              onTap: vImage == null
                  ? null
                  : () => Navigator.of(
                      pContext,
                    ).push(MaterialPageRoute<void>(builder: (_) => ProofViewer(image: vImage))),
              child: SizedBox(
                width: 56,
                height: 56,
                child: vImage == null
                    ? const Icon(Icons.picture_as_pdf_outlined)
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image(image: vImage, fit: BoxFit.cover),
                      ),
              ),
            );
          },
        ),
    ],
  );

  String _status(
    AppLocalizations pTexts,
    Incident pIncident,
    DateFormat pFormat,
    String Function(int) pMoney,
  ) {
    final vClosed = pIncident.closedOn;
    if (vClosed != null) {
      return pTexts.incidentClosed(pFormat.format(vClosed), pMoney(pIncident.receivedCents ?? 0));
    }
    final vDeclared = pIncident.declaredOn;
    if (vDeclared != null) {
      return pTexts.incidentDeclared(pFormat.format(vDeclared));
    }
    final vLeft = pIncident.daysLeft(clock())!;
    final vDate = pFormat.format(pIncident.deadline);

    return vLeft < 0 ? pTexts.incidentLate(vDate) : pTexts.incidentDeadline(vDate, vLeft);
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vFormat = DateFormat.yMd(vLanguage);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.incidentsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('incident-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.incidentAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pContext, _) {
          final vIncidents = settings.incidents;
          if (vIncidents.isEmpty) {
            return EmptyNote(
              text: vTexts.incidentsEmpty,
              icon: Icons.report_problem_outlined,
              family: DueFamily.upkeep,
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
            children: [
              for (final vIncident in vIncidents)
                Column(
                  children: [
                    ListTile(
                      key: Key('incident-${vIncident.id}'),
                      title: Text(vIncident.title),
                      subtitle: Text(
                        '${incidentKindText(vTexts, vIncident.kind)}'
                        '${vIncident.insurer.isEmpty ? '' : ' · ${vIncident.insurer}'}\n'
                        '${_status(vTexts, vIncident, vFormat, money)}',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (proofs case final ProofStore vStore)
                            IconButton(
                              key: Key('incident-photo-add-${vIncident.id}'),
                              tooltip: vTexts.incidentPhotoAdd,
                              icon: const Icon(Icons.add_a_photo_outlined),
                              onPressed: () => _addPhoto(pContext, vIncident, vStore),
                            ),
                          if (!vIncident.isDeclared && !vIncident.isClosed)
                            IconButton(
                              key: Key('incident-declare-${vIncident.id}'),
                              tooltip: vTexts.incidentDeclareToday,
                              icon: const Icon(Icons.outgoing_mail),
                              onPressed: () => _replace(vIncident.copyWith(declaredOn: _today)),
                            ),
                          if (!vIncident.isClosed)
                            IconButton(
                              key: Key('incident-close-${vIncident.id}'),
                              tooltip: vTexts.incidentCloseTitle,
                              icon: const Icon(Icons.task_alt),
                              onPressed: () => _close(pContext, vIncident),
                            ),
                          IconButton(
                            key: Key('incident-remove-${vIncident.id}'),
                            tooltip: vTexts.deleteItem,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _remove(vIncident),
                          ),
                        ],
                      ),
                    ),
                    if (proofs case final ProofStore vStore when vIncident.photos.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _thumbs(pContext, vIncident, vStore),
                        ),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
