import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/menu_model.dart';
import '../models/order_model.dart';

class AppUser {
  final int id;
  final String nama;
  final String email;
  final String role;

  const AppUser({
    required this.id,
    required this.nama,
    required this.email,
    required this.role,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      nama: json['nama']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'pelanggan',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'email': email,
        'role': role,
      };
}

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000/api',
  );
  static const String imageBaseUrl = String.fromEnvironment(
    'IMAGE_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000/uploads',
  );

  static const String _tokenKey = 'CAHBUMEN_JWT_TOKEN';
  static const String _userKey = 'CAHBUMEN_USER_DATA';

  static Uri _uri(String path) => Uri.parse('$baseUrl$path');

  static String imageUrl(String? fileName) {
    if (fileName == null || fileName.isEmpty) return '';
    return '$imageBaseUrl/$fileName';
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static dynamic _unwrap(Map<String, dynamic> body) {
    if (body['success'] != true) {
      throw ApiException(
        body['message']?.toString() ?? 'Request failed. Please try again.',
      );
    }
    return body['data'];
  }

  static Future<dynamic> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(const Duration(seconds: 15));
      final Map<String, dynamic> body;
      try {
        body = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        throw ApiException(
          'The server returned an unrecognized response (${response.statusCode}).',
        );
      }
      return _unwrap(body);
    } on ApiException {
      rethrow;
    } on http.ClientException {
      throw const ApiException(
        'Cannot reach $baseUrl. Check the backend address.',
      );
    } on TimeoutException {
      throw const ApiException(
        'Connection timed out while reaching $baseUrl. Check the backend and firewall.',
      );
    } catch (e) {
      throw ApiException('Something went wrong: $e');
    }
  }

  static List<T> _parseList<T>(
      dynamic data, T Function(Map<String, dynamic>) mapper) {
    final list = (data as List?) ?? const <dynamic>[];
    return list
        .map((e) => mapper(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final data = await _send(
      () async => http.post(
        _uri('/auth/login'),
        headers: await _headers(),
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
        }),
      ),
    ) as Map<String, dynamic>;

    final token = data['token']?.toString() ?? '';
    final rawUser = data['user'] as Map? ?? {};
    final user = AppUser.fromJson(Map<String, dynamic>.from(rawUser));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
    return user;
  }

  static Future<void> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    await _send(
      () async => http.post(
        _uri('/auth/register'),
        headers: await _headers(),
        body: jsonEncode({
          'nama': nama.trim(),
          'email': email.trim(),
          'password': password,
          'role': 'pelanggan',
        }),
      ),
    );
  }

  static Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final rawUser = prefs.getString(_userKey);
    if (token == null || token.isEmpty || rawUser == null) return null;

    try {
      return AppUser.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
    } catch (_) {
      await logout();
      return null;
    }
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  static Future<List<MenuModel>> getMenus() async {
    final data = await _send(
      () async => http.get(_uri('/menu'), headers: await _headers()),
    );
    return _parseList(data, MenuModel.fromJson);
  }

  static MediaType _imageContentType(XFile file) {
    final mime = file.mimeType?.toLowerCase();
    if (mime != null && mime.startsWith('image/')) {
      return MediaType.parse(mime);
    }

    // fromBytes defaults to application/octet-stream, which the backend
    // rejects. Derive the type from the file name as a fallback.
    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return MediaType('image', 'png');
    if (name.endsWith('.webp')) return MediaType('image', 'webp');
    if (name.endsWith('.gif')) return MediaType('image', 'gif');
    return MediaType('image', 'jpeg');
  }

  static Future<void> saveMenu({
    int? id,
    required String nama,
    required String deskripsi,
    required double harga,
    required int stok,
    XFile? foto,
  }) async {
    final isCreate = id == null;
    final uri = _uri(isCreate ? '/menu' : '/menu/$id');

    await _send(() async {
      final request = http.MultipartRequest(isCreate ? 'POST' : 'PUT', uri);
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields.addAll({
        'nama': nama.trim(),
        'deskripsi': deskripsi.trim(),
        'harga': harga.toStringAsFixed(0),
        'stok': stok.toString(),
      });
      if (foto != null) {
        // fromBytes bekerja di mobile, desktop, dan web (tanpa dart:io).
        final bytes = await foto.readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            'foto',
            bytes,
            filename: foto.name.isEmpty ? 'menu.jpg' : foto.name,
            contentType: _imageContentType(foto),
          ),
        );
      }
      return http.Response.fromStream(await request.send());
    });
  }

  static Future<void> deleteMenu(int id) async {
    await _send(
      () async => http.delete(_uri('/menu/$id'), headers: await _headers()),
    );
  }

  static Future<List<OrderModel>> getMyOrders() async {
    final data = await _send(
      () async => http.get(_uri('/pesanan/me'), headers: await _headers()),
    );
    return _parseList(data, OrderModel.fromJson);
  }

  static Future<List<OrderModel>> getAllOrders() async {
    final data = await _send(
      () async => http.get(_uri('/pesanan'), headers: await _headers()),
    );
    return _parseList(data, OrderModel.fromJson);
  }

  static Future<Map<String, dynamic>> createOrder({
    required List<Map<String, dynamic>> items,
    String? catatan,
    String? tipePesanan,
  }) async {
    final data = await _send(
      () async => http.post(
        _uri('/pesanan'),
        headers: await _headers(),
        body: jsonEncode({
          'items': items,
          if (catatan != null) 'catatan': catatan,
          if (tipePesanan != null) 'tipe_pesanan': tipePesanan,
        }),
      ),
    ) as Map<String, dynamic>;
    return data;
  }

  /// Minta snap token Midtrans ke backend.
  static Future<String> createSnapToken({
    required String orderId,
    required double total,
  }) async {
    final data = await _send(
      () async => http.post(
        _uri('/pembayaran/midtrans-token'),
        headers: await _headers(),
        body: jsonEncode({
          'order_id': orderId,
          'total_harga': total,
        }),
      ),
    ) as Map<String, dynamic>;

    final token = data['token']?.toString() ?? '';
    if (token.isEmpty) {
      throw const ApiException('Snap token tidak diterima dari server.');
    }
    return token;
  }

  static Future<void> updateOrderStatus(int id, String status) async {
    await _send(
      () async => http.patch(
        _uri('/pesanan/$id/status'),
        headers: await _headers(),
        body: jsonEncode({'status': status}),
      ),
    );
  }

  static Future<void> deleteOrder(int id) async {
    await _send(
      () async => http.delete(_uri('/pesanan/$id'), headers: await _headers()),
    );
  }
}
