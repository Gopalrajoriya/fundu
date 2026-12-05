import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_provider.dart';

final sellModelConfigsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((ref, key) async {
  final parts = key.split('|||');
  if (parts.length < 2) return [];
  return API.instance.select(
    'sell_price_configs',
    columns: 'storage,base_price',
    filters: [
      {'field': 'brand', 'op': 'eq', 'value': parts[0]},
      {'field': 'model', 'op': 'eq', 'value': parts[1]},
    ],
  );
});

// Fetches the BEST config row for a specific brand+model+storage
// via the same dedicated endpoint the website uses (/api/sell-pricing/config).
// This ensures base_price exactly matches the website for every storage variant.
final sellStorageConfigProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, key) async {
  final parts = key.split('|||');
  if (parts.length < 3) return null;
  final result = await API.instance.getSellPricing(parts[0], parts[1], parts[2]);
  return result;
});

class SellModelScreen extends ConsumerStatefulWidget {
  final String brand;
  final String model;
  const SellModelScreen({super.key, required this.brand, required this.model});

  @override
  ConsumerState<SellModelScreen> createState() => _SellModelScreenState();
}

class _SellModelScreenState extends ConsumerState<SellModelScreen> {
  String? _selectedStorage;

  // ── Section 1: Device Power & Security ───────────────────────────────────
  bool _powersOn        = true;
  bool _activationClear = true;
  bool _liquidDamage    = false;
  bool _callsWorking    = true;
  bool _screenOriginal  = true;
  bool _touchWorking    = true;

  // ── Section 2: Body defects ───────────────────────────────────────────────
  bool _bodyScratched  = false;
  bool _bodyDents      = false;
  bool _panelBroken    = false;

  // ── Section 3: Screen Condition (one of the website's screen states) ─────
  // Uses the exact same state ids the website sends: flawless, scratches_minor,
  // scratches_major, spots_few, spots_many, spots_heavy, faded_edges,
  // tint_minor, tint_major, lines_visible, chipped, cracked (+ touch_fault
  // via the touch question in Section 1).
  String _screenState = 'flawless';

  // ── Section 4: Battery (Apple only) ──────────────────────────────────────
  String _batteryHealth = 'above_85';

  // ── Section 5: Other faults ───────────────────────────────────────────────
  final Map<String, bool> _faults = {
    'front_camera':  false, 'back_camera':   false, 'camera_glass':  false,
    'volume_btn':    false, 'power_btn':     false, 'silent_btn':    false,
    'wifi':          false, 'bluetooth':     false, 'speaker':       false,
    'mic':           false, 'receiver':      false, 'faceid_fp':     false,
    'charging_port': false, 'vibrator':      false, 'proximity':     false,
  };

  static const _faultLabels = {
    'front_camera':  'Front Camera not working',    'back_camera':   'Back Camera not working',
    'camera_glass':  'Camera Glass Broken',          'volume_btn':    'Volume Button not working',
    'power_btn':     'Power Button not working',     'silent_btn':    'Silent Button not working',
    'wifi':          'WiFi not working',             'bluetooth':     'Bluetooth not working',
    'speaker':       'Speaker Faulty',               'mic':           'Microphone not working',
    'receiver':      'Audio Receiver not working',   'faceid_fp':     'Face ID / Fingerprint Sensor not working',
    'charging_port': 'Charging Port not working',    'vibrator':      'Vibrator is not working',
    'proximity':     'Proximity Sensor not working',
  };

  // App key → API defect key
  static const _faultApiKeys = {
    'front_camera':  'camera_front',   'back_camera':   'camera_back',
    'camera_glass':  'camera_glass',   'volume_btn':    'volume_button',
    'power_btn':     'power_button',   'silent_btn':    'silent_button',
    'wifi':          'wifi',           'bluetooth':     'bluetooth',
    'speaker':       'speaker',        'mic':           'microphone',
    'receiver':      'audio_receiver', 'faceid_fp':     'biometrics',
    'charging_port': 'charging_port',  'vibrator':      'vibrator',
    'proximity':     'proximity_sensor',
  };

  // ── Section 6: Warranty & eSIM ────────────────────────────────────────────
  bool   _underWarranty = false;
  String _agePeriod     = 'above_9_months';
  String _esim          = 'single';

  // S-Pen / stylus devices (same model families the website asks about)
  bool _stylusAvailable = true;

  // ── Section 7: Accessories ────────────────────────────────────────────────
  // Website default: ALL accessories pre-selected (no deduction).
  bool _hasBox     = true;
  bool _hasCharger = true;
  bool _hasBill    = true;

  // ── RAM variant (from the same catalog the website uses) ─────────────────
  Map<String, dynamic>? _catalogModel;
  List<String> _ramOptions = [];
  String? _selectedRam;

  // ── Fetched config row for selected storage (via /api/sell-pricing/config) ─
  Map<String, dynamic>? _storageConfig;
  bool _isFetchingConfig = false;

  // ── Live API quote state ──────────────────────────────────────────────────
  int    _apiQuote        = 0;
  bool   _isManualReview  = false;
  bool   _isFetchingQuote = false;
  int    _quoteSeq        = 0; // ignore out-of-order (stale) quote responses

  String get _configKey => '${widget.brand}|||${widget.model}';
  bool   get _isApple   => widget.brand.toLowerCase() == 'apple';

  bool get _isStylusModel => RegExp(
    r'note|ultra|tab s|s pen|g pro|stylus',
    caseSensitive: false,
  ).hasMatch('${widget.brand} ${widget.model}');

  // Normalize a model name: lowercase, keep '+' as the word 'plus' (so
  // "Galaxy S24" and "Galaxy S24+" stay distinct), strip everything else.
  String _normModel(String s) => s
      .toLowerCase()
      .replaceAll('+', 'plus')
      .replaceAll(RegExp(r'[^a-z0-9]'), '');

  // Strip common network suffixes so "galaxy s24" matches "galaxy s24 5g".
  String _normBase(String s) => _normModel(s)
      .replaceAll(RegExp(r'(5g|4g|lte)$'), '');

