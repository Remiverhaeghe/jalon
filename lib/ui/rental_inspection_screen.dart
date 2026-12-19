import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/rental_inspection.dart';
import '../storage/proof_store.dart';
import 'proof_viewer.dart';

/// Texte d'un état de pièce.
String roomStateText(AppLocalizations pTexts, RoomState pState) => switch (pState) {
  RoomState.good => pTexts.inspectionStateGood,
  RoomState.worn => pTexts.inspectionStateWorn,
  RoomState.damaged => pTexts.inspectionStateDamaged,
};

/// Texte d'un genre d'état des lieux.
String inspectionKindText(AppLocalizations pTexts, InspectionKind pKind) =>
    pKind == InspectionKind.entry ? pTexts.inspectionEntry : pTexts.inspectionExit;

/// Saisie d'un état des lieux : entrée ou sortie, date, locataire, pièces avec leur état, photos.
/// Rend l'état des lieux enregistré, ou null quand on renonce.
class RentalInspectionScreen extends StatefulWidget {
  const RentalInspectionScreen({super.key, required this.inspection, this.proofs});

  final RentalInspection inspection;

  /// Rangement des photos ; sans lui (version web), pas de photo.
  final ProofStore? proofs;

  @override
  State<RentalInspectionScreen> createState() => _RentalInspectionScreenState();
}

class _RentalInspectionScreenState extends State<RentalInspectionScreen> {
  late var _kind = widget.inspection.kind;
  late var _date = widget.inspection.date;
  late final _tenant = TextEditingController(text: widget.inspection.tenant);
  late final _notes = TextEditingController(text: widget.inspection.notes);
  late final _rooms = [
    for (final vRoom in widget.inspection.rooms)
      (
        name: TextEditingController(text: vRoom.name),
        note: TextEditingController(text: vRoom.note),
      ),
  ];
  late final _states = [for (final vRoom in widget.inspection.rooms) vRoom.state];
  late var _photos = [...widget.inspection.photos];

  @override
  void dispose() {
    _tenant.dispose();
    _notes.dispose();
    for (final vRoom in _rooms) {
      vRoom.name.dispose();
      vRoom.note.dispose();
    }
    super.dispose();
  }

  void _addRoom() => setState(() {
    _rooms.add((name: TextEditingController(), note: TextEditingController()));
    _states.add(RoomState.good);
  });

  Future<void> _pickDate() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (vPicked != null) {
      setState(() => _date = vPicked);
    }
  }

  Future<void> _addPhoto(ProofStore pStore) async {
    final vTexts = AppLocalizations.of(context);
    final vSource = await showModalBottomSheet<ProofSource>(
      context: context,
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
                key: Key('inspection-attach-${vPick.name}'),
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
    final vName = await pStore.add(widget.inspection.id, vSource);
    if (vName != null && mounted) {
      setState(() => _photos = [..._photos, vName]);
    }
  }

  RentalInspection _result() => widget.inspection.copyWith(
    kind: _kind,
    date: _date,
    tenant: _tenant.text.trim(),
    notes: _notes.text.trim(),
    photos: _photos,
    rooms: [
      for (final (vAt, vRoom) in _rooms.indexed)
        if (vRoom.name.text.trim().isNotEmpty)
          RoomCheck(
            name: vRoom.name.text.trim(),
            state: _states[vAt],
            note: vRoom.note.text.trim(),
          ),
    ],
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vFormat = DateFormat.yMMMMd(Localizations.localeOf(pContext).toString());
    final vProofs = widget.proofs;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.inspectionTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<InspectionKind>(
            key: const Key('inspection-kind'),
            segments: [
              for (final vKind in InspectionKind.values)
                ButtonSegment(value: vKind, label: Text(inspectionKindText(vTexts, vKind))),
            ],
            selected: {_kind},
            onSelectionChanged: (pSet) => setState(() => _kind = pSet.first),
          ),
          const SizedBox(height: 12),
          ListTile(
            key: const Key('inspection-date'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(vFormat.format(_date)),
            onTap: _pickDate,
          ),
          TextField(
            key: const Key('inspection-tenant'),
            controller: _tenant,
            decoration: InputDecoration(labelText: vTexts.inspectionTenant),
          ),
          const SizedBox(height: 16),
          for (final (vAt, vRoom) in _rooms.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: Key('inspection-room-$vAt'),
                          controller: vRoom.name,
                          decoration: InputDecoration(labelText: vTexts.inspectionRoom),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<RoomState>(
                        key: Key('inspection-state-$vAt'),
                        value: _states[vAt],
                        items: [
                          for (final vState in RoomState.values)
                            DropdownMenuItem(
                              value: vState,
                              child: Text(roomStateText(vTexts, vState)),
                            ),
                        ],
                        onChanged: (pState) =>
                            setState(() => _states[vAt] = pState ?? _states[vAt]),
                      ),
                    ],
                  ),
                  TextField(
                    key: Key('inspection-room-note-$vAt'),
                    controller: vRoom.note,
                    decoration: InputDecoration(labelText: vTexts.inspectionNote),
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('inspection-room-add'),
              onPressed: _addRoom,
              icon: const Icon(Icons.add),
              label: Text(vTexts.inspectionRoomAdd),
            ),
          ),
          TextField(
            key: const Key('inspection-notes'),
            controller: _notes,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(labelText: vTexts.inspectionNotes),
          ),
          if (vProofs != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (vAt, vName) in _photos.indexed)
                  InkWell(
                    key: Key('inspection-photo-$vAt'),
                    onTap: isPdfProof(vName) || vProofs.image(vName) == null
                        ? null
                        : () => Navigator.of(pContext).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ProofViewer(image: vProofs.image(vName)!),
                            ),
                          ),
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: isPdfProof(vName) || vProofs.image(vName) == null
                          ? const Icon(Icons.picture_as_pdf_outlined)
                          : Image(image: vProofs.image(vName)!, fit: BoxFit.cover),
                    ),
                  ),
                IconButton.outlined(
                  key: const Key('inspection-photo-add'),
                  tooltip: vTexts.inspectionPhotoAdd,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  onPressed: () => _addPhoto(vProofs),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('inspection-save'),
            onPressed: () => Navigator.pop(pContext, _result()),
            child: Text(vTexts.inspectionSave),
          ),
        ],
      ),
    );
  }
}
