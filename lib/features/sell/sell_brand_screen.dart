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
import '../../core/widgets/phone_image.dart';

final sellModelsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((ref, brand) async {
  return API.instance.select(
    'sell_price_configs',
    columns: 'brand,model,storage,base_price,image_url,custom_image',
    filters: [{'field': 'brand', 'op': 'eq', 'value': brand}],
  );
});

// Force JPEG for Cloudinary URLs — f_auto serves WebP which older Android can't decode
String _forceJpg(String url) {
  if (url.contains('cloudinary.com') && url.contains('f_auto')) {
    return url.replaceAll('f_auto,q_auto', 'f_jpg,q_auto');
  }
  return url;
}

// ── Catalog image lookup ──────────────────────────────────────────────────────
// sellCatalog.json has image URLs for all 1162 models — same source as website
Map<String, Map<String, String>>? _catalogImageCache;

Future<Map<String, Map<String, String>>> _loadCatalogImages() async {
  if (_catalogImageCache != null) return _catalogImageCache!;
  try {
    final raw = await rootBundle.loadString('assets/sellCatalog.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final models = data['models'] as Map<String, dynamic>? ?? {};
    final result = <String, Map<String, String>>{};
    models.forEach((brand, list) {
      if (list is! List) return;
      final brandNorm = _normCat(brand); // e.g. "oneplus"
      final brandMap = <String, String>{};
      for (final m in list) {
        if (m is! Map) continue;
        final img = m['image'] as String?;
        if (img == null || img.isEmpty) continue;
        final model = (m['model'] as String? ?? '').trim();
        if (model.isEmpty) continue;

        final fullKey = _normCat(model); // e.g. "oneplus 12"
        brandMap[fullKey] = img;

        // Also store WITHOUT brand prefix so DB model names (e.g. "12") match
        // e.g. "oneplus 12" -> strip "oneplus " -> "12"
        if (fullKey.startsWith('$brandNorm ')) {
          final shortKey = fullKey.substring(brandNorm.length + 1).trim();
          if (shortKey.isNotEmpty) brandMap[shortKey] = img;
        }
      }
      result[brand.toLowerCase()] = brandMap;
    });
    _catalogImageCache = result;
  } catch (_) {
    _catalogImageCache = {};
  }
  return _catalogImageCache!;
}

String _normCat(String s) => s.toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

String? _lookupPhoneImage(Map<String, String> map, String brand, String model) {
  final b = _gsmBrand(brand);
  final m = model.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ').trim();

  // Series prefix to prepend based on brand (all image maps include series word)
  final series = _seriesPrefix(brand);

  // All candidate keys to try
  final candidates = <String>[];

  // 1. Direct keys
  candidates.add('$b $m');
  candidates.add(m);

  // 2. With series prefix: "samsung galaxy s20 5g"
  if (series.isNotEmpty) {
    candidates.add('$b $series $m');
    candidates.add('$series $m');
  }

  // 3. Strip 5G/4G suffix variants
  final stripped = m.replaceAll(RegExp(r'\b(5g|4g|lte)\b'), '')
      .replaceAll(RegExp(r'\s+'), ' ').trim();
  if (stripped != m) {
    candidates.add('$b $stripped');
    candidates.add(stripped);
    if (series.isNotEmpty) {
      candidates.add('$b $series $stripped');
      candidates.add('$series $stripped');
    }
  }

  for (final c in candidates) {
    if (map.containsKey(c)) return map[c];
  }

  // 4. Partial: find key that contains our model
  for (final c in [m, stripped]) {
    if (c.length < 3) continue;
    String? best;
    int bestLen = 0;
    for (final k in map.keys) {
      if (k.contains(c) && k.length > bestLen) {
        best = map[k]; bestLen = k.length;
      }
    }
    if (best != null) return best;
  }
  return null;
}

String? _lookupCatalogImage(
    Map<String, Map<String, String>> map, String brand, String model) {
  final brandMap = map[brand.toLowerCase()] ?? map[_gsmBrand(brand)] ?? {};
  if (brandMap.isEmpty) return null;

  final series = _seriesPrefix(brand);
  final m = _normCat(model);
  final stripped = m.replaceAll(RegExp(r'\b(5g|4g|lte|r|ne|fe)\b'), '')
      .replaceAll(RegExp(r'\s+'), ' ').trim();

  // All candidates
  final candidates = [m, stripped];
  if (series.isNotEmpty) {
    candidates.addAll(['$series $m', '$series $stripped']);
  }

  for (final c in candidates) {
    if (brandMap.containsKey(c)) return brandMap[c];
  }

  // Containment: catalog key contains our query (or query contains catalog key)
  for (final c in candidates) {
    if (c.length < 3) continue;
    // query in catalog key
    for (final k in brandMap.keys) {
      if (k.contains(c)) return brandMap[k];
    }
    // catalog key in query
    String? best; int bestLen = 0;
    for (final k in brandMap.keys) {
      if (c.contains(k) && k.length > bestLen) {
        best = brandMap[k]; bestLen = k.length;
      }
    }
    if (best != null) return best;
  }
  return null;
}

// Series prefix for each brand — image maps include series word, DB model names may not
String _seriesPrefix(String brand) {
  switch (brand.toLowerCase().trim()) {
    case 'samsung':  return 'galaxy';
    case 'apple':    return 'iphone';
    case 'xiaomi':   return 'redmi';
    default:         return '';
  }
}

String _gsmBrand(String brand) {
  switch (brand.toLowerCase().trim()) {
    case 'redmi': return 'xiaomi';
    case 'iqoo':  return 'vivo';
    default:      return brand.toLowerCase().trim();
  }
}

// Load GSMArena map
Map<String, Map<String, String>>? _gsmArenaCache;
Future<Map<String, Map<String, String>>> _loadGsmarenaMap() async {
  if (_gsmArenaCache != null) return _gsmArenaCache!;
  try {
    final raw = await rootBundle.loadString('assets/gsmarena.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _gsmArenaCache = data.map((k, v) =>
        MapEntry(k, (v as Map<String, dynamic>).map((k2, v2) => MapEntry(k2, v2 as String))));
  } catch (_) {
    _gsmArenaCache = {};
  }
  return _gsmArenaCache!;
}

// Website's phone image map (3688 entries — exact same as website)
Map<String, String>? _phoneImagesCache;
Future<Map<String, String>> _loadPhoneImages() async {
  if (_phoneImagesCache != null) return _phoneImagesCache!;
  try {
    final raw = await rootBundle.loadString('assets/phone_images.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _phoneImagesCache = data.map((k, v) => MapEntry(k, v as String));
  } catch (_) {
    _phoneImagesCache = {};
  }
  return _phoneImagesCache!;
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
  Map<String, Map<String, String>>? _catalogMap;
  Map<String, Map<String, String>>? _gsmMap;
  Map<String, String>? _phoneImgMap;

  @override
  void initState() {
    super.initState();
    PhoneImageResolver.instance.load().then((_) { if (mounted) setState(() {}); });
    Future.wait([
      _loadCatalogImages(),
      _loadGsmarenaMap(),
      _loadPhoneImages(),
    ]).then((results) {
      if (mounted) setState(() {
        _catalogMap = results[0] as Map<String, Map<String, String>>;
        _gsmMap = results[1] as Map<String, Map<String, String>>;
        _phoneImgMap = results[2] as Map<String, String>;
      });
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
          final Map<String, String>  keyToName   = {};
          final Map<String, int>     keyToPrice  = {};
          final Map<String, String?> keyToImage  = {};
          final Map<String, bool>    keyToCustom = {};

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
            // Prefer custom (admin-set) image over stock image
            final isCustom = PhoneImageResolver.isCustomImage(img, row['custom_image'] == true);
            if (img != null && img.isNotEmpty &&
                (keyToImage[key] == null || (isCustom && keyToCustom[key] != true))) {
              keyToImage[key] = img;
              keyToCustom[key] = isCustom;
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
                                  child: PhoneImage(
                                    fit: BoxFit.contain,
                                    urls: PhoneImageResolver.instance.candidates(
                                      brand: widget.brand,
                                      model: name,
                                      dbUrl: img,
                                      dbCustom: keyToCustom[entry.key] == true,
                                      extra: [
                                        if (_phoneImgMap != null) _lookupPhoneImage(_phoneImgMap!, widget.brand, name),
                                        if (_catalogMap != null) _lookupCatalogImage(_catalogMap!, widget.brand, name),
                                        if (_gsmMap != null) _lookupCatalogImage(_gsmMap!, widget.brand, name),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Model name only — no price
                              Expanded(
                                flex: 40,
                                child: ClipRect(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
                                    child: Center(
                                      child: Text(
                                        '${widget.brand} $name',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: FD.heading,
                                          height: 1.2,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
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
