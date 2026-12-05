import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/brand_logo.dart';

// ─── Providers ────────────────────────────────────────────────────────────────

// Shared provider: 0 = Phones tab, 1 = Laptops tab
// Home screen sets this before navigating to /buy
final buyInitialTabProvider = StateProvider<int>((ref) => 0);

final allProductsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return API.instance.select(
    'products',
    columns: '*',
    filters: [{'field': 'is_approved', 'op': 'eq', 'value': true}],
    sort: {'field': 'is_featured', 'ascending': false},
    limit: 200,
  );
});

// ─── Filter State ─────────────────────────────────────────────────────────────

class ProductFilter {
  final String brand;
  final String condition;
  final int pricePresetIdx;
  final String search;

  const ProductFilter({
    this.brand = 'All',
    this.condition = 'All',
    this.pricePresetIdx = 0,
    this.search = '',
  });

  ProductFilter copyWith({
    String? brand, String? condition, int? pricePresetIdx, String? search,
  }) => ProductFilter(
    brand: brand ?? this.brand,
    condition: condition ?? this.condition,
    pricePresetIdx: pricePresetIdx ?? this.pricePresetIdx,
    search: search ?? this.search,
  );
}

final productFilterProvider = StateProvider<ProductFilter>((ref) => const ProductFilter());

// ─── BuyScreen ────────────────────────────────────────────────────────────────

class BuyScreen extends ConsumerStatefulWidget {
  final int initialTab; // 0 = Phones, 1 = Laptops
  const BuyScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<BuyScreen> createState() => _BuyScreenState();
}

class _BuyScreenState extends ConsumerState<BuyScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
  }
  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Sync tab when provider changes (e.g. user taps Buy Laptop from home)
    final requestedTab = ref.watch(buyInitialTabProvider);
    if (_tabCtrl.index != requestedTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tabCtrl.index != requestedTab) {
          _tabCtrl.animateTo(requestedTab);
          // Reset so next visit defaults to Phones
          ref.read(buyInitialTabProvider.notifier).state = 0;
        }
      });
    }
    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
        title: const Text('Buy Phones'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: FD.orange,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Phones'),
            Tab(text: 'Laptops'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          const _PhonesList(),
          const _LaptopsTab(),
        ],
      ),
    );
  }
}

class _LaptopsTab extends ConsumerStatefulWidget {
  const _LaptopsTab();

  @override
  ConsumerState<_LaptopsTab> createState() => _LaptopsTabState();
}

class _LaptopsTabState extends ConsumerState<_LaptopsTab> {
  final _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(allProductsProvider);

