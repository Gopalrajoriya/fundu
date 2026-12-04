import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../buy/buy_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filter(List<Map<String, dynamic>> products) {
    if (_query.isEmpty) return [];
    final q = _query.toLowerCase();
    return products.where((p) {
      final title = (p['title'] as String? ?? '').toLowerCase();
      final brand = (p['brand'] as String? ?? '').toLowerCase();
      final model = (p['model'] as String? ?? '').toLowerCase();
      return title.contains(q) || brand.contains(q) || model.contains(q);
    }).take(40).toList();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(allProductsProvider);

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: TextField(
          controller: _searchCtrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search phones, brands...',
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
            border: InputBorder.none,
            filled: false,
            contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
            prefixIcon: const Icon(Icons.search, color: Colors.white70),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      body: productsAsync.when(
        data: (products) {
          if (_query.isEmpty) {
            return _SearchSuggestions();
          }
          final results = _filter(products);
          if (results.isEmpty) {
            return EmptyState(
              message: 'No results for "$_query"',
              icon: Icons.search_off,
              actionLabel: 'Clear Search',
              onAction: () {
                _searchCtrl.clear();
                setState(() => _query = '');
              },
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    Text('${results.length} results for "$_query"',
                        style: const TextStyle(fontSize: 12, color: FD.secondaryText)),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.62,
                  ),
                  itemCount: results.length,
                  itemBuilder: (ctx, i) => ProductCard(
                    product: results[i],
                    onTap: () => context.push('/product/${results[i]['id']}'),
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const ErrorState(message: 'Failed to load products'),
      ),
    );
  }
}

class _SearchSuggestions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final brands = ['Apple', 'Samsung', 'OnePlus', 'Xiaomi', 'Google'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Browse by Brand', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: FD.heading)),
          const SizedBox(height: 10),
          ...brands.map((b) => ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: FD.lightGrey, borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.phone_android, size: 18, color: FD.primary),
            ),
            title: Text(b, style: const TextStyle(fontSize: 14, color: FD.heading, fontWeight: FontWeight.w500)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 12, color: FD.secondaryText),
            onTap: () => context.push('/brand/$b'),
          )),
        ],
      ),
    );
  }
}
