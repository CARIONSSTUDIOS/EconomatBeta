import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_service.dart';
import 'package:economat/api/models/dashboard_models.dart';
import 'package:economat/api/models/settings_models.dart';
import 'package:economat/api/models/stock_models.dart';
import 'package:economat/components/widgets/page_header.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Web "Recherche lot": for a label that can't be read. The first 8 open lots
/// matching a product, a code or a category.
class LotSearch extends StatefulWidget {
  const LotSearch({super.key, required this.onOpen});
  final ValueChanged<Lot> onOpen;

  @override
  State<LotSearch> createState() => _LotSearchState();
}

class _LotSearchState extends State<LotSearch> {
  final query = TextEditingController();
  bool open = false;
  List<Lot>? lots;
  Map<int, Article> products = const {};
  Map<int, String> categoryNames = const {};
  Object? error;

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<Object>([ApiService.getOpenLots(), ApiService.getArticles(), ApiService.getCategories()]);
      if (!mounted) return;
      setState(() {
        lots = results[0] as List<Lot>;
        products = {for (final a in results[1] as List<Article>) a.id: a};
        categoryNames = {for (final c in results[2] as List<CategoryRules>) c.id: c.name};
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  List<(Lot, Article)> get _results {
    final wanted = query.text.trim().toLowerCase();
    final found = <(Lot, Article)>[];
    for (final lot in lots ?? const <Lot>[]) {
      final product = products[lot.articleId];
      if (product == null) continue;
      final text = '${lot.code} ${product.name} ${product.unit} ${categoryNames[product.categoryId] ?? ''}'.toLowerCase();
      if (wanted.isEmpty || text.contains(wanted)) found.add((lot, product));
      if (found.length == 8) break;
    }
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final results = _results;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextButton.icon(
        style: ghostButtonStyle(),
        onPressed: () {
          setState(() => open = !open);
          if (open) _load(); // fresh each time it opens
        },
        icon: const Icon(Icons.search, size: 13),
        label: Text(t.lotSearch.toUpperCase()),
      ),
      if (open) ...[
        const SizedBox(height: 8),
        WebCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(
              controller: query,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 14.4),
              decoration: InputDecoration(hintText: t.lotSearchHint),
            ),
            const SizedBox(height: 12),
            if (error != null)
              Text(t.apiError(error!), style: TextStyle(fontSize: 13, color: kDanger))
            else if (lots == null)
              Padding(padding: const EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: kInk)))
            else if (results.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(t.noLotFound, style: TextStyle(fontSize: 13, color: kMuted)))
            else
              for (var i = 0; i < results.length; i++)
                InkWell(
                  onTap: () => widget.onOpen(results[i].$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(border: i == results.length - 1 ? null : Border(bottom: BorderSide(color: kLine))),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(results[i].$2.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.4)),
                          Text('${results[i].$1.code} · ${results[i].$1.quantity} ${results[i].$2.unit}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.2, color: kMuted)),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      TextButton(style: ghostButtonStyle(), onPressed: () => widget.onOpen(results[i].$1), child: Text(t.openAction.toUpperCase())),
                    ]),
                  ),
                ),
          ]),
        ),
      ],
    ]);
  }
}