    return productsAsync.when(
      loading: () => GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.62,
        ),
        itemCount: 4,
        itemBuilder: (_, __) => const ShimmerBox(width: double.infinity, height: double.infinity, radius: 14),
      ),
      error: (e, _) => ErrorState(
        message: 'Failed to load laptops',
        onRetry: () => ref.invalidate(allProductsProvider),
      ),
      data: (products) {
        // Only show category == 'laptop'
        var laptops = products.where((p) {
          final cat = (p['category'] as String? ?? '').trim().toLowerCase();
          return cat == 'laptop' || cat == 'laptops';
        }).toList();

        if (laptops.isEmpty) {
          return const EmptyState(
            message: 'No laptops available yet.\nCheck back soon!',
            icon: Icons.laptop,
          );
        }

        // Search filter
        if (_search.isNotEmpty) {
          final q = _search.toLowerCase();
          laptops = laptops.where((p) {
            final title = (p['title'] as String? ?? '').toLowerCase();
            final brand = (p['brand'] as String? ?? '').toLowerCase();
            return title.contains(q) || brand.contains(q);
          }).toList();
        }

        return Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Search laptops...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _search = '');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            if (laptops.isEmpty)
              const Expanded(
                child: EmptyState(
                  message: 'No laptops found',
                  icon: Icons.search_off_rounded,
                ),
              )
            else
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.62,
                  ),
                  itemCount: laptops.length,
                  itemBuilder: (ctx, i) => ProductCard(
                    product: laptops[i],
                    onTap: () => context.push('/product/${laptops[i]['id']}'),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ─── Phones List ─────────────────────────────────────────────────────────────

class _PhonesList extends ConsumerStatefulWidget {
  const _PhonesList();

  @override
  ConsumerState<_PhonesList> createState() => _PhonesListState();
}

class _PhonesListState extends ConsumerState<_PhonesList> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _applyFilters(
    List<Map<String, dynamic>> products,
    ProductFilter filter,
  ) {
    return products.where((p) {
      // Exclude laptops from phones tab
      final cat = (p['category'] as String? ?? '').trim().toLowerCase();
      if (cat == 'laptop' || cat == 'laptops') return false;

      // Brand filter
      if (filter.brand != 'All') {
        final brand = (p['brand'] as String? ?? '').trim().toLowerCase();
        final filterBrand = filter.brand.trim().toLowerCase();
        bool brandMatch = brand == filterBrand;
        // Xiaomi also matches Redmi
        if (filterBrand == 'xiaomi' && brand == 'redmi') brandMatch = true;
        if (filterBrand == 'redmi' && brand == 'xiaomi') brandMatch = true;
        if (!brandMatch) return false;
      }

      // Condition filter
      if (filter.condition != 'All') {
        final cond = (p['condition'] as String? ?? '').toLowerCase();
        if (filter.condition == 'Superb') {
          if (cond != 'superb' && cond != 'excellent') return false;
        } else {
          if (cond != filter.condition.toLowerCase()) return false;
        }
      }

      // Price filter
      final preset = K.pricePresets[filter.pricePresetIdx];
      final price = (p['price'] as num?)?.toInt() ?? 0;
      final minP = preset['min'] as int;
      final maxP = preset['max'] as int;
      if (price < minP || price > maxP) return false;

      // Search
      if (filter.search.isNotEmpty) {
        final q = filter.search.toLowerCase();
        final title = (p['title'] as String? ?? '').toLowerCase();
        final brand = (p['brand'] as String? ?? '').toLowerCase();
        final model = (p['model'] as String? ?? '').toLowerCase();
        if (!title.contains(q) && !brand.contains(q) && !model.contains(q)) return false;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(allProductsProvider);
    final filter = ref.watch(productFilterProvider);

    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Search phones...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        ref.read(productFilterProvider.notifier).update((s) => s.copyWith(search: ''));
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onChanged: (v) {
              ref.read(productFilterProvider.notifier).update((s) => s.copyWith(search: v));
            },
          ),
        ),

        // Brand filter chips with logos
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: K.brands.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final brand = K.brands[i];
              final isSelected = filter.brand == brand;
              return GestureDetector(
                onTap: () => ref.read(productFilterProvider.notifier)
                    .update((s) => s.copyWith(brand: brand)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected ? FD.violet : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isSelected ? FD.violet : FD.border,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (brand != 'All')
                        BrandLogo(brand: brand, size: 20, circular: true),
                      if (brand != 'All') const SizedBox(width: 6),
                      Text(
                        brand,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : FD.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 6),

        // Price filter
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: DropdownButtonFormField<int>(
            value: filter.pricePresetIdx,
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              isDense: true,
            ),
            items: List.generate(
              K.pricePresets.length,
              (i) => DropdownMenuItem(
                value: i,
                child: Text(
                  K.pricePresets[i]['label'] as String,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
            onChanged: (v) {
              if (v != null) {
                ref.read(productFilterProvider.notifier).update(
                  (s) => s.copyWith(pricePresetIdx: v),
                );
              }
            },
          ),
        ),

        // Product grid
        Expanded(
          child: productsAsync.when(
            data: (products) {
              final filtered = _applyFilters(products, filter);
              if (filtered.isEmpty) {
                return EmptyState(
                  message: 'No phones match your filters',
                  icon: Icons.phone_android,
                  actionLabel: 'Clear Filters',
                  onAction: () {
                    ref.read(productFilterProvider.notifier).state = const ProductFilter();
                    _searchCtrl.clear();
                  },
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.62,
                ),
                itemCount: filtered.length,
                itemBuilder: (ctx, i) => ProductCard(
                  product: filtered[i],
                  onTap: () => context.push('/product/${filtered[i]['id']}'),
                ),
              );
            },
            loading: () => GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.62,
              ),
              itemCount: 6,
              itemBuilder: (_, __) => const ShimmerBox(width: double.infinity, height: double.infinity, radius: 14),
            ),
            error: (e, _) => ErrorState(
              message: 'Failed to load products',
              onRetry: () => ref.invalidate(allProductsProvider),
            ),
          ),
        ),
      ],
    );
  }
}
