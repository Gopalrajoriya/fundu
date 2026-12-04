import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';
import '../../core/widgets/common.dart';

final repairModelConfigProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, key) async {
  final parts = key.split('|||');
  if (parts.length < 2) return [];
  final brand = parts[0];
  final model = parts[1];

  if (model == 'All Models') {
    return API.instance.select('repair_price_configs', columns: '*', filters: [
      {'field': 'brand', 'op': 'eq', 'value': brand},
    ], limit: 50);
  }

  return API.instance.select('repair_price_configs', columns: '*', filters: [
    {'field': 'brand', 'op': 'eq', 'value': brand},
    {'field': 'model', 'op': 'eq', 'value': model},
  ], limit: 50);
});

class RepairModelScreen extends ConsumerStatefulWidget {
  final String brand;
  final String model;
  const RepairModelScreen({super.key, required this.brand, required this.model});

  @override
  ConsumerState<RepairModelScreen> createState() => _RepairModelScreenState();
}

class _RepairModelScreenState extends ConsumerState<RepairModelScreen> {
  final Set<String> _selectedIssues = {};

  String get _configKey => '${widget.brand}|||${widget.model}';

  @override
  Widget build(BuildContext context) {
    final configsAsync = ref.watch(repairModelConfigProvider(_configKey));

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: Text('${widget.brand} ${widget.model}'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
      ),
      body: configsAsync.when(
        data: (dbConfigs) {
          // Use DB configs if available, else fallback to K.repairIssues
          final issues = dbConfigs.isNotEmpty
              ? dbConfigs.map((c) => {
                  'id': c['id']?.toString() ?? (c['issue_type'] as String? ?? ''),
                  'label': c['issue_name'] as String? ?? c['issue_type'] as String? ?? 'Repair Service',
                  'cost': (c['price'] as num?)?.toInt() ?? 0,
                  'warranty': c['warranty'] as String? ?? '3 Months',
                  'time': c['repair_time'] as String? ?? '30 Mins',
                  'icon': '🔧',
                }).toList()
              : K.repairIssues.map((i) => {
                  'id': i['id'] as String,
                  'label': i['label'] as String,
                  'cost': i['cost'] as int,
                  'warranty': i['warranty'] as String,
                  'time': i['time'] as String,
                  'icon': i['icon'] as String,
                }).toList();

          final totalCost = issues
              .where((i) => _selectedIssues.contains(i['id']?.toString()))
              .fold<int>(0, (sum, i) => sum + (i['cost'] as int? ?? 0));

          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: issues.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) {
                    final issue = issues[i];
                    final id = issue['id']?.toString() ?? '';
                    final isSelected = _selectedIssues.contains(id);

                    return GestureDetector(
                      onTap: () => setState(() {
                        if (isSelected) _selectedIssues.remove(id);
                        else _selectedIssues.add(id);
                      }),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isSelected ? FD.success.withOpacity(0.05) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? FD.success : FD.border,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(issue['icon'] as String? ?? '🔧', style: const TextStyle(fontSize: 24)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(issue['label'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: FD.heading)),
                                  Row(
                                    children: [
                                      Text('₹${issue['cost']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: FD.primary)),
                                      const SizedBox(width: 8),
                                      Text('· ${issue['warranty']}', style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
                                      const SizedBox(width: 4),
                                      Text('· ${issue['time']}', style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 22, height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: isSelected ? FD.success : FD.textMuted, width: 2),
                                color: isSelected ? FD.success : Colors.transparent,
                              ),
                              child: isSelected ? const Icon(Icons.check, size: 13, color: Colors.white) : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Bottom bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: FD.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedIssues.isEmpty ? 'Select issues to fix' : '${_selectedIssues.length} selected',
                            style: const TextStyle(fontSize: 11, color: FD.secondaryText),
                          ),
                          Text(
                            totalCost > 0 ? 'Total: ${K.inr(totalCost)}' : 'Select issues',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: FD.primary),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _selectedIssues.isEmpty ? null : () {
                        final selectedList = issues.where((i) => _selectedIssues.contains(i['id']?.toString())).toList();
                        context.push('/repair-schedule', extra: {
                          'brand': widget.brand,
                          'model': widget.model,
                          'problem': selectedList.map((i) => i['label']).join(', '),
                          'estimated_cost': totalCost,
                          'issues': selectedList,
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(140, 50),
                        backgroundColor: _selectedIssues.isEmpty ? FD.textMuted : FD.violet,
                      ),
                      child: const Text('Book Repair'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 6,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, __) => const ShimmerBox(width: double.infinity, height: 80, radius: 12),
        ),
        error: (e, _) => ErrorState(
          message: 'Failed to load repair services',
          onRetry: () => ref.invalidate(repairModelConfigProvider(_configKey)),
        ),
      ),
    );
  }
}
