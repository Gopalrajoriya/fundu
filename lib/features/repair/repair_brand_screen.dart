import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';

final repairConfigsProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, brand) async {
  return API.instance.select(
    'repair_price_configs',
    columns: '*',
    filters: [{'field': 'brand', 'op': 'eq', 'value': brand}],
    limit: 50,
  );
});

class RepairBrandScreen extends ConsumerWidget {
  final String brand;
  const RepairBrandScreen({super.key, required this.brand});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configsAsync = ref.watch(repairConfigsProvider(brand));

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: Text('Repair $brand'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
      ),
      body: configsAsync.when(
        data: (configs) {
          // Group by model
          final models = <String>{};
          for (final c in configs) {
            final model = c['model'] as String? ?? '';
            if (model.isNotEmpty) models.add(model);
          }

          if (models.isEmpty) {
            // Show generic repair option
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _ModelTile(
                  brand: brand,
                  model: 'All Models',
                  issueCount: 12,
                  onTap: () => context.push('/repair/${Uri.encodeComponent(brand)}/${Uri.encodeComponent("All Models")}'),
                ),
              ],
            );
          }

          final modelList = models.toList()..sort();

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: modelList.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (ctx, i) {
              final model = modelList[i];
              final modelConfigs = configs.where((c) => c['model'] == model).toList();
              return _ModelTile(
                brand: brand,
                model: model,
                issueCount: modelConfigs.length,
                onTap: () => context.push('/repair/${Uri.encodeComponent(brand)}/${Uri.encodeComponent(model)}'),
              );
            },
          );
        },
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 5,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, __) => const ShimmerBox(width: double.infinity, height: 70, radius: 12),
        ),
        error: (e, _) => ErrorState(
          message: 'Failed to load $brand models',
          onRetry: () => ref.invalidate(repairConfigsProvider(brand)),
        ),
      ),
    );
  }
}

class _ModelTile extends StatelessWidget {
  final String brand;
  final String model;
  final int issueCount;
  final VoidCallback onTap;

  const _ModelTile({
    required this.brand,
    required this.model,
    required this.issueCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: FD.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.build_circle_outlined, color: FD.success, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$brand $model', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: FD.heading)),
                  Text('$issueCount repair services available', style: const TextStyle(fontSize: 12, color: FD.secondaryText)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 14, color: FD.secondaryText),
          ],
        ),
      ),
    );
  }
}