  @override
  void initState() {
    super.initState();
    // Fetch initial quote after first frame (storage will be set)
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchQuote());
    _loadCatalogModel();
  }

  // ── Fetch config row for selected storage via website's dedicated endpoint ─
  Future<void> _fetchStorageConfig() async {
    final storage = _selectedStorage;
    if (storage == null) return;
    if (mounted) setState(() => _isFetchingConfig = true);
    try {
      final result = await API.instance.getSellPricing(
        widget.brand, widget.model, storage);
      if (mounted) setState(() {
        _storageConfig = result;
        _isFetchingConfig = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isFetchingConfig = false);
    }
  }

  // ── Catalog: RAM variants for this model (same catalog as the website) ────
  Future<void> _loadCatalogModel() async {
    try {
      final raw = await rootBundle.loadString('assets/sellCatalog.json');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final models = data['models'] as Map<String, dynamic>? ?? {};
      final brandN = _normModel(widget.brand);
      // Candidate keys for the app's model, with and without the leading
      // brand token and with/without the 5G/4G suffix. The config table and
      // the catalog are inconsistent about prefixes ("13R" vs "OnePlus 13R",
      // "Vivo V70" vs "V70"), so compare every combination. No substring
      // matching: "Galaxy S24" must not resolve to "Galaxy S24 Ultra".
      String stripBrand(String s) =>
          brandN.isNotEmpty && s.startsWith(brandN) ? s.substring(brandN.length) : s;
      final t = _normModel(widget.model);
      final targets = <String>{
        t,
        _normBase(widget.model),
        stripBrand(t),
        stripBrand(_normBase(widget.model)),
      }..remove('');
      Map<String, dynamic>? match;
      // Prefer entries from the same brand, then anything else.
      String? brandKey;
      for (final k in models.keys) {
        if (k.toLowerCase() == widget.brand.toLowerCase()) {
          brandKey = k;
          break;
        }
      }
      final searchLists = <List?>[];
      if (brandKey != null) searchLists.add(models[brandKey] as List?);
      searchLists.addAll(models.values.where((v) => v != models[brandKey]).cast<List?>());
      outer:
      for (final entry in searchLists) {
        if (entry == null) continue;
        for (final m in entry) {
          if (m is! Map) continue;
          final name = (m['model'] as String?) ?? '';
          final n = _normModel(name);
          final nb = _normBase(name);
          if (targets.contains(n) ||
              targets.contains(nb) ||
              targets.contains(stripBrand(n)) ||
              targets.contains(stripBrand(nb))) {
            match = Map<String, dynamic>.from(m);
            break outer;
          }
        }
      }
      if (match != null && mounted) {
        setState(() => _catalogModel = match);
        _syncRam();
        _fetchQuote();
      }
    } catch (e) {
      debugPrint('sellCatalog load error: $e');
    }
  }

  static int _ramGb(String s) =>
      int.tryParse(RegExp(r'(\d+)').firstMatch(s)?.group(1) ?? '0') ?? 0;

  // "128 GB" / "128GB" / "128 gb" -> "128gb"; "1 TB" -> "1tb"
  static String _normStorage(String s) =>
      s.toLowerCase().replaceAll(' ', '');

  List<String> _ramOptionsFor(String storage) {
    final m = _catalogModel;
    if (m == null) return const [];
    final rams = <String>[];
    for (final v in (m['variants'] as List? ?? [])) {
      if (v is! Map) continue;
      final r = (v['ram'] as String?) ?? '';
      if (r.isNotEmpty &&
          _normStorage((v['storage'] as String?) ?? '') == _normStorage(storage)) {
        rams.add(r);
      }
    }
    if (rams.isEmpty) {
      // No variant row for this exact storage: fall back to the model's rams.
      for (final v in (m['variants'] as List? ?? [])) {
        if (v is! Map) continue;
        final r = (v['ram'] as String?) ?? '';
        if (r.isNotEmpty) rams.add(r);
      }
    }
    return rams.toSet().toList()
      ..sort((a, b) => _ramGb(a).compareTo(_ramGb(b)));
  }

  void _syncRam() {
    final opts = _ramOptionsFor(_selectedStorage ?? '');
    _ramOptions = opts;
    if (opts.isEmpty) {
      _selectedRam = null;
    } else if (_selectedRam == null || !opts.contains(_selectedRam)) {
      _selectedRam = opts.first;
    }
  }

  // ── Build defects list for API ────────────────────────────────────────────
  // IMPORTANT: only real faults go in `defects` (same as the website).
  // Screen state (cracked / chipped / scratches / spots / touch fault) goes ONLY in
  // `screen_condition`. Anything unknown in `defects` is charged an extra 8% by the backend.
  List<String> _buildDefects() {
    final d = <String>[];
    if (!_callsWorking)   d.add('calls_not_working');
    if (!_screenOriginal) d.add('screen_not_original');
    _faults.forEach((k, v) { if (v) d.add(_faultApiKeys[k] ?? k); });
    return d.toSet().toList();
  }

  // ── Cosmetic condition for API ────────────────────────────────────────────
  // Same rule as the website (deriveCondition in sellCondition.ts): the look comes from the
  // SCREEN only. Body damage is priced separately through body_condition, and a screen that
  // needs repair (cracked / chipped / touch fault / lines / heavy spots / major tint) is
  // paid for by its repair cost, so cosmetic is forced 'flawless'. A non-original screen
  // also forces 'flawless'. Only a screen that is merely worn gets 'good'.
  static const _repairGradeScreenStates = {
    'touch_fault', 'cracked', 'chipped', 'lines_visible', 'spots_heavy', 'tint_major',
  };

  // UI option list order — index maps to these exact website state ids
  static const List<String> _screenStateIds = [
    'flawless', 'scratches_minor', 'scratches_major', 'spots_few', 'spots_many',
    'spots_heavy', 'faded_edges', 'tint_minor', 'tint_major', 'lines_visible',
    'chipped', 'cracked',
  ];

  int get _screenStateIndex {
    final i = _screenStateIds.indexOf(_screenState);
    return i < 0 ? 0 : i;
  }

  String get _cosmeticCondition {
    final s = _screenConditionApi;
    if (!_screenOriginal) return 'flawless';
    if (_repairGradeScreenStates.contains(s)) return 'flawless';
    if (s == 'flawless') return 'flawless';
    return 'good';
  }

  // ── Screen condition key for API ──────────────────────────────────────────
  // Touch question (Section 1) overrides everything; otherwise the selected state.
  String get _screenConditionApi =>
      !_touchWorking ? 'touch_fault' : _screenState;

  // ── Age period for API ────────────────────────────────────────────────────
  // Website behaviour: warranty OFF -> over-11-month bucket; warranty ON with no
  // explicit age choice -> the 6-11-month default bucket (never the over-11 one).
  String get _agePeriodApi {
    if (!_underWarranty) return 'above_11_months';
    switch (_agePeriod) {
      case '0_to_3_months':  return 'below_3_months';
      case '3_to_6_months':  return '3_to_6_months';
      case '6_to_9_months':  return '6_to_11_months';
      case 'above_9_months': return 'above_11_months'; // explicitly chosen
      default:               return '6_to_11_months';
    }
  }

  // ── Battery health for API ────────────────────────────────────────────────
  String get _batteryHealthApi {
    if (_batteryHealth == '80_to_85') return '75_to_85';
    if (_batteryHealth == 'below_80') return 'below_75';
    return 'above_85';
  }

  // ── Fetch quote from same endpoint the website uses ───────────────────────
  // POST /api/phones/quote — same as website's createPhoneQuote()
  Future<void> _fetchQuote() async {
    final storage = _selectedStorage;
    if (storage == null) return; // wait until storage is selected
    
    final seq = ++_quoteSeq;
    setState(() => _isFetchingQuote = true);
    try {
      final accessories = <String>[];
      if (_hasBox)     accessories.add('Original Box');
      if (_hasCharger) accessories.add('Original Charger');
      if (_hasBill)    accessories.add('Valid Bill');

      debugPrint('🔍 QUOTE REQUEST: brand=${widget.brand} model=${widget.model} storage=$storage ram=${_ramOptions.isNotEmpty ? (_selectedRam ?? '') : ''} accessories=$accessories');

      final res = await API.instance.authPost(
        '/phones/quote',
        {
          'brand':                   widget.brand,
          'model':                   widget.model,
          'storage':                 storage,
          // Website sends ram if the catalog has RAM variants for this storage,
          // even when only one RAM option exists (e.g., S26 5G 128GB has only
          // "12 GB" but still sends ram:"12 GB", not ""). Send "" only when
          // the catalog has zero RAM entries for the storage (Apple, etc.).
          'ram':                     _ramOptions.isNotEmpty ? (_selectedRam ?? '') : '',
          'powers_on':               _powersOn,
          'activation_lock_cleared': _activationClear,
          'liquid_damage':           _liquidDamage,
          'cosmetic_condition':      _cosmeticCondition,
          'screen_condition':        _screenConditionApi,
          'body_condition':          _panelBroken
              ? 'panel_broken'
              : _bodyDents
                  ? 'dents_bent'
                  : _bodyScratched
                      ? 'minor_scratches'
                      : 'flawless',
          'battery_health':          _isApple ? _batteryHealthApi : 'above_85',
          'defects':                 _buildDefects(),
          'accessories':             accessories,
          'under_warranty':          _underWarranty,
          'age_period':              _agePeriodApi,
          'stylus_available':        _stylusAvailable,
        },
      );
      if (seq != _quoteSeq) return; // a newer request is in flight, drop this one
      final d = res.data['data'] as Map<String, dynamic>?;
      if (d != null && mounted) {
        setState(() {
          _apiQuote       = (d['offerAmount'] as num?)?.toInt() ?? 0;
          _isManualReview = d['status'] == 'requires_manual_review';
          _isFetchingQuote = false;
        });
      }
    } catch (e) {
      debugPrint('Quote API error: $e');
      if (mounted && seq == _quoteSeq) setState(() => _isFetchingQuote = false);
    }
  }

  // Helper: setState + refetch quote + refetch config when storage changed
  void _update(VoidCallback fn) {
    final prevStorage = _selectedStorage;
    setState(fn);
    _fetchQuote();
    // If storage changed, fetch the new config row
    if (_selectedStorage != prevStorage) {
      _fetchStorageConfig();
    }
  }

  // "128 GB" -> 128, "1 TB" -> 1024 (so 64 < 128 < 256 < 1 TB)
  int _storageGb(String s) {
    final m = RegExp(r'(\d+)\s*(tb|gb)?', caseSensitive: false).firstMatch(s);
    if (m == null) return 0;
    final n = int.tryParse(m.group(1)!) ?? 0;
    return (m.group(2)?.toLowerCase() == 'tb') ? n * 1024 : n;
  }

  String _maskedPrice(int q) {
    final s = q.toString();
    return '₹${s[0]}${List.filled(s.length - 1, 'x').join()}';
  }

  @override
  Widget build(BuildContext context) {
    final configsAsync = ref.watch(sellModelConfigsProvider(_configKey));
    final isLoggedIn   = ref.watch(authProvider).state.isLoggedIn;
    final quote        = _apiQuote;

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: Text('${widget.brand} ${widget.model}',
            style: const TextStyle(fontSize: 16)),
        backgroundColor: FD.primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: configsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
            message: 'Failed to load pricing',
            onRetry: () => ref.invalidate(sellModelConfigsProvider(_configKey))),
        data: (configs) {
          if (configs.isEmpty) {
            return EmptyState(
                message: 'No pricing available for ${widget.model}.',
                icon: Icons.info_outline);
          }

          // DB-backed storages (have real base_price rows)
          final dbStorages = configs
              .map((c) => c['storage'] as String? ?? '')
              .where((s) => s.isNotEmpty)
              .toSet()
              .toList();

          // Merge catalog storages so variants missing from DB still appear.
          // Catalog uses normalised keys ("256 GB", "512 GB", etc.); DB may differ.
          final catalogStorages = (_catalogModel?['variants'] as List? ?? [])
              .whereType<Map>()
              .map((v) => (v['storage'] as String?) ?? '')
              .where((s) => s.isNotEmpty)
              .toList();
          final allStorageSet = <String>{...dbStorages};
          for (final cs in catalogStorages) {
            // Add if no DB row already matches (case-insensitive / space-insensitive).
            final csNorm = _normStorage(cs);
            final alreadyPresent = dbStorages
                .any((ds) => _normStorage(ds) == csNorm);
            if (!alreadyPresent) allStorageSet.add(cs);
          }

          final storages = allStorageSet.toList()
            ..sort((a, b) => _storageGb(a).compareTo(_storageGb(b)));

          if (_selectedStorage == null && storages.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || _selectedStorage != null) return;
              setState(() {
                _selectedStorage = storages.first;
                _syncRam();
              });
              _fetchQuote();
              _fetchStorageConfig(); // fetch config row via website's endpoint
            });
          }

          // Display the amounts the quote engine really adds (rules.accessories: box 300, charger 300, bill 200),
          // not sell_price_configs.box_bonus, which the quote API does not use.
          const boxBonus     = 300;
          const chargerBonus = 300;
          const billBonus    = 200;

          // Base price from the dedicated /api/sell-pricing/config endpoint —
          // same endpoint the website uses. It returns the single best-matched
          // config row for brand+model+storage, handling duplicates correctly.
          final basePrice = (_storageConfig?['base_price'] as num?)?.toInt() ?? 0;

          // RAM adjustment — exact port of website's wp() / Rn() function
          // (from index-BaYd5UvC.js: function wp(ram, ramOptions, brand))
          // - Apple → always 0
          // - Budget brands (Tecno/Techno/Itel/Infinix/Lava): step = 400, baseline = 4
          // - Others: step = 1000, baseline = 6
          // - If ramOptions list provided: sort ascending, index of selected RAM × step
          //   (index 0 = cheapest → 0 adjustment)
          // - Else if ram > baseline: max(step, round((ram-baseline)/2)*step)
          // - Else if ram < baseline: -step
          // Outer Rn(): cap at ±14% when base_price < 20000
          int ramAdjust = 0;
          if (_ramOptions.isNotEmpty && _selectedRam != null && _selectedRam!.isNotEmpty &&
              !widget.brand.toLowerCase().contains('apple')) {
            final isBudget = RegExp(r'tecno|techno|itel|infinix|lava', caseSensitive: false)
                .hasMatch(widget.brand);
            final step = isBudget ? 400 : 1000;
            final defaultBaseline = isBudget ? 4 : 6;
            final selectedGb = _ramGb(_selectedRam!);

            // Sort available RAM options ascending
            final sortedGbs = _ramOptions
                .map(_ramGb)
                .where((g) => g > 0)
                .toSet()
                .toList()
              ..sort();

            if (sortedGbs.isNotEmpty) {
              final idx = sortedGbs.indexOf(selectedGb);
              if (idx == 0) {
                ramAdjust = 0; // cheapest RAM → no adjustment
              } else if (idx > 0) {
                ramAdjust = idx * step; // each step up = +step
              } else {
                // selected RAM not found in list — fall back to baseline calc
                final baseline = sortedGbs.first;
                if (selectedGb == baseline) {
                  ramAdjust = 0;
                } else if (selectedGb > baseline) {
                  final delta = selectedGb - baseline;
                  ramAdjust = step.clamp(step, ((delta / 2).round() * step));
                } else {
                  ramAdjust = -step;
                }
              }
            } else {
              // No options list: use default baseline
              if (selectedGb == defaultBaseline) {
                ramAdjust = 0;
              } else if (selectedGb > defaultBaseline) {
                final delta = selectedGb - defaultBaseline;
                ramAdjust = step.clamp(step, ((delta / 2).round() * step));
              } else {
                ramAdjust = -step;
              }
            }

            // Cap at ±14% when base_price < 20000
            if (basePrice > 0 && basePrice < 20000) {
              final cap = (basePrice * 0.14).round();
              ramAdjust = ramAdjust.clamp(-cap, cap);
            }
          }
          final displayBase = basePrice + ramAdjust;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── BANNER ──────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: FD.primaryGrad,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(
                      color: FD.primary.withValues(alpha: 0.25),
                      blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: Row(children: [
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${widget.brand} ${widget.model}',
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        const Text('Starting Base Price', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        const Text('100% Flawless Benchmark', style: TextStyle(color: Colors.white54, fontSize: 10)),
                        const SizedBox(height: 6),
                        Text(
                            _isFetchingConfig
                                ? '…'
                                : displayBase > 0
                                    ? K.inrFull(displayBase)
                                    : '…',
                            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        const Text(
                          'Starting base quote. Your answers below will\ngenerate your final spot cash quote.',
                          style: TextStyle(color: Colors.white70, fontSize: 10),
                        ),
                        const SizedBox(height: 10),
                        // Quote chip
                        if (_isFetchingQuote)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(mainAxisSize: MainAxisSize.min, children: [
                              SizedBox(width: 10, height: 10,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                              SizedBox(width: 6),
                              Text('Calculating...', style: TextStyle(color: Colors.white, fontSize: 11)),
                            ]),
                          )
                        else if (quote > 0)
                          isLoggedIn
                            ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: _isManualReview
                                      ? Colors.orange.withValues(alpha: 0.3)
                                      : Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(
                                    _isManualReview ? Icons.info_outline : Icons.check_circle_rounded,
                                    color: Colors.white, size: 13),
                                  const SizedBox(width: 4),
                                  Text(
                                    _isManualReview
                                        ? 'Inspection quote: ${K.inr(quote)}'
                                        : 'Your price: ${K.inr(quote)}',
                                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                                ]),
                              )
                            : GestureDetector(
                                onTap: () {
                                  final enc = Uri.encodeComponent(
                                      '/sell/${Uri.encodeComponent(widget.brand)}/${Uri.encodeComponent(widget.model)}');
                                  context.push('/login?redirectTo=$enc');
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                                  ),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    const Icon(Icons.lock_rounded, color: Colors.white, size: 13),
                                    const SizedBox(width: 4),
                                    Text('Login for final price: ${_maskedPrice(quote)}',
                                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                                  ]),
                                ),
                              ),
                      ],
                    )),
                    const Icon(Icons.phone_android, color: Colors.white24, size: 56),
                  ]),
                ),
                const SizedBox(height: 20),

                // ── STORAGE SELECTOR ────────────────────────────────────
                if (storages.length > 1) ...[
                  const FormLabel(text: 'Storage Variant', required: true),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: storages.map((s) {
                      final sel = _selectedStorage == s;
                      return GestureDetector(
                        onTap: () => _update(() {
                          _selectedStorage = s;
                          _syncRam();
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: sel ? FD.primary : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: sel ? FD.primary : FD.border, width: sel ? 2 : 1),
                          ),
                          child: Text(s, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                              color: sel ? Colors.white : FD.heading)),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                ],

                // ── RAM SELECTOR (same variant chips as the website) ──────
                if (_ramOptions.length > 1) ...[
                  const FormLabel(text: 'RAM Variant', required: true),
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: _ramOptions.map((r) {
                      final sel = _selectedRam == r;
                      return GestureDetector(
                        onTap: () => _update(() => _selectedRam = r),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: sel ? FD.primary : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: sel ? FD.primary : FD.border, width: sel ? 2 : 1),
                          ),
                          child: Text(r, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                              color: sel ? Colors.white : FD.heading)),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                ],

                // ── SECTION 1: Device Power & Security ──────────────────
                _QSection(
                  number: '1', title: 'Device Power & Security', subtitle: 'Mandatory Verification',
                  child: Column(children: [
                    _YesNoRow(
                      question: 'Does phone turn on & stay on?',
                      hint: 'Powers on without being plugged in',
                      warning: '⚠️ Non-powering devices are routed to manual doorstep physical inspection.',
                      value: _powersOn, positiveIsYes: true,
                      onChange: (v) => _update(() => _powersOn = v),
                    ),
                    _divider(),
                    _YesNoRow(
                      question: 'Activation locks removed?',
                      hint: 'iCloud, Google, Mi Account logged out',
                      warning: '⚠️ Accounts must be signed out before or during technician pickup.',
                      value: _activationClear, positiveIsYes: true,
                      onChange: (v) => _update(() => _activationClear = v),
                    ),
                    _divider(),
                    _YesNoRow(
                      question: 'Any liquid or water exposure?',
                      hint: 'Dropped in water, steam, or moisture',
                      warning: '⚠️ Liquid-damaged phones require physical inspection for safety.',
                      value: _liquidDamage, positiveIsYes: false, yesFirst: false,
                      onChange: (v) => _update(() => _liquidDamage = v),
                    ),
                    _divider(),
                    _YesNoRow(
                      question: 'Are you able to make and receive calls?',
                      hint: 'Check your phone for network or calling problems.',
                      warning: '⚠️ A phone that cannot make or receive calls is priced after a physical check. The amount shown is only a rough estimate.',
                      value: _callsWorking, positiveIsYes: true,
                      onChange: (v) => _update(() => _callsWorking = v),
                    ),
                    _divider(),
                    _YesNoRow(
                      question: "Is your phone's screen original?",
                      hint: 'Choose Yes if the screen was never changed, or was changed by an authorised service centre.',
                      value: _screenOriginal, positiveIsYes: true,
                      onChange: (v) => _update(() => _screenOriginal = v),
                    ),
                    _divider(),
                    _YesNoRow(
                      question: "Is your device's touch screen working properly?",
                      hint: 'Check the touch screen: no dead areas, no ghost touches.',
                      value: _touchWorking, positiveIsYes: true,
                      onChange: (v) => _update(() => _touchWorking = v),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),

                // ── SECTION 2: Body defects ──────────────────────────────
                _QSection(
                  number: '2',
                  title: 'Select Body Defects',
                  subtitle: 'Tick what is wrong. Leave unticked if no damage.',
                  child: Column(children: [
                    _CheckRow(label: 'Scratches on device body', checked: _bodyScratched,
                        onChange: (v) => _update(() => _bodyScratched = v)),
                    _CheckRow(label: 'Dents / bent frame', checked: _bodyDents,
                        onChange: (v) => _update(() => _bodyDents = v)),
                    _CheckRow(label: 'Back panel missing/broken', checked: _panelBroken,
                        onChange: (v) => _update(() => _panelBroken = v)),
                  ]),
                ),
                const SizedBox(height: 12),

                // ── SECTION 3: Screen Condition ──────────────────────────
                _QSection(
                  number: '3', title: 'Screen Condition',
                  subtitle: 'Check the glass on the front of the phone',
                  child: _MultiOptionQ(
                    question: 'Screen physical condition',
                    hint: 'Pick the option that best matches the display. Touch problems are asked separately above.',
                    options: const [
                      _MultiOpt(id: 0,  label: 'No scratches, spots or cracks',                 badge: 'Flawless', color: _badgeGreen),
                      _MultiOpt(id: 1,  label: '1-2 light scratches on screen',                 badge: 'Worn',     color: _badgeGreen),
                      _MultiOpt(id: 2,  label: 'More than 2 scratches / heavy scratches',       badge: 'Worn',     color: _badgeOrange),
                      _MultiOpt(id: 3,  label: 'Few white spots on the display',                 badge: 'Worn',     color: _badgeOrange),
                      _MultiOpt(id: 4,  label: 'Many spots / dead pixels on display',           badge: 'Worn',     color: _badgeOrange),
                      _MultiOpt(id: 5,  label: 'Heavy spots or discoloration patches',          badge: 'Repair',   color: _badgeRed),
                      _MultiOpt(id: 6,  label: 'Faded edges / uneven brightness',               badge: 'Worn',     color: _badgeOrange),
                      _MultiOpt(id: 7,  label: 'Slight yellowish tint',                          badge: 'Worn',     color: _badgeOrange),
                      _MultiOpt(id: 8,  label: 'Strong yellow / pink tint',                      badge: 'Repair',   color: _badgeRed),
                      _MultiOpt(id: 9,  label: 'Visible line / dead strip / dead spot on display', badge: 'Repair', color: _badgeRed),
                      _MultiOpt(id: 10, label: 'Chipped / cracked outside the display area',    badge: 'Repair',   color: _badgeRed),
                      _MultiOpt(id: 11, label: 'Screen cracked / glass broken',                 badge: 'Repair',   color: _badgeRed),
                    ],
                    selected: _screenStateIndex,
                    onSelect: (i) => _update(() => _screenState = _screenStateIds[i]),
                  ),
                ),
                const SizedBox(height: 12),

                // ── SECTION 4: Battery (Apple only) ─────────────────────
                if (_isApple) ...[
                  _QSection(
                    number: '4', title: 'iPhone Battery Health (Maximum Capacity %)',
                    subtitle: 'Settings > Battery > Battery Health',
                    child: Column(children: [
                      _BatteryOption(id: 'above_85', label: '🔋 Above 85%',
                          subtitle: 'Maximum capacity 85% or above, normal backup',
                          badge: 'Optimal', badgeColor: FD.success,
                          selected: _batteryHealth == 'above_85',
                          onTap: () => _update(() => _batteryHealth = 'above_85')),
                      _divider(),
                      _BatteryOption(id: '80_to_85', label: '⚡ 80% to 85%',
                          subtitle: 'Maximum capacity between 80% and 85%',
                          badge: 'Normal', badgeColor: FD.warning,
                          selected: _batteryHealth == '80_to_85',
                          onTap: () => _update(() => _batteryHealth = '80_to_85')),
                      _divider(),
                      _BatteryOption(id: 'below_80', label: '⚠️ Below 80%',
                          subtitle: 'Maximum capacity below 80% or service recommendation',
                          badge: 'Service Alert', badgeColor: FD.error,
                          selected: _batteryHealth == 'below_80',
                          onTap: () => _update(() => _batteryHealth = 'below_80')),
                    ]),
                  ),
                  const SizedBox(height: 12),
                ],

                // ── SECTION 5: Other Known Faults ───────────────────────
                _QSection(
                  number: _isApple ? '5' : '4',
                  title: 'Other Known Faults',
                  subtitle: 'Leave unchecked if working',
                  child: Column(
                    children: _faults.keys.map((id) => _CheckRow(
                      label: _faultLabels[id]!,
                      checked: _faults[id]!,
                      onChange: (v) => _update(() => _faults[id] = v),
                    )).toList(),
                  ),
                ),
                const SizedBox(height: 12),

                // ── SECTION 6: Warranty & eSIM ───────────────────────────
                _QSection(
                  number: _isApple ? '6' : '5',
                  title: 'Warranty & eSIM',
                  subtitle: 'Better price under warranty',
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Is your device under manufacturer warranty?',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: FD.heading)),
                    const SizedBox(height: 4),
                    const Text('You get a better price if it is under manufacturer warranty. If not, we price it as older than 11 months.',
                        style: TextStyle(fontSize: 11, color: FD.secondaryText)),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: _SmallYesNo(label: 'Yes', selected: _underWarranty, isPositive: true,
                          onTap: () => _update(() {
                            _underWarranty = true;
                            // Website default when warranty is switched on:
                            // 6-11 months bucket, not "older than 11 months".
                            if (_agePeriod == 'above_9_months') _agePeriod = '6_to_9_months';
                          }))),
                      const SizedBox(width: 10),
                      Expanded(child: _SmallYesNo(label: 'No', selected: !_underWarranty, isPositive: false,
                          onTap: () => _update(() => _underWarranty = false))),
                    ]),

                    if (_underWarranty) ...[
                      const SizedBox(height: 14),
                      const Text('How long have you owned the device?',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: FD.heading)),
                      const SizedBox(height: 4),
                      const Text('Device age helps us give the most accurate price.',
                          style: TextStyle(fontSize: 11, color: FD.secondaryText)),
                      const SizedBox(height: 10),
                      ...[
                        {'id': '0_to_3_months',  'label': 'Below 3 months',      'badge': '100%',   'color': FD.success},
                        {'id': '3_to_6_months',  'label': '3 to 6 months',       'badge': '-6.55%', 'color': FD.warning},
                        {'id': '6_to_9_months',  'label': '6 to 11 months',      'badge': '-9.22%', 'color': FD.warning},
                        {'id': 'above_9_months', 'label': 'Older than 11 months','badge': '-20%',   'color': FD.error},
                      ].map((opt) {
                        final isSel = _agePeriod == opt['id'];
                        final bc = opt['color'] as Color;
                        return GestureDetector(
                          onTap: () => _update(() => _agePeriod = opt['id'] as String),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: isSel ? FD.primary.withValues(alpha: 0.06) : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: isSel ? FD.primary : FD.border, width: isSel ? 2 : 1),
                            ),
                            child: Row(children: [
                              Container(width: 16, height: 16,
                                decoration: BoxDecoration(shape: BoxShape.circle,
                                    border: Border.all(color: isSel ? FD.primary : FD.secondaryText, width: 2),
                                    color: isSel ? FD.primary : Colors.transparent),
                                child: isSel ? const Icon(Icons.circle, size: 7, color: Colors.white) : null),
                              const SizedBox(width: 10),
                              Expanded(child: Text(opt['label'] as String,
                                  style: TextStyle(fontSize: 13,
                                      fontWeight: isSel ? FontWeight.w700 : FontWeight.w400,
                                      color: isSel ? FD.heading : FD.secondaryText))),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(color: bc.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                                child: Text(opt['badge'] as String,
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: bc))),
                            ]),
                          ),
                        );
                      }),
                    ],

                    const SizedBox(height: 16),
                    const Text('How many eSIMs does your device support?',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: FD.heading)),
                    const SizedBox(height: 4),
                    const Text('Choose "Dual eSIM" if your device supports two eSIMs. Otherwise choose "Single eSIM".',
                        style: TextStyle(fontSize: 11, color: FD.secondaryText)),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: _SmallSelect(label: 'Single eSIM', selected: _esim == 'single',
                          onTap: () => setState(() => _esim = 'single'))),
                      const SizedBox(width: 10),
                      Expanded(child: _SmallSelect(label: 'Dual eSIM', selected: _esim == 'dual',
                          onTap: () => setState(() => _esim = 'dual'))),
                    ]),

                    if (_isStylusModel) ...[
                      const SizedBox(height: 16),
                      _YesNoRow(
                        question: 'Do you have the original stylus (S-Pen)?',
                        hint: 'A missing S-Pen reduces the price by ₹1,500 on stylus models.',
                        value: _stylusAvailable, positiveIsYes: true,
                        onChange: (v) => _update(() => _stylusAvailable = v),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(height: 12),

                // ── SECTION 7: Accessories ──────────────────────────────
                _QSection(
                  number: _isApple ? '7' : '6',
                  title: 'Included Original Accessories',
                  subtitle: 'Select included items',
                  child: Column(children: [
                    _AccessoryRow(icon: Icons.inventory_2_outlined, label: 'Original Box with IMEI',
                        bonus: '+₹$boxBonus', checked: _hasBox,
                        onTap: () => _update(() => _hasBox = !_hasBox)),
                    _divider(),
                    _AccessoryRow(icon: Icons.cable, label: 'Original Brand Charger',
                        bonus: '+₹$chargerBonus', checked: _hasCharger,
                        onTap: () => _update(() => _hasCharger = !_hasCharger)),
                    _divider(),
                    _AccessoryRow(icon: Icons.receipt_outlined, label: 'Valid Bill',
                        bonus: '+₹$billBonus', checked: _hasBill,
                        onTap: () => _update(() => _hasBill = !_hasBill)),
                  ]),
                ),

                SizedBox(height: MediaQuery.of(context).padding.bottom + 80),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: configsAsync.maybeWhen(
        data: (configs) => configs.isEmpty ? null : _BottomBar(
          quote: quote,
          isLoading: _isFetchingQuote,
          isManualReview: _isManualReview,
          isLoggedIn: isLoggedIn,
          onTap: () {
            if (!isLoggedIn) {
              final enc = Uri.encodeComponent(
                  '/sell/${Uri.encodeComponent(widget.brand)}/${Uri.encodeComponent(widget.model)}');
              context.push('/login?redirectTo=$enc');
              return;
            }
            context.push('/sell-schedule', extra: {
              'brand':           widget.brand,
              'model':           widget.model,
              'storage':         _selectedStorage ?? '',
              'condition':       _isManualReview ? 'Inspection Required' : 'Excellent',
              'estimated_price': quote,
            });
          },
        ),
        orElse: () => null,
      ),
    );
  }

  Widget _divider() => const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Divider(height: 1));
}

