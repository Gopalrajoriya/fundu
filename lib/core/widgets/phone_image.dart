// lib/core/widgets/phone_image.dart
//
// Shows phone photos in the app exactly the way the website does.
//
// Website order (src/lib/phoneImages.ts -> getCleanPhoneImage + customer-app/src/lib/catalog.ts):
//   1. Photo the admin set for this model (database `custom_image` / non-stock image_url)
//   2. The website catalogue photo for that exact model  (assets/sellCatalog.json, matched by `modelKey`)
//   3. The database image_url, if it is a usable URL
//   4. (optional) your older fuzzy lookups, passed in as `extra`
//   5. The brand's showcase photo (website uses a brand picture, never a blank box)
//
// Needs in pubspec.yaml:
//   flutter:
//     assets:
//       - assets/sellCatalog.json      # copy of customer-app/src/data/sellCatalog.json

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

const _siteOrigin = 'https://thefundu.com';

class PhoneImageResolver {
  PhoneImageResolver._();
  static final PhoneImageResolver instance = PhoneImageResolver._();

  Map<String, String> _byKey = {};     // modelKey -> image url (website catalogue)
  Map<String, String> _showcase = {};  // normalised brand -> brand photo
  Future<void>? _loading;

  /// Call once (e.g. in initState) and rebuild when it completes.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString('assets/sellCatalog.json');
      final data = jsonDecode(raw) as Map<String, dynamic>;

      final byKey = <String, String>{};
      final models = (data['models'] as Map<String, dynamic>?) ?? const {};
      models.forEach((brand, list) {
        if (list is! List) return;
        for (final m in list) {
          if (m is! Map) continue;
          final img = (m['image'] ?? '').toString();
          final name = (m['model'] ?? '').toString();
          if (img.isEmpty || name.isEmpty) continue;
          byKey.putIfAbsent(modelKey(brand, name), () => img);
        }
      });

      final showcase = <String, String>{};
      final sc = (data['showcase'] as Map<String, dynamic>?) ?? const {};
      sc.forEach((brand, url) {
        if (url is String && url.isNotEmpty) showcase[_norm(brand)] = url;
      });

      _byKey = byKey;
      _showcase = showcase;
      debugPrint('PhoneImageResolver: ${byKey.length} catalogue photos loaded');
    } catch (e) {
      // Do NOT swallow silently: a missing asset entry in pubspec.yaml ends up here.
      debugPrint('PhoneImageResolver: could not load assets/sellCatalog.json -> $e');
    }
  }

  // ── Same key the website app uses: brand + model, brand prefix dropped from the model ──
  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static String modelKey(String brand, String model) {
    final b = _norm(brand);
    final m = _norm(model);
    return '$b:${m.startsWith(b) ? m.substring(b.length) : m}';
  }

  // Some catalogue phones sit under another brand (Poco/Redmi under Xiaomi, iQOO under Vivo).
  static const _alias = <String, List<String>>{
    'poco': ['xiaomi'],
    'redmi': ['xiaomi'],
    'mi': ['xiaomi'],
    'xiaomi': ['poco', 'redmi'],
    'iqoo': ['vivo'],
    'vivo': ['iqoo'],
  };

  static final _g5 = RegExp(r'(5g|4g|lte)$');

  List<String> _keys(String brand, String model) {
    final bn = _norm(brand);
    final brands = <String>{bn, ...(_alias[bn] ?? const [])};
    final models = <String>{model, '$brand $model'};
    final keys = <String>[];
    for (final b in brands) {
      for (final m in models) {
        final k = modelKey(b, m);
        final rest = k.substring(k.indexOf(':') + 1);
        final no5g = rest.replaceAll(_g5, '');
        for (final r in <String>{rest, no5g, '${no5g}5g'}) {
          keys.add('$b:$r');
        }
      }
    }
    return keys;
  }

  // ── URL helpers (same rules as the website's cleanUrl / isStockImageUrl) ──
  static bool isStockUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final u = url.toLowerCase();
    if (u.startsWith('data:image/') || u.startsWith('blob:')) return false;
    return u.contains('gsmarena.com/vv/bigpic/') ||
        u.contains('api.mobileapi.dev') ||
        u.contains('777/thumb') ||
        u.contains('unsplash.com') ||
        u.contains('pexels.com') ||
        u.contains('pixabay.com');
  }

  /// Admin-set photo? (website: custom_image flag, or any URL that is not a stock/placeholder one)
  static bool isCustomImage(String? url, bool customFlag) {
    if (url == null || url.trim().isEmpty) return false;
    return customFlag || !isStockUrl(url);
  }

  static String? cleanUrl(String? raw) {
    if (raw == null) return null;
    var u = raw.trim();
    if (u.isEmpty) return null;
    final low = u.toLowerCase();
    if (low.contains('unsplash.com') ||
        low.contains('pexels.com') ||
        low.contains('pixabay.com') ||
        low.contains('777/thumb')) {
      return null;
    }
    if (u.startsWith('data:image/')) return u;
    if (u.startsWith('//')) {
      u = 'https:$u';
    } else if (u.startsWith('/')) {
      u = '$_siteOrigin$u';
    } else if (!u.startsWith('http')) {
      return null;
    }
    // "apple-apple-iphone..." style doubled brand in GSMArena urls
    u = u.replaceAllMapped(
      RegExp(r'/vv/bigpic/([a-z0-9]+)-\1-', caseSensitive: false),
      (m) => '/vv/bigpic/${m[1]}-',
    );
    // Cloudinary f_auto can hand back WebP; force JPG
    if (u.contains('cloudinary.com') && u.contains('f_auto,q_auto')) {
      u = u.replaceAll('f_auto,q_auto', 'f_jpg,q_auto');
    }
    return u;
  }

  /// Ordered list of urls to try for one model. The first one that loads is shown.
  List<String> candidates({
    required String brand,
    required String model,
    String? dbUrl,
    bool dbCustom = false,
    List<String?> extra = const [],
  }) {
    final out = <String>[];
    void add(String? u) {
      final c = cleanUrl(u);
      if (c != null && !out.contains(c)) out.add(c);
    }

    final db = cleanUrl(dbUrl);

    // 1. admin photo for this model
    if (db != null && dbCustom) add(db);

    // 2. website catalogue photo (exact key, with brand aliases / 5G variants)
    for (final k in _keys(brand, model)) {
      final u = _byKey[k];
      if (u != null) {
        add(u);
        break;
      }
    }

    // 3. database url (stock / gsmarena)
    add(db);

    // 4. older fuzzy lookups, if any
    for (final e in extra) {
      add(e);
    }

    // 5. brand photo
    final bn = _norm(brand);
    add(_showcase[bn]);
    for (final a in _alias[bn] ?? const <String>[]) {
      add(_showcase[a]);
    }
    return out;
  }
}

