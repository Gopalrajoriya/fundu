import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:carousel_slider/carousel_slider.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';
import '../../core/widgets/common.dart';
import '../cart/cart_provider.dart';

// ─── Provider ─────────────────────────────────────────────────────────────────

final productDetailProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, id) async {
  final rows = await API.instance.select(
    'products',
    columns: '*',
    filters: [{'field': 'id', 'op': 'eq', 'value': id}],
    limit: 1,
  );
  return rows.isNotEmpty ? rows[0] : null;
});

// ─── Screen ───────────────────────────────────────────────────────────────────

class ProductDetailScreen extends ConsumerWidget {
  final String id;
  const ProductDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(productDetailProvider(id));

    return productAsync.when(
      data: (product) {
        if (product == null) {
          return Scaffold(
            appBar: AppBar(
                title: const Text('Product'),
                backgroundColor: FD.violet,
                foregroundColor: Colors.white),
            body: const ErrorState(message: 'Product not found'),
          );
        }
        return _ProductDetailView(product: product);
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(
            title: const Text('Product'),
            backgroundColor: FD.violet,
            foregroundColor: Colors.white),
        body: ErrorState(
          message: 'Failed to load product',
          onRetry: () => ref.invalidate(productDetailProvider(id)),
        ),
      ),
    );
  }
}

// ─── Product Detail View ──────────────────────────────────────────────────────

class _ProductDetailView extends ConsumerStatefulWidget {
  final Map<String, dynamic> product;
  const _ProductDetailView({required this.product});

  @override
  ConsumerState<_ProductDetailView> createState() =>
      _ProductDetailViewState();
}

class _ProductDetailViewState extends ConsumerState<_ProductDetailView> {
  int _imgIdx = 0;
  final _pincodeCtrl = TextEditingController();
  bool _pincodeVerifying = false;
  bool _pincodeVerified = false;
  String? _pincodeArea;
  String? _pincodeError;

  @override
  void dispose() {
    _pincodeCtrl.dispose();
    super.dispose();
  }

  int get _price =>
      (widget.product['price'] as num?)?.toInt() ?? 0;

  Future<void> _verifyPincode() async {
    final pin = _pincodeCtrl.text.trim();
    if (pin.length != 6) {
      setState(() => _pincodeError = 'Enter a valid 6-digit pincode');
      return;
    }
    setState(() {
      _pincodeVerifying = true;
      _pincodeError = null;
      _pincodeVerified = false;
    });
    try {
      final postal = await API.instance.verifyPincode(pin);
      if (postal != null && postal['valid'] == true) {
        setState(() {
          _pincodeVerified = true;
          _pincodeArea = postal['displayLabel'] as String?;
          _pincodeVerifying = false;
        });
      } else {
        setState(() {
          _pincodeError = 'Delivery not available at this pincode';
          _pincodeVerifying = false;
        });
      }
    } catch (_) {
      setState(() {
        _pincodeError = 'Could not verify. Try again.';
        _pincodeVerifying = false;
      });
    }
  }