// ─── Color constants ──────────────────────────────────────────────────────────
const _badgeGreen  = Color(0xFF22C55E);
const _badgeOrange = Color(0xFFF59E0B);
const _badgeRed    = Color(0xFFEF4444);

// ─── Multi-option data class ──────────────────────────────────────────────────
class _MultiOpt {
  final int    id;
  final String label;
  final String badge;
  final Color  color;
  const _MultiOpt({required this.id, required this.label, required this.badge, required this.color});
}

// ─── Multi-option question ────────────────────────────────────────────────────
class _MultiOptionQ extends StatelessWidget {
  final String            question;
  final String            hint;
  final List<_MultiOpt>   options;
  final int               selected;
  final ValueChanged<int> onSelect;
  const _MultiOptionQ({required this.question, required this.hint,
      required this.options, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(question, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: FD.heading)),
      const SizedBox(height: 2),
      Text(hint, style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
      const SizedBox(height: 10),
      ...options.map((opt) {
        final isSel = selected == opt.id;
        return GestureDetector(
          onTap: () => onSelect(opt.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSel ? FD.primary.withValues(alpha: 0.06) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: isSel ? FD.primary : FD.border, width: isSel ? 2 : 1),
            ),
            child: Row(children: [
              Container(width: 16, height: 16,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    border: Border.all(color: isSel ? FD.primary : FD.secondaryText, width: 2),
                    color: isSel ? FD.primary : Colors.transparent),
                child: isSel ? const Icon(Icons.circle, size: 7, color: Colors.white) : null),
              const SizedBox(width: 10),
              Expanded(child: Text(opt.label,
                  style: TextStyle(fontSize: 13,
                      fontWeight: isSel ? FontWeight.w700 : FontWeight.w400,
                      color: isSel ? FD.heading : FD.secondaryText))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: opt.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Text(opt.badge, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: opt.color))),
            ]),
          ),
        );
      }),
    ]);
  }
}