/// Shows the first url in [urls] that loads; falls through to the next one on error.
/// Handles normal http(s) urls and base64 `data:image/...` urls (used by ~75 catalogue phones).
class PhoneImage extends StatefulWidget {
  final List<String> urls;
  final BoxFit fit;
  final Widget? placeholder;
  const PhoneImage({
    super.key,
    required this.urls,
    this.fit = BoxFit.contain,
    this.placeholder,
  });

  @override
  State<PhoneImage> createState() => _PhoneImageState();
}

class _PhoneImageState extends State<PhoneImage> {
  static final Map<String, Uint8List> _memo = {};
  int _i = 0;
  int _handled = -1;

  @override
  void didUpdateWidget(covariant PhoneImage old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.urls, widget.urls)) {
      _i = 0;
      _handled = -1;
    }
  }

  void _next() {
    final idx = _i;
    if (_handled == idx) return; // only advance once per failed url
    _handled = idx;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _i == idx) setState(() => _i = idx + 1);
    });
  }

  Uint8List? _decode(String u) {
    final cached = _memo[u];
    if (cached != null) return cached;
    try {
      final bytes = UriData.parse(u).contentAsBytes();
      _memo[u] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  Widget get _empty =>
      widget.placeholder ??
      const Center(child: Icon(Icons.phone_android_rounded, size: 36, color: Colors.grey));

  @override
  Widget build(BuildContext context) {
    if (_i >= widget.urls.length) return _empty;
    final u = widget.urls[_i];

    if (u.startsWith('data:')) {
      final bytes = _decode(u);
      if (bytes == null) {
        _next();
        return const SizedBox.shrink();
      }
      return Image.memory(
        bytes,
        fit: widget.fit,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) {
          _next();
          return const SizedBox.shrink();
        },
      );
    }

    final needsReferer = u.contains('gsmarena.com') || u.contains('mobileapi.dev');
    return Image.network(
      u,
      key: ValueKey(u),
      fit: widget.fit,
      gaplessPlayback: true,
      // the website loads these from thefundu.com; some hosts refuse requests with no referer
      headers: (needsReferer && !kIsWeb) ? const {'Referer': '$_siteOrigin/'} : null,
      errorBuilder: (_, __, ___) {
        _next();
        return const SizedBox.shrink();
      },
      loadingBuilder: (ctx, child, progress) => progress == null
          ? child
          : const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
    );
  }
}
