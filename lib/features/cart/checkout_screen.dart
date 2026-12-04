import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/k.dart';
import '../../core/widgets/common.dart';
import '../auth/auth_provider.dart';
import 'cart_provider.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  final _localityCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  bool _pincodeVerifying = false;
  bool _pincodeVerified = false;
  String? _pincodeArea;
  String? _pincodeError;
  String? _verifiedCity;
  String? _verifiedState;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).state.user;
    final delivery = ref.read(cartProvider).delivery;

    if (delivery.name.isNotEmpty) {
      _nameCtrl.text = delivery.name;
      _phoneCtrl.text = delivery.phone;
      _pincodeCtrl.text = delivery.pincode;
      _localityCtrl.text = delivery.locality;
      _addressCtrl.text = delivery.address;
      if (delivery.pincode.isNotEmpty) {
        _pincodeVerified = true;
        _pincodeArea = '${delivery.city}, ${delivery.state}';
        _verifiedCity = delivery.city;
        _verifiedState = delivery.state;
      }
    } else if (user != null) {
      _nameCtrl.text = user.name ?? '';
      _phoneCtrl.text = user.phone ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _pincodeCtrl.dispose();
    _localityCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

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
          _verifiedCity = postal['city'] as String?;
          _verifiedState = postal['state'] as String?;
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

  void _continue() {
    if (!_formKey.currentState!.validate()) return;
    if (!_pincodeVerified) {
      setState(() => _pincodeError = 'Please verify your pincode');
      return;
    }

    // Save delivery details
    ref.read(cartProvider.notifier).setDelivery(DeliveryDetails(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      pincode: _pincodeCtrl.text.trim(),
      locality: _localityCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      city: _verifiedCity ?? '',
      state: _verifiedState ?? '',
    ));

    context.push('/payment');
  }

  @override
  Widget build(BuildContext context) {
    final cartNotifier = ref.watch(cartProvider);
    final cart = cartNotifier.state;
    final items = cart.items;

    if (items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout'), backgroundColor: FD.violet, foregroundColor: Colors.white),
        body: EmptyState(
          message: 'Your cart is empty',
          icon: Icons.shopping_cart_outlined,
          actionLabel: 'Shop Now',
          onAction: () => context.go('/buy'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: FD.lightGrey,
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: FD.violet,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Order summary
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: FD.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Order (${items.length} item${items.length > 1 ? 's' : ''})',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: FD.heading)),
                    const Divider(height: 12),
                    ...items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(
                            item.product['title'] as String? ?? '',
                            style: const TextStyle(fontSize: 12, color: FD.heading),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )),
                          Text('x${item.quantity}', style: const TextStyle(fontSize: 12, color: FD.secondaryText)),
                          const SizedBox(width: 8),
                          Text(K.inr((item.product['price'] as num?)?.toInt() ?? 0),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
                    const Divider(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        Text(K.inr(cart.totalAmount),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: FD.primary)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Contact details
              const Text('Delivery Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: FD.heading)),
              const SizedBox(height: 12),

              const FormLabel(text: 'Full Name', required: true),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(hintText: 'Your full name', prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 12),

              const FormLabel(text: 'Mobile Number', required: true),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: const InputDecoration(
                  hintText: '10-digit number',
                  prefixIcon: Icon(Icons.phone_outlined),
                  prefixText: '+91 ',
                  counterText: '',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Phone is required';
                  if (v.trim().length != 10) return 'Enter valid 10-digit number';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              const FormLabel(text: 'Pincode', required: true),
              PincodeField(
                controller: _pincodeCtrl,
                isVerifying: _pincodeVerifying,
                isVerified: _pincodeVerified,
                verifiedArea: _pincodeArea,
                errorText: _pincodeError,
                onVerify: _verifyPincode,
              ),
              const SizedBox(height: 12),

              const FormLabel(text: 'Locality', required: true),
              TextFormField(
                controller: _localityCtrl,
                decoration: const InputDecoration(hintText: 'Your locality', prefixIcon: Icon(Icons.place_outlined)),
                validator: (v) => v == null || v.trim().isEmpty ? 'Locality is required' : null,
              ),
              const SizedBox(height: 12),

              const FormLabel(text: 'Full Address', required: true),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(hintText: 'House no., street, landmark...'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Address is required' : null,
              ),

              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _continue,
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                child: const Text('Continue to Payment'),
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
            ],
          ),
        ),
      ),
    );
  }
}
