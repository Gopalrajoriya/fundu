/// K — app-wide constants (matches source code exactly)
class K {
  K._();

  // Backend — matches apiConfig.ts RENDER_BACKEND_URL
  static const String api = 'https://fundu-1.onrender.com/api';

  // Website backend — used for OTP (app backend SMS provider is unreliable)
  static const String websiteApi = 'https://api.thefundu.com/api';

  // Storage keys — match website localStorage keys
  static const String keySession  = 'fundu_mongo_session';
  static const String keyCart     = 'fundu_cart_items';
  static const String keyDelivery = 'fundu_cart_delivery';

  // Support
  static const String phone = '+91-9839122345';
  static const String wa    = '919839122345';

  // Pickup slots — exact from SellPhone.tsx / Repair.tsx
  static const List<String> slots = [
    '10 AM - 12 PM',
    '12 PM - 2 PM',
    '2 PM - 4 PM',
    '4 PM - 6 PM',
    '6 PM - 8 PM',
  ];

  // Brand pills — from BuyPhones.tsx BRAND_PILLS
  static const List<String> brands = [
    'All', 'Apple', 'Samsung', 'OnePlus', 'Xiaomi',
    'Vivo', 'Oppo', 'Realme', 'Nothing', 'Google',
    'Motorola', 'Tecno', 'Itel', 'Poco', 'iQOO',
  ];

  // Price presets — from BuyPhones.tsx PRICE_PRESETS
  static const List<Map<String, dynamic>> pricePresets = [
    {'label': 'All Prices',        'min': 0,     'max': 250000},
    {'label': 'Under ₹10,000',     'min': 0,     'max': 10000},
    {'label': '₹10K - ₹20K',      'min': 10000, 'max': 20000},
    {'label': '₹20K - ₹35K',      'min': 20000, 'max': 35000},
    {'label': '₹35K - ₹50K',      'min': 35000, 'max': 50000},
    {'label': 'Above ₹50K',       'min': 50000, 'max': 250000},
  ];

  // Repair issues — exact from Repair.tsx REPAIR_ISSUES
  static const List<Map<String, dynamic>> repairIssues = [
    {'id': 'screen',       'label': 'Screen & Display',      'cost': 2999, 'warranty': '6 Months', 'time': '30 Mins', 'icon': '📱'},
    {'id': 'battery',      'label': 'Battery Replacement',   'cost': 1499, 'warranty': '6 Months', 'time': '20 Mins', 'icon': '🔋'},
    {'id': 'charging',     'label': 'Charging Port',         'cost': 699,  'warranty': '3 Months', 'time': '25 Mins', 'icon': '🔌'},
    {'id': 'mic',          'label': 'Mic',                   'cost': 499,  'warranty': '3 Months', 'time': '20 Mins', 'icon': '🎤'},
    {'id': 'speaker',      'label': 'Speaker',               'cost': 599,  'warranty': '3 Months', 'time': '20 Mins', 'icon': '🔊'},
    {'id': 'receiver',     'label': 'Receiver',              'cost': 499,  'warranty': '3 Months', 'time': '20 Mins', 'icon': '📞'},
    {'id': 'front_camera', 'label': 'Front Camera',          'cost': 999,  'warranty': '6 Months', 'time': '30 Mins', 'icon': '🤳'},
    {'id': 'back_camera',  'label': 'Back Camera',           'cost': 1299, 'warranty': '6 Months', 'time': '30 Mins', 'icon': '📷'},
    {'id': 'motherboard',  'label': 'Motherboard IC',        'cost': 299,  'warranty': 'Inspection','time': '24 Hr',  'icon': '🔧', 'note': '₹299 inspection fee only.'},
    {'id': 'fingerprint',  'label': 'Fingerprint Sensor',    'cost': 699,  'warranty': '3 Months', 'time': '25 Mins', 'icon': '👆'},
    {'id': 'faceid',       'label': 'Face ID Sensor',        'cost': 1499, 'warranty': '6 Months', 'time': '45 Mins', 'icon': '🔒'},
    {'id': 'water_damage', 'label': 'Water Damaged Phone',   'cost': 199,  'warranty': 'Inspection','time': '24 Hr',  'icon': '💧', 'note': '₹199 inspection fee only.'},
  ];

  // Sell condition grades — matches website DB fields: excellent_multiplier / good_multiplier / fair_multiplier
  static const List<Map<String, dynamic>> conditions = [
    {'id': 'excellent', 'label': 'Excellent', 'grade': 'Grade A+', 'mult': 1.0,  'dbKey': 'excellent_multiplier'},
    {'id': 'good',      'label': 'Good',      'grade': 'Grade B',  'mult': 0.85, 'dbKey': 'good_multiplier'},
    {'id': 'fair',      'label': 'Fair',      'grade': 'Grade C',  'mult': 0.70, 'dbKey': 'fair_multiplier'},
  ];

  // Buy condition grades — from ProductDetail.tsx CONDITION_GRADES
  static const List<Map<String, dynamic>> buyGrades = [
    {'id': 'Superb', 'label': 'Superb (Like New)',  'mult': 1.0,  'badge': 'Flawless Grade A'},
    {'id': 'Good',   'label': 'Good (Popular)',      'mult': 0.95, 'badge': 'Most Popular'},
    {'id': 'Fair',   'label': 'Fair (Value)',         'mult': 0.88, 'badge': 'Save Extra ₹4,000'},
  ];

  // Status labels — from Dashboard.tsx STATUS_META
  static String statusLabel(String s) {
    const m = {
      'pending': 'Pending', 'confirmed': 'Confirmed',
      'pickup_scheduled': 'Pickup Scheduled', 'picked_up': 'Picked Up',
      'diagnosing': 'Diagnosing', 'repairing': 'Repairing',
      'inspected': 'Inspected', 'repaired': 'Repaired',
      'completed': 'Completed', 'delivered': 'Delivered',
      'shipped': 'Shipped', 'cancelled': 'Cancelled',
      'rejected': 'Rejected', 'dispatched': 'Dispatched',
      'in_transit': 'In Transit', 'manual_review': 'Physical Inspection',
    };
    return m[s] ?? s.replaceAll('_', ' ');
  }

  // Indian Rupee format — compact (₹1.2L) used for most places
  static String inr(num amount) {
    final n = amount.toInt();
    if (n >= 100000) return '₹${(n / 100000).toStringAsFixed(1)}L';
    if (n >= 1000) {
      final s = n.toString();
      if (s.length <= 4) return '₹${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
      return '₹${s.substring(0, s.length - 5)},${s.substring(s.length - 5, s.length - 3)},${s.substring(s.length - 3)}';
    }
    return '₹$n';
  }

  // Indian Rupee format — always full (₹1,25,000), matches website's base price display
  static String inrFull(num amount) {
    final n = amount.toInt();
    if (n < 1000) return '₹$n';
    final s = n.toString();
    if (s.length <= 4) return '₹${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
    if (s.length <= 5) return '₹${s.substring(0, s.length - 3)},${s.substring(s.length - 3)}';
    // Indian grouping: last 3 digits, then groups of 2
    final last3 = s.substring(s.length - 3);
    final rest   = s.substring(0, s.length - 3);
    final buf    = StringBuffer('₹');
    for (var i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) buf.write(',');
      buf.write(rest[i]);
    }
    buf.write(',');
    buf.write(last3);
    return buf.toString();
  }
}
