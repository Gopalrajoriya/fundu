import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';
import '../../core/widgets/common.dart';
import 'cart_provider.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartNotifier = ref.watch(cartProvider);
    final cart = cartNotifier.state;
    final items = cart.items;

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
        title: Text('Cart (${items.length})'),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear Cart'),
                    content: const Text('Remove all items from cart?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () {
                          ref.read(cartProvider.notifier).clearCart();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Clear', style: TextStyle(color: FD.error)),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Clear', style: TextStyle(color: Colors.white70)),
            ),
        ],
      ),
      body: items.isEmpty
          ? EmptyState(
              message: 'Your cart is empty',
              icon: Icons.shopping_cart_outlined,
              actionLabel: 'Shop Now',
              onAction: () => context.go('/buy'),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) => _CartItemCard(item: items[i]),
                  ),
                ),

                // Summary — SafeArea so button clears system nav bar
                SafeArea(
                  top: false,
                  child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: FD.border)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal', style: TextStyle(fontSize: 14, color: FD.secondaryText)),
                          Text(K.inr(cart.totalAmount), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Delivery', style: TextStyle(fontSize: 14, color: FD.secondaryText)),
                          const Text('Free', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: FD.success)),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          Text(K.inr(cart.totalAmount), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: FD.primary)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => context.push('/checkout'),
                        style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                        child: const Text('Checkout'),
                      ),
                    ],
                  ),
                ),
                ),
              ],
            ),
    );
  }
}

class _CartItemCard extends ConsumerWidget {
  final CartItem item;
  const _CartItemCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = item.product;
    final images = (product['images'] as List?)?.cast<String>() ?? [];
    final title = product['title'] as String? ?? '';
    final price = (product['price'] as num?)?.toInt() ?? 0;
    final grade = product['selected_grade'] as String? ?? '';
    final productId = product['id']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FD.border),
      ),
      child: Row(
        children: [
          // Image
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 70, height: 70,
              child: images.isNotEmpty
                  ? FunduImage(url: images[0], fit: BoxFit.cover,
                      width: 70, height: 70)
                  : Container(color: FD.lightGrey, child: const Icon(Icons.phone_android, color: FD.secondaryText)),
            ),
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: FD.heading), maxLines: 2, overflow: TextOverflow.ellipsis),
                if (grade.isNotEmpty)
                  Text(grade, style: const TextStyle(fontSize: 11, color: FD.secondaryText)),
                const SizedBox(height: 6),
                Text(K.inr(price), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: FD.primary)),
              ],
            ),
          ),

          // Quantity controls
          Column(
            children: [
              Row(
                children: [
                  _QtyBtn(
                    icon: Icons.remove,
                    onTap: () => ref.read(cartProvider.notifier).updateQuantity(productId, item.quantity - 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text('${item.quantity}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                  _QtyBtn(
                    icon: Icons.add,
                    onTap: () => ref.read(cartProvider.notifier).updateQuantity(productId, item.quantity + 1),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => ref.read(cartProvider.notifier).removeFromCart(productId),
                child: const Text('Remove', style: TextStyle(fontSize: 11, color: FD.error, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28, height: 28,
        decoration: BoxDecoration(
          border: Border.all(color: FD.border),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 16, color: FD.heading),
      ),
    );
  }
}
