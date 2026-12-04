import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/k.dart';

// ─── Models ───────────────────────────────────────────────────────────────────

class CartItem {
  final Map<String, dynamic> product;
  final int quantity;

  const CartItem({required this.product, required this.quantity});

  CartItem copyWith({int? quantity}) =>
      CartItem(product: product, quantity: quantity ?? this.quantity);

  Map<String, dynamic> toJson() => {
        'product': product,
        'quantity': quantity,
      };

  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
        product: (j['product'] as Map).cast<String, dynamic>(),
        quantity: j['quantity'] as int? ?? 1,
      );
}

class DeliveryDetails {
  final String name;
  final String phone;
  final String pincode;
  final String locality;
  final String address;
  final String city;
  final String state;

  const DeliveryDetails({
    this.name = '',
    this.phone = '',
    this.pincode = '',
    this.locality = '',
    this.address = '',
    this.city = '',
    this.state = '',
  });

  bool get isComplete =>
      name.isNotEmpty && phone.isNotEmpty && pincode.isNotEmpty && address.isNotEmpty;

  DeliveryDetails copyWith({
    String? name, String? phone, String? pincode,
    String? locality, String? address, String? city, String? state,
  }) =>
      DeliveryDetails(
        name: name ?? this.name,
        phone: phone ?? this.phone,
        pincode: pincode ?? this.pincode,
        locality: locality ?? this.locality,
        address: address ?? this.address,
        city: city ?? this.city,
        state: state ?? this.state,
      );

  Map<String, dynamic> toJson() => {
        'name': name, 'phone': phone, 'pincode': pincode,
        'locality': locality, 'address': address, 'city': city, 'state': state,
      };

  factory DeliveryDetails.fromJson(Map<String, dynamic> j) => DeliveryDetails(
        name: j['name'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        pincode: j['pincode'] as String? ?? '',
        locality: j['locality'] as String? ?? '',
        address: j['address'] as String? ?? '',
        city: j['city'] as String? ?? '',
        state: j['state'] as String? ?? '',
      );
}

class CartState {
  final List<CartItem> items;
  final DeliveryDetails delivery;

  const CartState({this.items = const [], this.delivery = const DeliveryDetails()});

  int get totalAmount => items.fold(0, (sum, item) {
        final price = (item.product['price'] as num?)?.toInt() ?? 0;
        return sum + (price * item.quantity);
      });

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
}

// ─── Notifier ────────────────────────────────────────────────────────────────

class CartNotifier extends ChangeNotifier {
  CartState _state = const CartState();

  CartState get state => _state;
  List<CartItem> get items => _state.items;
  DeliveryDetails get delivery => _state.delivery;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final itemsJson = prefs.getString(K.keyCart);
      final deliveryJson = prefs.getString(K.keyDelivery);

      List<CartItem> items = [];
      DeliveryDetails delivery = const DeliveryDetails();

      if (itemsJson != null) {
        final list = jsonDecode(itemsJson) as List;
        items = list.map((j) => CartItem.fromJson(j as Map<String, dynamic>)).toList();
      }
      if (deliveryJson != null) {
        delivery = DeliveryDetails.fromJson(jsonDecode(deliveryJson) as Map<String, dynamic>);
      }

      _state = CartState(items: items, delivery: delivery);
    } catch (_) {}
    notifyListeners();
  }

  void addToCart(Map<String, dynamic> product, {int quantity = 1}) {
    final id = product['id']?.toString();
    final existingIdx = _state.items.indexWhere((i) => i.product['id']?.toString() == id);

    List<CartItem> newItems;
    if (existingIdx >= 0) {
      newItems = List.from(_state.items);
      newItems[existingIdx] = newItems[existingIdx].copyWith(
        quantity: newItems[existingIdx].quantity + quantity,
      );
    } else {
      newItems = [..._state.items, CartItem(product: product, quantity: quantity)];
    }

    _state = CartState(items: newItems, delivery: _state.delivery);
    _persist();
    notifyListeners();
  }

  void removeFromCart(String productId) {
    final newItems = _state.items.where((i) => i.product['id']?.toString() != productId).toList();
    _state = CartState(items: newItems, delivery: _state.delivery);
    _persist();
    notifyListeners();
  }

  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeFromCart(productId);
      return;
    }
    final newItems = _state.items.map((i) {
      if (i.product['id']?.toString() == productId) {
        return i.copyWith(quantity: quantity);
      }
      return i;
    }).toList();
    _state = CartState(items: newItems, delivery: _state.delivery);
    _persist();
    notifyListeners();
  }

  void setDelivery(DeliveryDetails d) {
    _state = CartState(items: _state.items, delivery: d);
    _persistDelivery();
    notifyListeners();
  }

  void clearCart() {
    _state = const CartState();
    _persistAll();
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(K.keyCart, jsonEncode(_state.items.map((i) => i.toJson()).toList()));
  }

  Future<void> _persistDelivery() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(K.keyDelivery, jsonEncode(_state.delivery.toJson()));
  }

  Future<void> _persistAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(K.keyCart, jsonEncode([]));
    await prefs.remove(K.keyDelivery);
  }
}

// ─── Provider ─────────────────────────────────────────────────────────────────

final cartProvider = ChangeNotifierProvider<CartNotifier>((ref) {
  final n = CartNotifier();
  n.init();
  return n;
});

// Expose state directly
final cartStateProvider = Provider<CartState>((ref) {
  return ref.watch(cartProvider).state;
});