// ─── Accessory row ────────────────────────────────────────────────────────────
class _AccessoryRow extends StatelessWidget {
  final IconData icon;
  final String   label;
  final String   bonus;
  final bool     checked;
  final VoidCallback onTap;
  const _AccessoryRow({required this.icon, required this.label, required this.bonus,
      required this.checked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 20, height: 20,
            decoration: BoxDecoration(
              color: checked ? FD.success : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: checked ? FD.success : FD.border, width: 2),
            ),
            child: checked ? const Icon(Icons.check, size: 13, color: Colors.white) : null,
          ),
          const SizedBox(width: 12),
          Container(width: 32, height: 32,
            decoration: BoxDecoration(color: FD.softMint, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: FD.primary, size: 16)),
          const SizedBox(width: 10),
          Expanded(child: Text(label,
              style: TextStyle(fontSize: 13,
                  fontWeight: checked ? FontWeight.w600 : FontWeight.w400,
                  color: checked ? FD.heading : FD.secondaryText))),
          Text(bonus, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: FD.success)),
        ]),
      ),
    );
  }
}

// ─── Section wrapper ──────────────────────────────────────────────────────────
class _QSection extends StatelessWidget {
  final String  number;
  final String  title;
  final String? subtitle;
  final Widget  child;
  const _QSection({required this.number, required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FD.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 24, height: 24,
            decoration: BoxDecoration(color: FD.primary, borderRadius: BorderRadius.circular(6)),
            child: Center(child: Text(number,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)))),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: FD.heading)),
            if (subtitle != null)
              Text(subtitle!, style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
          ])),
        ]),
        const SizedBox(height: 14),
        child,
      ]),
    );
  }
}

