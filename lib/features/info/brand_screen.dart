import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';

final brandProductsProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, brand) async {
  return API.instance.select(
    'products',
    columns: '*',
    filters: [
      {'field': 'is_approved', 'op': 'eq', 'value': true},
      {'field': 'brand', 'op': 'eq', 'value': brand},
    ],
    sort: {'field': 'is_featured', 'ascending': false},
    limit: 40,
  );
});

class BrandScreen extends ConsumerWidget {
  final String brand;
  const BrandScreen({super.key, required this.brand});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(brandProductsProvider(brand));

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: Text('$brand Phones'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () => context.push('/search')),
        ],
      ),
      body: productsAsync.when(
        data: (products) {
          if (products.isEmpty) {
            return EmptyState(
              message: 'No $brand phones available right now',
              icon: Icons.phone_android,
              actionLabel: 'Browse All',
              onAction: () => context.go('/buy'),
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
            itemCount: products.length,
            itemBuilder: (ctx, i) => ProductCard(
              product: products[i],
              onTap: () => context.push('/product/${products[i]['id']}'),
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
          message: 'Failed to load $brand phones',
          onRetry: () => ref.invalidate(brandProductsProvider(brand)),
        ),
      ),
    );
  }
}
