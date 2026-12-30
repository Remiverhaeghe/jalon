import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/paper_tree.dart';
import '../logic/papers.dart';
import '../state/papers_controller.dart';
import 'paper_category_text.dart';
import 'paper_text.dart';

/// Les papiers d'une personne : une grille de tuiles (une par sujet, avec le nombre de papiers et un
/// point ambre quand il en manque), une recherche, puis la liste du sujet touché. Sans choix, tout
/// s'affiche tant qu'il y a peu de papiers.
class PaperHub extends StatefulWidget {
  const PaperHub({
    super.key,
    required this.papers,
    required this.missing,
    required this.tile,
    this.controller,
    this.folderId = '',
  });

  final List<Paper> papers;

  /// Les sujets où il manque un papier attendu.
  final Set<PaperCategory> missing;

  /// Dessine la ligne d'un papier (ses boutons d'ouverture, de lecture, de suppression).
  final Widget Function(Paper) tile;

  /// Les papiers du dossier [folderId] : avec lui, on peut en cocher plusieurs pour les archiver,
  /// les ranger dans un autre dossier ou les supprimer d'un coup.
  final PapersController? controller;
  final String folderId;

  bool get canSelect => controller != null;

  List<(String, String)> get _moveTargets => [
    for (final vFolder in controller?.folders ?? const <PaperFolder>[])
      if (vFolder.id != folderId) (vFolder.id, vFolder.name),
  ];

  Future<void> _archive(List<Paper> pPapers) async {
    for (final vPaper in pPapers) {
      await controller!.setPaperArchived(vPaper.id, pArchived: true);
    }
  }

  Future<void> _remove(List<Paper> pPapers) async {
    for (final vPaper in pPapers) {
      await controller!.removePaper(vPaper.id);
    }
  }

  /// Nombre de papiers jusqu'auquel tout s'affiche sans choisir de sujet.
  static const openLimit = 12;

  @override
  State<PaperHub> createState() => _PaperHubState();
}

class _PaperHubState extends State<PaperHub> {
  PaperCategory? _selected;
  var _query = '';
  var _selecting = false;
  final _picked = <String>{};

  bool _matches(AppLocalizations pTexts, Paper pPaper) {
    final vText = [
      paperKindLabel(pTexts, pPaper.kind),
      paperCategoryName(pTexts, paperCategory(pPaper.kind)),
      '${pPaper.period.year}',
      pPaper.bank ?? '',
      pPaper.account ?? '',
    ].join(' ').toLowerCase();

    return _query.toLowerCase().split(' ').where((pWord) => pWord.isNotEmpty).every(vText.contains);
  }

  /// La ligne d'un papier : la ligne habituelle, ou une case à cocher en mode sélection.
  Widget _row(AppLocalizations pTexts, Paper pPaper) => _selecting
      ? CheckboxListTile(
          key: Key('pick-${pPaper.id}'),
          dense: true,
          value: _picked.contains(pPaper.id),
          title: Text(
            '${paperKindLabel(pTexts, pPaper.kind)} '
            '${periodText(Localizations.localeOf(context).languageCode, pPaper.period, pPaper.kind.cadence)}',
          ),
          onChanged: (pOn) => setState(() {
            if (pOn ?? false) {
              _picked.add(pPaper.id);
            } else {
              _picked.remove(pPaper.id);
            }
          }),
        )
      : widget.tile(pPaper);

  List<Paper> get _chosen => [
    for (final vPaper in widget.papers)
      if (_picked.contains(vPaper.id)) vPaper,
  ];

  Future<void> _run(Future<void> Function(List<Paper>)? pAction) async {
    final vChosen = _chosen;
    if (pAction == null || vChosen.isEmpty) {
      return;
    }
    await pAction(vChosen);
    if (mounted) {
      setState(() {
        _picked.clear();
        _selecting = false;
      });
    }
  }

