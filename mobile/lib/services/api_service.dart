import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class ApiService {
  static String? _token;

  static Future<String?> getToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('access_token');
    return _token;
  }

  static Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', token);
  }

  static Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
  }

  static Future<Map<String, String>> _headers({bool auth = true}) async {
    final h = {'Content-Type': 'application/json'};
    if (auth) {
      final t = await getToken();
      if (t != null) h['Authorization'] = 'Bearer $t';
    }
    return h;
  }

  static Map<String, dynamic> _decode(http.Response res) {
    try {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data is Map<String, dynamic>) return data;
      return {'data': data};
    } catch (_) {
      return {'detail': 'Réponse invalide (${res.statusCode})'};
    }
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/auth/login'),
      headers: await _headers(auth: false),
      body: jsonEncode({'email': email, 'password': password}),
    );
    final d = _decode(res);
    if (res.statusCode >= 400) throw Exception(d['detail'] ?? 'Identifiants invalides');
    return d;
  }

  static Future<Map<String, dynamic>> verify2FA(String twofaToken, String code) async {
    final res = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/auth/verify-2fa'),
      headers: await _headers(auth: false),
      body: jsonEncode({'twofa_token': twofaToken, 'code': code}),
    );
    final d = _decode(res);
    if (res.statusCode >= 400) throw Exception(d['detail'] ?? 'Code 2FA invalide');
    return d;
  }

  static Future<Map<String, dynamic>> setup2FA() async {
    final res = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/auth/setup-2fa'),
      headers: await _headers(),
    );
    final d = _decode(res);
    if (res.statusCode >= 400) throw Exception(d['detail'] ?? 'Erreur 2FA');
    return d;
  }

  static Future<void> verifySetup2FA(String code) async {
    final res = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/auth/verify-setup'),
      headers: await _headers(),
      body: jsonEncode({'code': code}),
    );
    final d = _decode(res);
    if (res.statusCode >= 400) throw Exception(d['detail'] ?? 'Code invalide');
  }

  static Future<Map<String, dynamic>> getAgentMe() async {
    final res = await http.get(
      Uri.parse('${AppConfig.apiBaseUrl}/agent/me'),
      headers: await _headers(),
    );
    final d = _decode(res);
    if (res.statusCode >= 400) throw Exception(d['detail'] ?? 'Erreur profil');
    return d;
  }

  static Future<List<dynamic>> getClients({bool cacheFallback = true}) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/agent/clients'),
        headers: await _headers(),
      );
      if (res.statusCode >= 400) throw Exception('Erreur clients');
      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cache_clients', jsonEncode(list));
      return list;
    } catch (_) {
      if (!cacheFallback) rethrow;
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('cache_clients');
      if (raw != null) return jsonDecode(raw) as List<dynamic>;
      rethrow;
    }
  }

  static Future<List<dynamic>> getProduits({bool cacheFallback = true}) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/agent/produits'),
        headers: await _headers(),
      );
      if (res.statusCode >= 400) throw Exception('Erreur produits');
      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cache_produits', jsonEncode(list));
      return list;
    } catch (_) {
      if (!cacheFallback) rethrow;
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('cache_produits');
      if (raw != null) return jsonDecode(raw) as List<dynamic>;
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> createDepot(Map<String, dynamic> payload) async {
    final res = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/agent/depots'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    final d = _decode(res);
    if (res.statusCode >= 400) throw Exception(d['detail'] ?? 'Erreur dépôt');
    return d;
  }

  static Future<List<dynamic>> getDepots() async {
    final res = await http.get(
      Uri.parse('${AppConfig.apiBaseUrl}/agent/depots'),
      headers: await _headers(),
    );
    if (res.statusCode >= 400) throw Exception('Erreur historique');
    return jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
  }

  static Future<Map<String, dynamic>> syncDepots(List<Map<String, dynamic>> depots) async {
    final res = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/agent/sync'),
      headers: await _headers(),
      body: jsonEncode(depots),
    );
    final d = _decode(res);
    if (res.statusCode >= 400) throw Exception(d['detail'] ?? 'Erreur sync');
    return d;
  }
}