  void _addToCart() {
    ref.read(cartProvider.notifier).addToCart(
          Map<String, dynamic>.from(widget.product),
        );

    // ✅ 5 second SnackBar, View Cart navigates to /cart
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${widget.product['title'] ?? 'Item'} added to cart!',
            style: const TextStyle(fontSize: 13),
          ),
          duration: const Duration(seconds: 5), // exactly 5 seconds
          action: SnackBarAction(
            label: 'View Cart',
            textColor: FD.orange,
            onPressed: () {
              ScaffoldMessenger.of(context).clearSnackBars();
              context.go('/cart'); // go to cart tab
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final images = (product['images'] as List?)?.cast<String>() ?? [];
    final title = product['title'] as String? ?? '';
    final brand = product['brand'] as String? ?? '';
    final originalPrice =
        (product['original_price'] as num?)?.toInt() ?? 0;
    final discount = (product['discount_percent'] as num?)?.toInt() ?? 0;
    final warranty = (product['warranty_months'] as num?)?.toInt() ?? 0;
    final description = product['description'] as String? ?? '';
    final ram = product['ram'] as String? ?? '';
    final storage = product['storage'] as String? ?? '';
    final processor = product['processor'] as String? ?? '';
    final productColor = product['color'] as String? ?? '';
    final condition = product['condition'] as String? ?? '';

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
        title: Text(brand.isNotEmpty ? brand : 'Product'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => context.push('/cart'),
          ),
        ],
      ),
      // ✅ Fix: resizeToAvoidBottomInset so keyboard doesn't push content
      resizeToAvoidBottomInset: true,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image carousel ───────────────────────────────────────────────
            Container(
              color: Colors.white,
              child: Column(
                children: [
                  CarouselSlider(
                    options: CarouselOptions(
                      height: 280,
                      viewportFraction: 1.0,
                      onPageChanged: (i, _) =>
                          setState(() => _imgIdx = i),
                    ),
                    items: images.isEmpty
                        ? [
                            Container(
                              color: FD.lightGrey,
                              child: const Center(
                                child: Icon(Icons.phone_android,
                                    size: 80, color: FD.secondaryText),
                              ),
                            )
                          ]
                        : images
                            .map((url) => FunduImage(
                                  url: url,
                                  fit: BoxFit.contain,
                                  width: double.infinity,
                                  height: double.infinity,
                                ))
                            .toList(),
                  ),
                  if (images.length > 1) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        images.length,
                        (i) => Container(
                          width: 6,
                          height: 6,
                          margin:
                              const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color:
                                _imgIdx == i ? FD.violet : FD.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Brand chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: FD.lightGrey,
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(brand,
                        style: const TextStyle(
                            fontSize: 11,
                            color: FD.heading,
                            fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 8),

                  // Title
                  Text(title,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: FD.heading)),
                  const SizedBox(height: 6),

                  // Condition badge (read-only, no selector)
                  if (condition.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _conditionColor(condition)
                            .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: _conditionColor(condition)
                                .withOpacity(0.3)),
                      ),
                      child: Text(
                        condition,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _conditionColor(condition),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Price
                  PriceDisplay(
                    price: _price,
                    originalPrice: originalPrice > _price
                        ? originalPrice
                        : null,
                    discountPercent: discount > 0 ? discount : null,
                  ),

                  // Warranty
                  if (warranty > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.verified_user,
                            size: 14, color: FD.success),
                        const SizedBox(width: 4),
                        Text('$warranty Month Warranty',
                            style: const TextStyle(
                                fontSize: 12,
                                color: FD.success,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),

                  // ── Specifications ────────────────────────────────────────
                  if (ram.isNotEmpty ||
                      storage.isNotEmpty ||
                      processor.isNotEmpty) ...[
                    const Text('Specifications',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: FD.border),
                      ),
                      child: Column(
                        children: [
                          if (ram.isNotEmpty) _specRow('RAM', ram),
                          if (storage.isNotEmpty)
                            _specRow('Storage', storage),
                          if (processor.isNotEmpty)
                            _specRow('Processor', processor),
                          if (productColor.isNotEmpty)
                            _specRow('Color', productColor),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // ── Description ───────────────────────────────────────────
                  if (description.isNotEmpty) ...[
                    const Text('Description',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(description,
                        style: const TextStyle(
                            fontSize: 13,
                            color: FD.secondaryText,
                            height: 1.5)),
                    const SizedBox(height: 16),
                  ],

                  // ── Delivery check ────────────────────────────────────────
                  const Divider(),
                  const SizedBox(height: 12),
                  const Text('Check Delivery',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  PincodeField(
                    controller: _pincodeCtrl,
                    isVerifying: _pincodeVerifying,
                    isVerified: _pincodeVerified,
                    verifiedArea: _pincodeArea,
                    errorText: _pincodeError,
                    onVerify: _verifyPincode,
                  ),
                  // ✅ Extra bottom padding so content clears the bottom bar
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),

      // ✅ Fix: SafeArea wraps bottom bar so it sits ABOVE system navigation
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(
            color: FD.background,
            border: Border(top: BorderSide(color: FD.border)),
          ),
          child: Row(
            children: [
              // Add to Cart — outlined with primary border
              Expanded(
                child: OutlinedButton(
                  onPressed: _addToCart,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    foregroundColor: FD.primary,
                    side: const BorderSide(color: FD.primary, width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Add to Cart',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                ),
              ),
              const SizedBox(width: 12),
              // Buy Now — solid gradient button
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    _addToCart();
                    context.push('/checkout');
                  },
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: FD.primaryGrad,
                      boxShadow: [
                        BoxShadow(
                          color: FD.primary.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        'Buy Now',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _conditionColor(String c) {
    switch (c.toLowerCase()) {
      case 'superb':
      case 'excellent':
        return FD.success;
      case 'good':
        return FD.orange;
      default:
        return FD.textSecondary;
    }
  }

  Widget _specRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12, color: FD.secondaryText)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: FD.heading)),
          ),
        ],
      ),
    );
  }
}
