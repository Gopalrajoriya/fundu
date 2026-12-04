import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_provider.dart';
import 'cart_provider.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  // 'cod' or 'online' — lowercase to match backend
  String _paymentMethod = 'cod';
  bool _submitting = false;
  String? _error;

  Future<void> _placeOrder() async {
    final cartNotifier = ref.read(cartProvider);
    final cart = cartNotifier.state;
    final delivery = cart.delivery;
    final user = ref.read(authProvider).state.user;

    // Guard: delivery must be complete
    if (!delivery.isComplete) {
      context.push('/checkout');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final otp = (1000 + Random().nextInt(9000)).toString();

      // Build items array — matches Payment.tsx orderItems shape
      final items = cart.items.map((i) => {
        'id': i.product['id']?.toString(),
        'product_id': i.product['id']?.toString(),
        'title': i.product['title'],
        'brand': i.product['brand'] ?? '',
        'model': i.product['model'] ?? '',
        'storage': i.product['storage'] ?? '',
        'condition': i.product['condition'] ?? '',
        'price': i.product['price'],
        'quantity': i.quantity,
        'image': _firstImage(i.product),
      }).toList();

      // Primary product — first item in cart
      final primaryProductId = cart.items.isNotEmpty
          ? cart.items.first.product['id']?.toString()
          : null;

      // Exact field names from backend validation (Payment.tsx exact match)
      final orderData = {
        'user_id': user?.id,
        'customer_name': delivery.name,
        'customer_phone': delivery.phone,
        'customer_email': user?.email,
        // Backend requires delivery_name + delivery_phone
        'delivery_name': delivery.name,
        'delivery_phone': delivery.phone,
        'product_id': primaryProductId,
        'spare_part_id': null,
        'quantity': cart.itemCount,
        'total_amount': cart.totalAmount,
        'status': 'pending',
        // Backend expects lowercase: 'cod' or 'razorpay'
        'payment_method': _paymentMethod,
        'payment_status': _paymentMethod == 'cod' ? 'pending' : 'paid',
        'delivery_address': [
          delivery.address,
          delivery.locality,
          if (delivery.city.isNotEmpty) delivery.city,
          if (delivery.state.isNotEmpty) delivery.state,
          if (delivery.pincode.isNotEmpty) 'PIN: ${delivery.pincode}',
        ].where((s) => s.isNotEmpty).join(', '),
        'delivery_area':
            '${delivery.city}, ${delivery.state} (${delivery.pincode})',
        'delivery_slot': null,
        'items': items,
        'delivery_otp': otp,
        'delivery_otp_created_at': DateTime.now().toIso8601String(),
      };

      final result = await API.instance.insert('orders', orderData);

      if (result == null) {
        throw Exception('Order could not be placed. Please try again.');
      }

      if (!mounted) return;

      // Clear cart after success
      ref.read(cartProvider.notifier).clearCart();

      context.pushReplacement('/order-success', extra: {
        'order_id': result['id']?.toString() ??
            'OD${DateTime.now().millisecondsSinceEpoch}',
        'delivery_otp': otp,
        'total_amount': cart.totalAmount,
        'payment_method': _paymentMethod,
        'item_count': cart.itemCount,
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _parseOrderError(e.toString());
        _submitting = false;
      });
    }
  }

  // Parse backend error messages into user-friendly text
  String _parseOrderError(String raw) {
    if (raw.contains('no longer available') || raw.contains('stock')) {
      return 'One or more items are out of stock. Please update your cart.';
    }
    if (raw.contains('Delivery name') || raw.contains('delivery_name')) {
      return 'Please complete your delivery details.';
    }
    if (raw.contains('network') || raw.contains('connection')) {
      return 'Network error. Check your connection and try again.';
    }
    return 'Order could not be placed. Please try again.';
  }

  String? _firstImage(Map<String, dynamic> product) {
    final imgs = product['images'];
    if (imgs is List && imgs.isNotEmpty) {
      return imgs.first?.toString();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final cartNotifier = ref.watch(cartProvider);
    final cart = cartNotifier.state;

    // If cart is empty, go back
    if (cart.items.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.go('/cart');
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Payment'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Error banner
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: FD.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: FD.error.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, size: 18, color: FD.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_error!,
                          style: const TextStyle(
                              fontSize: 13, color: FD.error)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => setState(() => _error = null),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      color: FD.error,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Order summary
            _sectionCard(
              title: 'Order Summary',
              child: Column(
                children: [
                  ...cart.items.map((item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.product['title'] as String? ?? '',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: FD.heading),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '×${item.quantity}  ${K.inr((item.product['price'] as num?)?.toInt() ?? 0)}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      )),
                  const Divider(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                      Text(
                        K.inr(cart.totalAmount),
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: FD.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Delivery address
            _sectionCard(
              title: 'Deliver To',
              trailing: TextButton(
                onPressed: () => context.push('/checkout'),
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(40, 24)),
                child: const Text('Edit',
                    style: TextStyle(fontSize: 13, color: FD.primary)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cart.delivery.name,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: FD.heading)),
                  Text('+91 ${cart.delivery.phone}',
                      style: const TextStyle(
                          fontSize: 12, color: FD.secondaryText)),
                  Text(
                    [
                      cart.delivery.address,
                      if (cart.delivery.locality.isNotEmpty)
                        cart.delivery.locality,
                      if (cart.delivery.city.isNotEmpty)
                        cart.delivery.city,
                    ].join(', '),
                    style: const TextStyle(
                        fontSize: 12, color: FD.secondaryText),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (cart.delivery.pincode.isNotEmpty)
                    Text('PIN: ${cart.delivery.pincode}',
                        style: const TextStyle(
                            fontSize: 11, color: FD.secondaryText)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Payment method
            const Text('Payment Method',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: FD.heading)),
            const SizedBox(height: 12),

            _PaymentOption(
              value: 'cod',
              label: 'Cash on Delivery',
              subtitle: 'Pay in cash when your order arrives',
              icon: Icons.money_rounded,
              selected: _paymentMethod == 'cod',
              onTap: () => setState(() => _paymentMethod = 'cod'),
            ),
            const SizedBox(height: 8),
            _PaymentOption(
              value: 'online',
              label: 'Online Payment',
              subtitle: 'UPI, Debit/Credit Card, Net Banking',
              icon: Icons.payment_rounded,
              selected: _paymentMethod == 'online',
              onTap: () => setState(() => _paymentMethod = 'online'),
            ),

            const SizedBox(height: 28),

            // Place order button
            LoadingButton(
              isLoading: _submitting,
              label: _paymentMethod == 'cod'
                  ? 'Place Order — Cash on Delivery'
                  : 'Pay ${K.inr(cart.totalAmount)}',
              onPressed: _placeOrder,
            ),
            const SizedBox(height: 10),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, size: 13, color: FD.secondaryText),
                SizedBox(width: 4),
                Text(
                  'Secure & encrypted. We never store card details.',
                  style: TextStyle(fontSize: 11, color: FD.secondaryText),
                ),
              ],
            ),
            // ✅ SafeArea bottom padding so last element clears system nav bar
            SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: FD.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: FD.heading)),
              if (trailing != null) ...[
                const Spacer(),
                trailing,
              ],
            ],
          ),
          const Divider(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final String value;
  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentOption({
    required this.value,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? FD.primary.withOpacity(0.04) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: selected ? FD.violet : FD.border,
              width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected ? FD.violet : FD.bgElevated,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon,
                  color: selected ? Colors.white : FD.textMuted, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: selected ? FD.violet : FD.textPrimary)),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 11, color: FD.secondaryText)),
                ],
              ),
            ),
            // Radio dot
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border:
                    Border.all(color: selected ? FD.violet : FD.textMuted, width: 2),
                color: selected ? FD.violet : Colors.transparent,
              ),
              child: selected
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
