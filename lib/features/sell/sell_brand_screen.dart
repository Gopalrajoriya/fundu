import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';
import '../../core/widgets/common.dart';

final sellModelsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((ref, brand) async {
  return API.instance.select(
    'sell_price_configs',
    columns: 'brand,model,storage,base_price',
    filters: [{'field': 'brand', 'op': 'eq', 'value': brand}],
  );
});

class SellBrandScreen extends ConsumerStatefulWidget {
  final String brand;
  const SellBrandScreen({super.key, required this.brand});

  @override
  ConsumerState<SellBrandScreen> createState() => _SellBrandScreenState();
}

class _SellBrandScreenState extends ConsumerState<SellBrandScreen> {
  String _query = '';
  bool _showSearch = false;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modelsAsync = ref.watch(sellModelsProvider(widget.brand));

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        backgroundColor: FD.primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () {
            if (_showSearch) {
              setState(() {
                _showSearch = false;
                _query = '';
                _searchCtrl.clear();
              });
            } else {
              context.pop();
            }
          },
        ),
        title: _showSearch
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                cursorColor: Colors.white,
                decoration: InputDecoration(
                  hintText: 'Search ${widget.brand} models...',
                  hintStyle: const TextStyle(color: Colors.white60, fontSize: 14),
                  border: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (v) => setState(() => _query = v),
              )
            : Text('Sell ${widget.brand}'),
        actions: [
          if (!_showSearch)
            IconButton(
              icon: const Icon(Icons.search_rounded),
              tooltip: 'Search models',
              onPressed: () => setState(() => _showSearch = true),
            )
          else
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () => setState(() {
                _showSearch = false;
                _query = '';
                _searchCtrl.clear();
              }),
            ),
        ],
      ),
      body: modelsAsync.when(
        data: (rows) {
          // Group by model (case-insensitive dedup), keep highest price and best-cased name
          // This handles DB entries like "iPhone 18 Pro Max" and "iPhone 18 pro max" as one model
          final Map<String, String> keyToName = {};   // lowercase key → best display name
          final Map<String, int>    keyToPrice = {};  // lowercase key → max price

          for (final row in rows) {
            final model = (row['model'] as String? ?? '').trim();
            final price = (row['base_price'] as num?)?.toInt() ?? 0;
            if (model.isEmpty) continue;

            // Skip obviously wrong-brand entries (DB data errors)
            if (_isWrongBrand(widget.brand, model)) continue;

            final key = model.toLowerCase();

            // Pick the "best" display name: prefer Title Case over all-lower
            final existing = keyToName[key];
            final betterName = existing == null ||
                _titleScore(model) > _titleScore(existing);
            if (betterName) keyToName[key] = model;

            // Keep the highest base_price across all storage variants
            if (!keyToPrice.containsKey(key) || price > keyToPrice[key]!) {
              keyToPrice[key] = price;
            }
          }

          // Build final deduplicated list
          final modelMap = {
            for (final key in keyToName.keys)
              keyToName[key]!: keyToPrice[key]!
          };

          if (modelMap.isEmpty) {
            return EmptyState(
              message: 'No models available for ${widget.brand}',
              icon: Icons.phone_android,
            );
          }

          // Sort by model generation — latest first (matches website ordering)
          var models = modelMap.entries.toList()
            ..sort((a, b) => _modelSortKey(b.key).compareTo(_modelSortKey(a.key)));

          // Apply search filter
          if (_query.trim().isNotEmpty) {
            final q = _query.trim().toLowerCase();
            models = models
                .where((e) => e.key.toLowerCase().contains(q))
                .toList();
          }

          if (models.isEmpty) {
            return EmptyState(
              message: 'No models found for "$_query"',
              icon: Icons.search_off_rounded,
              actionLabel: 'Clear Search',
              onAction: () => setState(() {
                _query = '';
                _searchCtrl.clear();
              }),
            );
          }

          return Column(
            children: [
              // Show result count when searching
              if (_query.isNotEmpty)
                Container(
                  color: FD.softMint,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.search_rounded,
                          size: 14, color: FD.primary),
                      const SizedBox(width: 6),
                      Text(
                        '${models.length} result${models.length != 1 ? 's' : ''} for "$_query"',
                        style: const TextStyle(
                            fontSize: 12,
                            color: FD.primary,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: models.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) {
                    final entry = models[i];
                    return GestureDetector(
                      onTap: () => context.push(
                          '/sell/${Uri.encodeComponent(widget.brand)}/${Uri.encodeComponent(entry.key)}'),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: FD.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: FD.softMint,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.phone_android,
                                  color: FD.primary, size: 22),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Highlight matched text
                                  _buildTitle(
                                      '${widget.brand} ${entry.key}', _query),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Up to ${K.inr(entry.value)}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: FD.success,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios,
                                size: 14, color: FD.secondaryText),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 6,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, __) =>
              const ShimmerBox(width: double.infinity, height: 70, radius: 12),
        ),
        error: (e, _) => ErrorState(
          message: 'Could not load ${widget.brand} models',
          onRetry: () => ref.invalidate(sellModelsProvider(widget.brand)),
        ),
      ),
    );
  }

  // Returns a score for how "well-cased" a model name is.
  // "iPhone 18 Pro Max" scores higher than "iPhone 18 pro max"
  int _titleScore(String name) {
    int score = 0;
    for (int i = 0; i < name.length; i++) {
      if (name[i] == name[i].toUpperCase() && name[i] != name[i].toLowerCase()) {
        score++;
      }
    }
    return score;
  }

  // Guard against DB data errors — wrong brand assigned to a model.
  bool _isWrongBrand(String brand, String model) {
    final m = model.toLowerCase().trim();
    final b = brand.toLowerCase();

    // Apple is the strictest: ONLY iPhones (and iPad/Mac/Watch/AirPods)
    if (b == 'apple') {
      return !m.startsWith('iphone') &&
             !m.startsWith('ipad')   &&
             !m.startsWith('mac')    &&
             !m.startsWith('apple watch') &&
             !m.startsWith('airpods');
    }

    // Samsung: only Galaxy series
    if (b == 'samsung') {
      return !m.startsWith('galaxy') && !m.startsWith('samsung');
    }

    // For all other brands: reject if model name explicitly starts with
    // a competing brand's keyword (e.g. "Redmi" appearing under Realme)
    // Note: "redmi" is valid under Xiaomi, "narzo" is valid under Realme, "pixel" is valid under Google
    const otherBrandPrefixes = [
      'iphone', 'ipad', 'galaxy', 'samsung',
      'infinix', 'tecno', 'itel',
      'motorola', 'moto ',
      'nothing',
    ];
    // Also block: xiaomi/redmi appearing under non-xiaomi brands
    final isXiaomiBrand = b == 'xiaomi' || b == 'poco';
    if (!isXiaomiBrand && (m.startsWith('redmi') || m.startsWith('xiaomi'))) return true;

    // Block realme/narzo appearing under non-realme brands
    if (b != 'realme' && m.startsWith('narzo')) return true;

    // Block pixel appearing under non-google brands
    if (b != 'google' && m.startsWith('pixel')) return true;

    for (final kw in otherBrandPrefixes) {
      if (m.startsWith(kw) && !b.startsWith(kw.trim())) return true;
    }

    return false;
  }

  // Smart model sort: latest generation first, then Pro Max > Pro > Plus > base > mini/air/e > SE
  // Works across all brands: iPhone 16 Pro Max, Galaxy S25 Ultra, OnePlus 13, etc.
  int _modelSortKey(String name) {
    final n = name.toLowerCase().trim();

    // Extract all numeric groups
    final nums = RegExp(r'\d+').allMatches(n).map((m) => int.parse(m.group(0)!)).toList();

    // Primary generation number
    int primary = nums.isNotEmpty ? nums[0] : 0;

    // iPhone X series — treat X/XS/XR as generation 10
    if (primary == 0 && (n.contains(' x') || n.endsWith(' x') || n == 'x')) {
      primary = 10;
    }

    // SE models — map to their era generation so they appear after the matching gen
    if (n.contains('se')) {
      if (n.contains('2022') || n.contains('3rd')) { primary = 13; }
      else if (n.contains('2020') || n.contains('2nd')) { primary = 11; }
      else if (n.contains('2016') || n.contains('1st')) { primary = 6; }
      else if (nums.isNotEmpty) { primary = nums[0]; }
    }

    // Secondary number (sub-model like A55 → 55, distinguishes A26 from A56)
    final secondary = nums.length > 1 ? nums[1] : 0;

    // Samsung / multi-series brands: use the series letter as a tier
    // S-series (flagship) > Z-series (foldables) > M/F-series > A-series > other
    int seriesTier = 50; // default
    if (RegExp(r'\bgalaxy\b').hasMatch(n)) {
      if (RegExp(r'\bgalaxy\s+s\d').hasMatch(n))      seriesTier = 80;
      else if (RegExp(r'\bgalaxy\s+z\b').hasMatch(n)) seriesTier = 70;
      else if (RegExp(r'\bgalaxy\s+m\d').hasMatch(n)) seriesTier = 55;
      else if (RegExp(r'\bgalaxy\s+a\d').hasMatch(n)) seriesTier = 50;
      else                                             seriesTier = 45;
    }

    // Suffix rank — higher = shown first within same generation
    int suffix;
    if (n.contains('pro max') || n.contains('ultra') || n.contains('fold'))  suffix = 60;
    else if (n.contains('flip'))          suffix = 55;
    else if (n.contains('pro'))           suffix = 45;
    else if (n.contains('plus') || name.contains('+')) suffix = 35;
    else if (n.contains('max'))           suffix = 30;
    else if (n.contains('edge'))          suffix = 20;
    else if (n.contains('fe'))            suffix = 18;
    else if (n.contains('se'))            suffix = 5;
    else if (n.contains('mini'))          suffix = 12;
    else if (n.contains('air'))           suffix = 10;
    else if (n.endsWith('e') && nums.isNotEmpty) suffix = 8;   // 16e, 17e
    else                                  suffix = 25;          // base model

    // Combine: seriesTier * 1M + primary * 10000 + secondary * 100 + suffix
    // For non-Samsung brands seriesTier=50 (neutral), so primary drives the order
    return seriesTier * 1000000 + primary * 10000 + secondary * 100 + suffix;
  }

  // Highlight matching text in search results
  Widget _buildTitle(String text, String query) {
    if (query.isEmpty) {
      return Text(text,
          style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: FD.heading));
    }
    final lower = text.toLowerCase();
    final q = query.toLowerCase();
    final idx = lower.indexOf(q);
    if (idx == -1) {
      return Text(text,
          style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: FD.heading));
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text.substring(0, idx)),
          TextSpan(
            text: text.substring(idx, idx + q.length),
            style: const TextStyle(
                color: FD.primary,
                backgroundColor: Color(0x1A20BFAE),
                fontWeight: FontWeight.w800),
          ),
          TextSpan(text: text.substring(idx + q.length)),
        ],
        style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: FD.heading),
      ),
    );
  }
}
