import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/search.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../storage/paper_store.dart';
import 'folder_screen.dart';
import 'item_detail_screen.dart';
import 'paper_text.dart';

/// Recherche dans tout Jalon : éléments, dossiers, papiers (texte de leur photo compris) et
/// à-faire, au même endroit.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.items, this.papers});

  final ItemsController items;
  final PapersController? papers;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  var _query = '';

  /// Types de résultat gardés ; vide veut dire tous.
  final _kinds = <SearchKind>{};

  /// Texte lu sur la photo de chaque papier, par identifiant de papier.
  final _texts = <String, String>{};

  @override
  void initState() {
    super.initState();
    _loadTexts();
  }

  /// Charge le texte des photos de papiers, une à une : celles jamais lues le sont ici, une seule
  /// fois, et les résultats se complètent au fur et à mesure.
  Future<void> _loadTexts() async {
    final vPapers = widget.papers;
    final vStore = vPapers?.proofs;
    if (vPapers == null || vStore == null) {
      return;
    }
    for (final vPaper in vPapers.data.papers) {
      final vName = vPaper.proof;
      final vText = vName == null ? null : await vStore.searchText(vName);
      if (!mounted) {
        return;
      }
      if (vText != null) {
        setState(() => _texts[vPaper.id] = vText);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  IconData _icon(SearchKind pKind) => switch (pKind) {
    SearchKind.item => Icons.event_repeat,
    SearchKind.folder => Icons.folder_outlined,
    SearchKind.paper => Icons.description_outlined,
    SearchKind.todo => Icons.check_circle_outline,
  };

  String _kindText(AppLocalizations pTexts, SearchKind pKind) => switch (pKind) {
    SearchKind.item => pTexts.globalSearchKindItem,
    SearchKind.folder => pTexts.globalSearchKindFolder,
    SearchKind.paper => pTexts.globalSearchKindPaper,
    SearchKind.todo => pTexts.globalSearchKindTodo,
  };

  void _open(SearchHit pHit) {
    final vPapers = widget.papers;
    final Widget? vScreen = switch (pHit.kind) {
      SearchKind.item => ItemDetailScreen(items: widget.items, id: pHit.id),
      SearchKind.folder when vPapers != null => FolderScreen(papers: vPapers, folderId: pHit.id),
      SearchKind.paper || SearchKind.todo when vPapers != null && pHit.folderId != null =>
        FolderScreen(papers: vPapers, folderId: pHit.folderId!),
      _ => null,
    };
    if (vScreen != null) {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => vScreen));
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vData = widget.papers?.data ?? const PaperData();
    final vHits = searchAll(
      pQuery: _query,
      pItems: widget.items.items,
      pFolders: vData.folders,
      pPapers: vData.papers,
      pTodos: vData.todos,
      pKindLabel: (pKind) => paperKindLabel(vTexts, pKind),
      pPaperTexts: _texts,
    ).where((pHit) => _kinds.isEmpty || _kinds.contains(pHit.kind)).toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          key: const Key('search-field'),
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(hintText: vTexts.globalSearchHint, border: InputBorder.none),
          onChanged: (pValue) => setState(() => _query = pValue),
        ),
      ),
      body: Column(
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final vKind in SearchKind.values)
                FilterChip(
                  key: Key('kind-${vKind.name}'),
                  label: Text(_kindText(vTexts, vKind)),
                  selected: _kinds.contains(vKind),
                  onSelected: (pOn) => setState(() {
                    if (pOn) {
                      _kinds.add(vKind);
                    } else {
                      _kinds.remove(vKind);
                    }
                  }),
                ),
            ],
          ),
          Expanded(
            child: _query.trim().length < minSearchLength
                ? Center(child: Text(vTexts.globalSearchHint))
                : vHits.isEmpty
                ? Center(child: Text(vTexts.globalSearchNothing))
                : ListView(
                    children: [
                      for (final vHit in vHits)
                        ListTile(
                          key: Key('hit-${vHit.kind.name}-${vHit.id}'),
                          leading: Icon(_icon(vHit.kind)),
                          title: Text(vHit.title),
                          subtitle: Text(
                            vHit.excerpt == null
                                ? _kindText(vTexts, vHit.kind)
                                : '${_kindText(vTexts, vHit.kind)} · ${vHit.excerpt}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _open(vHit),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