// ─── Yes/No row ───────────────────────────────────────────────────────────────
class _YesNoRow extends StatelessWidget {
  final String             question;
  final String             hint;
  final String?            warning;
  final bool               value;
  final bool               positiveIsYes;
  final bool               yesFirst;
  final ValueChanged<bool> onChange;
  const _YesNoRow({required this.question, required this.hint, this.warning,
      required this.value, required this.positiveIsYes, required this.onChange,
      this.yesFirst = true});

  @override
  Widget build(BuildContext context) {
    final isBadState = positiveIsYes ? !value : value;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(question, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: FD.heading)),
      const SizedBox(height: 2),
      Text(hint, style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: _SmallYesNo(label: yesFirst ? 'Yes' : 'No',
            selected: yesFirst ? value : !value,
            isPositive: yesFirst ? positiveIsYes : !positiveIsYes,
            onTap: () => onChange(yesFirst ? true : false))),
        const SizedBox(width: 8),
        Expanded(child: _SmallYesNo(label: yesFirst ? 'No' : 'Yes',
            selected: yesFirst ? !value : value,
            isPositive: yesFirst ? !positiveIsYes : positiveIsYes,
            onTap: () => onChange(yesFirst ? false : true))),
      ]),
      if (warning != null && isBadState) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFED7AA)),
          ),
          child: Text(warning!, style: const TextStyle(fontSize: 11, color: Color(0xFF92400E))),
        ),
      ],
    ]);
  }
}