  Future<void> _move(AppLocalizations pTexts) async {
    final vTarget = await showModalBottomSheet<String>(
      context: context,
      builder: (pSheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (vId, vName) in widget._moveTargets)
              ListTile(
                key: Key('move-to-$vId'),
                leading: const Icon(Icons.folder_outlined),
                title: Text(vName),
                onTap: () => Navigator.pop(pSheet, vId),
              ),
          ],
        ),
      ),
    );
    if (vTarget != null) {
      await _run(
        (pPapers) => widget.controller!.movePapers({for (final v in pPapers) v.id}, vTarget),
      );
    }
  }

  Future<void> _delete(AppLocalizations pTexts) async {
    final vCount = _picked.length;
    final vOk = await showDialog<bool>(
      context: context,
      builder: (pDialog) => AlertDialog(
        content: Text(pTexts.selectDeleteAsk(vCount)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(pDialog, false),
            child: Text(pTexts.papersCancel),
          ),
          FilledButton(
            key: const Key('pick-delete-ok'),
            onPressed: () => Navigator.pop(pDialog, true),
            child: Text(pTexts.papersDeletePaper),
          ),
        ],
      ),
    );
    if (vOk ?? false) {
      await _run(widget._remove);
    }
  }

  Widget _selectionBar(AppLocalizations pTexts) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      children: [
        IconButton(
          key: const Key('pick-all'),
          icon: const Icon(Icons.select_all),
          tooltip: pTexts.selectAll,
          onPressed: () => setState(() => _picked.addAll(widget.papers.map((pOne) => pOne.id))),
        ),
        Expanded(child: Text(pTexts.selectedCount(_picked.length), key: const Key('pick-count'))),
        IconButton(
          key: const Key('pick-archive'),
          icon: const Icon(Icons.inventory_2_outlined),
          tooltip: pTexts.selectArchive,
          onPressed: _picked.isEmpty ? null : () => _run(widget._archive),
        ),
        if (widget._moveTargets.isNotEmpty)
          IconButton(
            key: const Key('pick-move'),
            icon: const Icon(Icons.drive_file_move_outlined),
            tooltip: pTexts.selectMove,
            onPressed: _picked.isEmpty ? null : () => _move(pTexts),
          ),
        IconButton(
          key: const Key('pick-delete'),
          icon: const Icon(Icons.delete_outline),
          tooltip: pTexts.selectDelete,
          onPressed: _picked.isEmpty ? null : () => _delete(pTexts),
        ),
      ],
    ),
  );

  Widget _branch(BuildContext pContext, AppLocalizations pTexts, PaperCategoryBranch pBranch) {
    final vStyle = Theme.of(pContext).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final vKind in pBranch.kinds) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              '${paperKindLabel(pTexts, vKind.kind)} (${vKind.count})',
              key: Key('tree-kind-${vKind.kind.name}'),
              style: vStyle.titleSmall,
            ),
          ),
          for (final vYear in vKind.years) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                '${vYear.year}',
                key: Key('tree-year-${vKind.kind.name}-${vYear.year}'),
                style: vStyle.labelMedium,
              ),
            ),
            for (final vPaper in vYear.papers) _row(pTexts, vPaper),
          ],
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vTree = buildPaperTree(widget.papers);
    final vSearching = _query.trim().isNotEmpty;
    final vShown = [
      for (final vBranch in vTree)
        if (_selected == null || vBranch.category == _selected) vBranch,
    ];

    return Column(
      key: const Key('paper-hub'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            key: const Key('paper-search'),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: vTexts.paperSearchHint,
              isDense: true,
            ),
            onChanged: (pValue) => setState(() => _query = pValue),
          ),
        ),
        if (widget.canSelect)
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              key: const Key('pick-toggle'),
              icon: Icon(_selecting ? Icons.close : Icons.checklist),
              tooltip: vTexts.selectPapers,
              onPressed: () => setState(() {
                _selecting = !_selecting;
                _picked.clear();
              }),
            ),
          ),
        if (_selecting) _selectionBar(vTexts),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final vBranch in vTree)
                _CategoryTile(
                  key: Key('hub-${vBranch.category.name}'),
                  category: vBranch.category,
                  count: vBranch.count,
                  missing: widget.missing.contains(vBranch.category),
                  selected: _selected == vBranch.category,
                  onTap: () => setState(
                    () => _selected = _selected == vBranch.category ? null : vBranch.category,
                  ),
                ),
            ],
          ),
        ),
        if (vSearching)
          for (final vPaper in [
            for (final vOne in widget.papers)
              if (_matches(vTexts, vOne)) vOne,
          ]..sort((pA, pB) => pB.period.compareTo(pA.period)))
            _row(vTexts, vPaper)
        else if (_selected != null || widget.papers.length <= PaperHub.openLimit)
          for (final vBranch in vShown) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  Icon(paperCategoryIcon(vBranch.category), size: 20),
                  const SizedBox(width: 8),
                  Text(
                    paperCategoryName(vTexts, vBranch.category),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            _branch(pContext, vTexts, vBranch),
          ]
        else
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(vTexts.paperHubPick, key: const Key('paper-hub-pick')),
          ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    super.key,
    required this.category,
    required this.count,
    required this.missing,
    required this.selected,
    required this.onTap,
  });

  final PaperCategory category;
  final int count;
  final bool missing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;

    return SizedBox(
      width: 108,
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? vScheme.primary : Colors.transparent, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CircleAvatar(
                      backgroundColor: vScheme.primaryContainer,
                      child: Icon(paperCategoryIcon(category), color: vScheme.onPrimaryContainer),
                    ),
                    if (missing)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          key: Key('hub-missing-${category.name}'),
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: Colors.amber,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('$count', style: Theme.of(pContext).textTheme.titleLarge),
                Text(
                  paperCategoryName(vTexts, category),
                  textAlign: TextAlign.center,
                  style: Theme.of(pContext).textTheme.labelSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
