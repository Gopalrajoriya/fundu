import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_provider.dart';

// ─── Providers ────────────────────────────────────────────────────────────────

final userSellsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final user = ref.read(currentUserProvider);
  if (user == null) return [];
  return API.instance.select(
    'sell_requests',
    columns: '*',
    filters: [{'field': 'user_id', 'op': 'eq', 'value': user.id}],
    useAuth: true,
  );
});

final userRepairsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final user = ref.read(currentUserProvider);
  if (user == null) return [];
  return API.instance.select(
    'repair_bookings',
    columns: '*',
    filters: [{'field': 'user_id', 'op': 'eq', 'value': user.id}],
    useAuth: true,
  );
});

final userOrdersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final user = ref.read(currentUserProvider);
  if (user == null) return [];
  return API.instance.select(
    'orders',
    columns: '*',
    filters: [{'field': 'user_id', 'op': 'eq', 'value': user.id}],
    useAuth: true,
  );
});

// ─── Dashboard Screen ─────────────────────────────────────────────────────────

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
        title: const Text('My Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push('/profile'),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: FD.orange,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Sells'),
            Tab(text: 'Repairs'),
            Tab(text: 'Orders'),
          ],
        ),
      ),
      body: user == null
          ? EmptyState(
              message: 'Please login to view your dashboard',
              icon: Icons.lock_outline,
              actionLabel: 'Login',
              onAction: () => context.push('/login'),
            )
          : TabBarView(
              controller: _tabCtrl,
              children: [
                _SellsTab(),
                _RepairsTab(),
                _OrdersTab(),
              ],
            ),
    );
  }
}

// ─── Sells Tab ────────────────────────────────────────────────────────────────

class _SellsTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellsAsync = ref.watch(userSellsProvider);

    return sellsAsync.when(
      data: (sells) {
        if (sells.isEmpty) {
          return EmptyState(
            message: 'No sell requests yet',
            icon: Icons.sell_outlined,
            actionLabel: 'Sell a Phone',
            onAction: () => context.go('/sell'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: sells.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (ctx, i) => _SellCard(sell: sells[i]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorState(message: 'Failed to load sells', onRetry: () => ref.invalidate(userSellsProvider)),
    );
  }
}

class _SellCard extends StatelessWidget {
  final Map<String, dynamic> sell;
  const _SellCard({required this.sell});

  @override
  Widget build(BuildContext context) {
    final brand = sell['brand'] as String? ?? '';
    final model = sell['model'] as String? ?? '';
    final price = (sell['estimated_price'] as num?)?.toInt() ?? 0;
    final status = sell['status'] as String? ?? 'pending';
    final createdAt = sell['created_at'] as String? ?? '';
    final otp = sell['delivery_otp'] as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FD.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('$brand $model', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: FD.heading)),
              ),
              StatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.currency_rupee, size: 14, color: FD.secondaryText),
              Text('Quoted: ${K.inr(price)}', style: const TextStyle(fontSize: 12, color: FD.secondaryText)),
              const Spacer(),
              if (otp.isNotEmpty) ...[
                const Icon(Icons.lock_outline, size: 12, color: FD.secondaryText),
                Text(' OTP: $otp', style: const TextStyle(fontSize: 12, color: FD.secondaryText, fontWeight: FontWeight.w600)),
              ],
            ],
          ),
          if (createdAt.isNotEmpty)
            Text('Submitted: ${createdAt.substring(0, 10)}', style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
        ],
      ),
    );
  }
}

// ─── Repairs Tab ──────────────────────────────────────────────────────────────

class _RepairsTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repairsAsync = ref.watch(userRepairsProvider);

    return repairsAsync.when(
      data: (repairs) {
        if (repairs.isEmpty) {
          return EmptyState(
            message: 'No repair bookings yet',
            icon: Icons.build_outlined,
            actionLabel: 'Book a Repair',
            onAction: () => context.go('/repair'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: repairs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (ctx, i) => _RepairCard(repair: repairs[i]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorState(message: 'Failed to load repairs', onRetry: () => ref.invalidate(userRepairsProvider)),
    );
  }
}

class _RepairCard extends StatelessWidget {
  final Map<String, dynamic> repair;
  const _RepairCard({required this.repair});

  @override
  Widget build(BuildContext context) {
    final brand = repair['brand'] as String? ?? '';
    final model = repair['model'] as String? ?? '';
    final problem = repair['problem'] as String? ?? '';
    final cost = (repair['estimated_cost'] as num?)?.toInt() ?? 0;
    final status = repair['status'] as String? ?? 'pending';
    final otp = repair['delivery_otp'] as String? ?? '';
    final date = repair['pickup_date'] as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FD.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('$brand $model', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: FD.heading))),
              StatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 4),
          Text(problem, style: const TextStyle(fontSize: 12, color: FD.secondaryText), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('Est. Cost: ${K.inr(cost)}', style: const TextStyle(fontSize: 12, color: FD.secondaryText)),
              const Spacer(),
              if (otp.isNotEmpty)
                Text('OTP: $otp', style: const TextStyle(fontSize: 12, color: FD.secondaryText, fontWeight: FontWeight.w600)),
            ],
          ),
          if (date.isNotEmpty)
            Text('Pickup: $date', style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
        ],
      ),
    );
  }
}

// ─── Orders Tab ───────────────────────────────────────────────────────────────

class _OrdersTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(userOrdersProvider);

    return ordersAsync.when(
      data: (orders) {
        if (orders.isEmpty) {
          return EmptyState(
            message: 'No orders yet',
            icon: Icons.shopping_bag_outlined,
            actionLabel: 'Shop Now',
            onAction: () => context.go('/buy'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (ctx, i) => _OrderCard(order: orders[i]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorState(message: 'Failed to load orders', onRetry: () => ref.invalidate(userOrdersProvider)),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final total = (order['total_amount'] as num?)?.toInt() ?? 0;
    final status = order['status'] as String? ?? 'pending';
    final payment = order['payment_method'] as String? ?? '';
    final otp = order['delivery_otp'] as String? ?? '';
    final createdAt = order['created_at'] as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FD.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Order #${order['id']?.toString().substring(0, 8) ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: FD.heading)),
              const Spacer(),
              StatusBadge(status: status),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('Total: ${K.inr(total)}', style: const TextStyle(fontSize: 12, color: FD.secondaryText)),
              const SizedBox(width: 8),
              if (payment.isNotEmpty) Text('· $payment', style: const TextStyle(fontSize: 12, color: FD.secondaryText)),
              const Spacer(),
              if (otp.isNotEmpty)
                Text('OTP: $otp', style: const TextStyle(fontSize: 12, color: FD.secondaryText, fontWeight: FontWeight.w600)),
            ],
          ),
          if (createdAt.isNotEmpty)
            Text('Ordered: ${createdAt.substring(0, 10)}', style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
        ],
      ),
    );
  }
}