// ─── Small Yes/No button ──────────────────────────────────────────────────────
class _SmallYesNo extends StatelessWidget {
  final String label; final bool selected; final bool isPositive; final VoidCallback onTap;
  const _SmallYesNo({required this.label, required this.selected, required this.isPositive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = isPositive ? FD.success : FD.error;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120), height: 40,
        decoration: BoxDecoration(
          color: selected ? c.withValues(alpha: 0.1) : FD.lightGrey,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? c : FD.border, width: selected ? 2 : 1),
        ),
        child: Center(child: Text(label,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                color: selected ? c : FD.secondaryText))),
      ),
    );
  }
}

// ─── Small Select button ──────────────────────────────────────────────────────
class _SmallSelect extends StatelessWidget {
  final String label; final bool selected; final VoidCallback onTap;
  const _SmallSelect({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120), height: 40,
        decoration: BoxDecoration(
          color: selected ? FD.primary : FD.lightGrey,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? FD.primary : FD.border, width: selected ? 2 : 1),
        ),
        child: Center(child: Text(label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                color: selected ? Colors.white : FD.secondaryText))),
      ),
    );
  }
}

// ─── Checkbox row ─────────────────────────────────────────────────────────────
class _CheckRow extends StatelessWidget {
  final String label; final bool checked; final ValueChanged<bool> onChange;
  const _CheckRow({required this.label, required this.checked, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChange(!checked),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 120), width: 20, height: 20,
            decoration: BoxDecoration(
              color: checked ? FD.error : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: checked ? FD.error : FD.border, width: 2),
            ),
            child: checked ? const Icon(Icons.check, size: 13, color: Colors.white) : null,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label,
              style: TextStyle(fontSize: 12,
                  color: checked ? FD.heading : FD.secondaryText,
                  fontWeight: checked ? FontWeight.w600 : FontWeight.w400))),
        ]),
      ),
    );
  }
}

