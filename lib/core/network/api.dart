import 'dart:convert';
import 'package:dio/dio.dart';
import '../constants/k.dart';

/// API — matches db.ts apiRequest() exactly
/// GET  /db/{table}?select=*&filters=[...]&sort={...}&limit=N
/// POST /db/{table} { action, values, single, select }
/// PATCH /db/{table} { filters, values, single, select }
class API {
  API._();
  static final API instance = API._();

  late final Dio _dio = Dio(BaseOptions(
    baseUrl: K.api,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    headers: {'Accept': 'application/json'},
  ));

  String? _token; // kept for external token tracking

  void setToken(String? t) {
    _token = t;
    if (t != null) {
      _dio.options.headers['Authorization'] = 'Bearer $t';
    } else {
      _dio.options.headers.remove('Authorization');
    }
  }

  // ── DB: SELECT ────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> select(
    String table, {
    String columns = '*',
    List<Map<String, dynamic>>? filters,
    Map<String, dynamic>? sort,
    int? limit,
    bool single = false,
    bool useAuth = false,
  }) async {
    final params = <String, dynamic>{'select': columns};
    if (filters != null && filters.isNotEmpty) {
      params['filters'] = jsonEncode(filters);
    }
    if (sort != null) params['sort'] = jsonEncode(sort);
    if (limit != null) params['limit'] = limit.toString();
    if (single) params['single'] = 'true';

    final opts = useAuth ? null : Options(headers: {'Authorization': null});
    final res = await _dio.get('/db/$table', queryParameters: params, options: opts);
    return _extractList(res.data);
  }

  // ── DB: INSERT ────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>?> insert(
    String table,
    Map<String, dynamic> values, {
    bool single = true,
  }) async {
    final res = await _dio.post('/db/$table', data: {
      'action': 'insert',
      'values': [values],
      'single': single,
      'select': '*',
    });
    return _extractSingle(res.data);
  }

  // ── DB: UPDATE ────────────────────────────────────────────────────────────
  Future<void> update(
    String table, {
    required List<Map<String, dynamic>> filters,
    required Map<String, dynamic> values,
  }) async {
    await _dio.patch('/db/$table', data: {
      'filters': filters,
      'values': values,
      'single': false,
      'select': 'id',
    });
  }

  // ── AUTH endpoints ────────────────────────────────────────────────────────
  Future<Response> authPost(String path, Map<String, dynamic> data) =>
      _dio.post(path, data: data);

  Future<Response> authGet(String path) => _dio.get(path);

  // Post to an absolute URL (used for OTP via website backend)
  Future<Response> authPostToUrl(String url, Map<String, dynamic> data) {
    final tempDio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
    ));
    return tempDio.post(url, data: data);
  }

  // ── Pincode check ─────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> pincodeCheck(String pin, String service) async {
    final res = await _dio.get('/pincodes/check', queryParameters: {
      'pincode': pin,
      'service': service,
    });
    return (res.data as Map<String, dynamic>?) ?? {};
  }

  // ── Postal verify (external) ──────────────────────────────────────────────
  Future<Map<String, dynamic>?> verifyPincode(String pin) async {
    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8)));
      final res = await dio.get('https://api.postalpincode.in/pincode/$pin');
      final data = res.data;
      if (data is List && data.isNotEmpty && data[0]['Status'] == 'Success') {
        final po = (data[0]['PostOffice'] as List).first;
        return {
          'valid': true,
          'city': po['District'] ?? po['Name'] ?? '',
          'state': po['State'] ?? '',
          'displayLabel': '${po['District'] ?? po['Name']}, ${po['State']} ($pin)',
        };
      }
    } catch (_) {}
    return {'valid': false};
  }

  // ── Sell pricing ──────────────────────────────────────────────────────────
  Future<Map<String, dynamic>?> getSellPricing(
      String brand, String model, String? storage) async {
    try {
      final params = <String, dynamic>{'brand': brand, 'model': model};
      if (storage != null) params['storage'] = storage;
      final res = await _dio.get('/sell-pricing/config', queryParameters: params);
      final data = res.data;
      if (data is Map && data['data'] != null) {
        return data['data'] as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _extractList(dynamic body) {
    if (body is Map) {
      final d = body['data'];
      if (d is List) return d.cast<Map<String, dynamic>>();
      if (d is Map) return [d.cast<String, dynamic>()];
    }
    if (body is List) return body.cast<Map<String, dynamic>>();
    return [];
  }

  Map<String, dynamic>? _extractSingle(dynamic body) {
    if (body is Map) {
      final d = body['data'];
      if (d is Map) return d.cast<String, dynamic>();
      if (d is List && d.isNotEmpty) return (d.first as Map).cast<String, dynamic>();
    }
    return null;
  }
}
