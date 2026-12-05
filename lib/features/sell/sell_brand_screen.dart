import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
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
    columns: 'brand,model,storage,base_price,image_url',
    filters: [{'field': 'brand', 'op': 'eq', 'value': brand}],
  );
});

// ── GSMArena image lookup ─────────────────────────────────────────────────────
Map<String, Map<String, String>>? _gsmarenaCache;

Future<Map<String, Map<String, String>>> _loadGsmarena() async {
  if (_gsmarenaCache != null) return _gsmarenaCache!;
  try {
    final raw = await rootBundle.loadString('assets/gsmarena.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _gsmarenaCache = data.map((k, v) =>
        MapEntry(k, (v as Map<String, dynamic>).map((k2, v2) => MapEntry(k2, v2 as String))));
  } catch (_) {
    _gsmarenaCache = {};
  }
  return _gsmarenaCache!;
}

String _normGsm(String s) {
  s = s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), ' ');
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String? _lookupGsmarena(Map<String, Map<String, String>> map, String brand, String model) {
  // Map brand to GSMArena brand key
  final b = _gsmBrand(brand);
  final brandMap = map[b];
  if (brandMap == null) return null;

  final modelNorm = _normGsm(model);

  // 1. Exact match
  if (brandMap.containsKey(modelNorm)) return brandMap[modelNorm];

  // 2. Strip common variant suffixes and try again
  final stripped = modelNorm
      .replaceAll(RegExp(r'\b(5g|4g|lte|r|ne)\b'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (brandMap.containsKey(stripped)) return brandMap[stripped];

  // 3. Find longest key that is fully contained in modelNorm
  String? best;
  int bestLen = 0;
  for (final key in brandMap.keys) {
    if (modelNorm.contains(key) && key.length > bestLen) {
      best = brandMap[key];
      bestLen = key.length;
    }
  }
  if (best != null) return best;

  // 4. Find key where modelNorm is fully contained in key
  for (final key in brandMap.keys) {
    if (key.contains(modelNorm) && modelNorm.length > 4) {
      return brandMap[key];
    }
  }

  return null;
}

String _gsmBrand(String brand) {
  switch (brand.toLowerCase().trim()) {
    case 'redmi': return 'xiaomi';
    case 'iqoo':  return 'vivo';
    default:      return brand.toLowerCase().trim();
  }
}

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
  Map<String, Map<String, String>>? _gsmarenaMap;

  @override
  void initState() {
    super.initState();
    _loadGsmarena().then((m) {
      if (mounted) setState(() => _gsmarenaMap = m);
    });
  }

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
              setState(() { _showSearch = false; _query = ''; _searchCtrl.clear(); });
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
              onPressed: () => setState(() => _showSearch = true),
            )
          else
            IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () => setState(() { _showSearch = false; _query = ''; _searchCtrl.clear(); }),
            ),
        ],
      ),
      body: modelsAsync.when(
        data: (rows) {
          // Deduplicate by model — keep best name, highest price, first image
          final Map<String, String> keyToName  = {};
          final Map<String, int>    keyToPrice = {};
          final Map<String, String?> keyToImage = {};

          for (final row in rows) {
            final model = (row['model'] as String? ?? '').trim();
            final price = (row['base_price'] as num?)?.toInt() ?? 0;
            final img   = row['image_url'] as String?;
            if (model.isEmpty) continue;
            if (_isWrongBrand(widget.brand, model)) continue;

            final key = model.toLowerCase();

            final existing = keyToName[key];
            if (existing == null || _titleScore(model) > _titleScore(existing)) {
              keyToName[key] = model;
            }
            if (!keyToPrice.containsKey(key) || price > keyToPrice[key]!) {
              keyToPrice[key] = price;
            }
            // Keep first non-null image
            if (keyToImage[key] == null && img != null && img.isNotEmpty) {
              keyToImage[key] = img;
            }
          }

          if (keyToName.isEmpty) {
            return EmptyState(
              message: 'No models available for ${widget.brand}',
              icon: Icons.phone_android,
            );
          }

          var models = keyToName.entries.toList()
            ..sort((a, b) => _modelSortKey(b.value).compareTo(_modelSortKey(a.value)));

          if (_query.trim().isNotEmpty) {
            final q = _query.trim().toLowerCase();
            models = models.where((e) => e.value.toLowerCase().contains(q)).toList();
          }

          if (models.isEmpty) {
            return EmptyState(
              message: 'No models found for "$_query"',
              icon: Icons.search_off_rounded,
              actionLabel: 'Clear Search',
              onAction: () => setState(() { _query = ''; _searchCtrl.clear(); }),
            );
          }

          return Column(
            children: [
              if (_query.isNotEmpty)
                Container(
                  color: FD.softMint,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(children: [
                    const Icon(Icons.search_rounded, size: 14, color: FD.primary),
                    const SizedBox(width: 6),
                    Text(
                      '${models.length} result${models.length != 1 ? 's' : ''} for "$_query"',
                      style: const TextStyle(fontSize: 12, color: FD.primary, fontWeight: FontWeight.w600),
                    ),
                  ]),
                ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: models.length,
                  itemBuilder: (ctx, i) {
                    final entry = models[i];
                    final name  = entry.value;
                    final price = keyToPrice[entry.key] ?? 0;
                    final img   = keyToImage[entry.key];

                    return GestureDetector(
                      onTap: () => context.push(
                        '/sell/${Uri.encodeComponent(widget.brand)}/${Uri.encodeComponent(name)}'),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: FD.border),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Column(
                            children: [
                              // Phone image — 60% of card
                              Expanded(
                                flex: 60,
                                child: Container(
                                  width: double.infinity,
                                  color: const Color(0xFFF5F5F7),
                                  padding: const EdgeInsets.all(8),
                                  child: () {
                                    // DB image → GSMArena lookup → placeholder
                                    final imageUrl = (img != null && img.isNotEmpty)
                                        ? img
                                        : (_gsmarenaMap != null
                                            ? _lookupGsmarena(_gsmarenaMap!, widget.brand, name)
                                            : null);
                                    return imageUrl != null
                                        ? FunduImage(url: imageUrl, fit: BoxFit.contain)
                                        : const Icon(Icons.phone_android_rounded,
                                            size: 36, color: FD.primary);
                                  }(),
                                ),
                              ),
                              // Model name + price — 40%
                              Expanded(
                                flex: 40,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${widget.brand} $name',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: FD.heading,
                                          height: 1.2,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        'Up to ${K.inr(price)}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: FD.success,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.72,
          ),
          itemCount: 9,
          itemBuilder: (_, __) => const ShimmerBox(width: double.infinity, height: double.infinity, radius: 12),
        ),
        error: (e, _) => ErrorState(
          message: 'Could not load ${widget.brand} models',
          onRetry: () => ref.invalidate(sellModelsProvider(widget.brand)),
        ),
      ),
    );
  }

  int _titleScore(String name) {
    int score = 0;
    for (int i = 0; i < name.length; i++) {
      if (name[i] == name[i].toUpperCase() && name[i] != name[i].toLowerCase()) score++;
    }
    return score;
  }

  bool _isWrongBrand(String brand, String model) {
    final m = model.toLowerCase().trim();
    final b = brand.toLowerCase();
    if (b == 'apple') {
      return !m.startsWith('iphone') && !m.startsWith('ipad') &&
             !m.startsWith('mac') && !m.startsWith('apple watch') && !m.startsWith('airpods');
    }
    if (b == 'samsung') return !m.startsWith('galaxy') && !m.startsWith('samsung');
    const others = ['iphone', 'ipad', 'galaxy', 'samsung', 'infinix', 'tecno', 'itel', 'motorola', 'moto ', 'nothing'];
    final isXiaomi = b == 'xiaomi' || b == 'poco';
    if (!isXiaomi && (m.startsWith('redmi') || m.startsWith('xiaomi'))) return true;
    if (b != 'realme' && m.startsWith('narzo')) return true;
    if (b != 'google' && m.startsWith('pixel')) return true;
    for (final kw in others) {
      if (m.startsWith(kw) && !b.startsWith(kw.trim())) return true;
    }
    return false;
  }

  int _modelSortKey(String name) {
    final n = name.toLowerCase().trim();
    final nums = RegExp(r'\d+').allMatches(n).map((m) => int.parse(m.group(0)!)).toList();
    int primary = nums.isNotEmpty ? nums[0] : 0;
    if (primary == 0 && (n.contains(' x') || n.endsWith(' x') || n == 'x')) primary = 10;
    if (n.contains('se')) {
      if (n.contains('2022') || n.contains('3rd')) primary = 13;
      else if (n.contains('2020') || n.contains('2nd')) primary = 11;
      else if (n.contains('2016') || n.contains('1st')) primary = 6;
      else if (nums.isNotEmpty) primary = nums[0];
    }
    final secondary = nums.length > 1 ? nums[1] : 0;
    int seriesTier = 50;
    if (RegExp(r'\bgalaxy\b').hasMatch(n)) {
      if (RegExp(r'\bgalaxy\s+s\d').hasMatch(n))      seriesTier = 80;
      else if (RegExp(r'\bgalaxy\s+z\b').hasMatch(n)) seriesTier = 70;
      else if (RegExp(r'\bgalaxy\s+m\d').hasMatch(n)) seriesTier = 55;
      else if (RegExp(r'\bgalaxy\s+a\d').hasMatch(n)) seriesTier = 50;
      else                                             seriesTier = 45;
    }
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
    else if (n.endsWith('e') && nums.isNotEmpty) suffix = 8;
    else                                  suffix = 25;
    return seriesTier * 1000000 + primary * 10000 + secondary * 100 + suffix;
  }
}