// ─── Battery option ───────────────────────────────────────────────────────────
class _BatteryOption extends StatelessWidget {
  final String id; final bool selected; final String label;
  final String subtitle; final String badge; final Color badgeColor; final VoidCallback onTap;
  const _BatteryOption({required this.id, required this.selected, required this.label,
      required this.subtitle, required this.badge, required this.badgeColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? FD.primary.withValues(alpha: 0.04) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? FD.primary : Colors.transparent, width: selected ? 2 : 0),
        ),
        child: Row(children: [
          Container(width: 16, height: 16,
            decoration: BoxDecoration(shape: BoxShape.circle,
                border: Border.all(color: selected ? FD.primary : FD.secondaryText, width: 2),
                color: selected ? FD.primary : Colors.transparent),
            child: selected ? const Icon(Icons.circle, size: 7, color: Colors.white) : null),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: FD.heading)),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Text(badge, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: badgeColor))),
        ]),
      ),
    );
  }
}

// ─── Bottom bar ───────────────────────────────────────────────────────────────
class _BottomBar extends StatelessWidget {
  final int          quote;
  final bool         isLoading;
  final bool         isManualReview;
  final bool         isLoggedIn;
  final VoidCallback onTap;
  const _BottomBar({required this.quote, required this.isLoading,
      required this.isManualReview, required this.isLoggedIn, required this.onTap});

  String _masked(int q) {
    final s = q.toString();
    return '₹${s[0]}${List.filled(s.length - 1, 'x').join()}';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(
          color: FD.background,
          border: Border(top: BorderSide(color: FD.border)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, -2))],
        ),
        child: Row(children: [
          Expanded(child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isManualReview ? 'Inspection Estimate' : 'Your Quote',
                  style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
              if (isLoading)
                const SizedBox(height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2, color: FD.primary))
              else if (isLoggedIn)
                Text(K.inr(quote),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900,
                        color: isManualReview ? FD.warning : FD.primary))
              else
                Row(children: [
                  Text(_masked(quote),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: FD.secondaryText)),
                  const SizedBox(width: 6),
                  const Icon(Icons.lock_rounded, size: 16, color: FD.secondaryText),
                ]),
            ],
          )),
          GestureDetector(
            onTap: onTap,
            child: Container(
              height: 50, width: 160,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: FD.primaryGrad,
                boxShadow: [BoxShadow(color: FD.primary.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Center(child: Text(
                isLoggedIn ? 'Get Quote →' : '🔓 Login to Quote',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
              )),
            ),
          ),
        ]),
      ),
    );
  }
}
