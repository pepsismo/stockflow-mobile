import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final List<String> errors;

  const ApiException(
    this.message, {
    this.statusCode,
    this.errors = const [],
  });

  @override
  String toString() => message;
}

class StockFlowApiClient {
  StockFlowApiClient({
    String? baseUrl,
    http.Client? httpClient,
  })  : _baseUrl = _normalizeUrl(baseUrl ?? defaultBaseUrl()),
        _http = httpClient ?? http.Client();

  static const String _envApiUrl = String.fromEnvironment('API_URL');

  /// En Android Emulator, localhost de la PC es 10.0.2.2; en iOS Simulator es localhost.
  static String defaultBaseUrl() {
    if (_envApiUrl.isNotEmpty) return _normalizeUrl(_envApiUrl);
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:3000/api';
    }
    return 'http://localhost:3000/api';
  }

  static String _normalizeUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  final http.Client _http;
  String _baseUrl;
  String? _token;

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void setBaseUrl(String url) {
    _baseUrl = _normalizeUrl(url);
  }

  void setToken(String? token) {
    _token = (token != null && token.trim().isNotEmpty) ? token.trim() : null;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? queryParams,
  }) async {
    final filteredParams = <String, String>{};
    if (queryParams != null) {
      queryParams.forEach((key, value) {
        if (value.trim().isNotEmpty) {
          filteredParams[key] = value.trim();
        }
      });
    }

    final uri = Uri.parse('$_baseUrl$endpoint').replace(
      queryParameters: filteredParams.isEmpty ? null : filteredParams,
    );

    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };

    http.Response response;
    try {
      const timeout = Duration(seconds: 12);
      switch (method) {
        case 'GET':
          response = await _http.get(uri, headers: headers).timeout(timeout);
          break;
        case 'POST':
          response = await _http
              .post(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(timeout);
          break;
        case 'PUT':
          response = await _http
              .put(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(timeout);
          break;
        case 'DELETE':
          response = await _http.delete(uri, headers: headers).timeout(timeout);
          break;
        default:
          throw ApiException('Método HTTP no soportado: $method');
      }
    } on TimeoutException {
      throw const ApiException(
        'Tiempo de espera agotado. Verificá que el servidor StockFlow esté encendido.',
      );
    } on SocketException {
      throw ApiException(
        'No se pudo conectar con $_baseUrl. Revisá la URL del servidor y tu red.',
      );
    } catch (_) {
      throw const ApiException('Error de red al comunicarse con la API.');
    }

    Map<String, dynamic>? payload;
    try {
      if (response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          payload = decoded;
        }
      }
    } catch (_) {
      payload = null;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = payload?['message']?.toString() ??
          'Error HTTP ${response.statusCode}';
      final rawErrors = payload?['errors'];
      final errors = rawErrors is List
          ? rawErrors.map((e) => e.toString()).toList()
          : const <String>[];
      throw ApiException(
        message,
        statusCode: response.statusCode,
        errors: errors,
      );
    }

    return payload ?? const <String, dynamic>{};
  }

  // ==================== Salud & Resumen ====================

  Future<Map<String, dynamic>> checkHealth() => _request('GET', '/health');

  Future<ResumenInventario> getResumen() async {
    final res = await _request('GET', '/resumen');
    return ResumenInventario.fromJson(res['data'] as Map<String, dynamic>);
  }

  // ==================== Autenticación ====================

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final res = await _request(
      'POST',
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    return AuthResponse.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<AuthResponse> register({
    required String nombre,
    required String email,
    required String password,
  }) async {
    final res = await _request(
      'POST',
      '/auth/register',
      body: {
        'nombre': nombre.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    return AuthResponse.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<AuthUser> me() async {
    final res = await _request('GET', '/auth/me');
    return AuthUser.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> logout() async {
    await _request('POST', '/auth/logout');
  }

  // ==================== Categorías ====================

  Future<List<Categoria>> listCategorias({String search = ''}) async {
    final res = await _request(
      'GET',
      '/categorias',
      queryParams: {'search': search},
    );
    final list = (res['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => Categoria.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Categoria> createCategoria({
    required String nombre,
    String? descripcion,
  }) async {
    final res = await _request(
      'POST',
      '/categorias',
      body: {'nombre': nombre.trim(), 'descripcion': descripcion?.trim() ?? ''},
    );
    return Categoria.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Categoria> updateCategoria(
    int id, {
    required String nombre,
    String? descripcion,
  }) async {
    final res = await _request(
      'PUT',
      '/categorias/$id',
      body: {'nombre': nombre.trim(), 'descripcion': descripcion?.trim() ?? ''},
    );
    return Categoria.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteCategoria(int id) async {
    await _request('DELETE', '/categorias/$id');
  }

  // ==================== Proveedores ====================

  Future<List<Proveedor>> listProveedores({String search = ''}) async {
    final res = await _request(
      'GET',
      '/proveedores',
      queryParams: {'search': search},
    );
    final list = (res['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => Proveedor.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Proveedor> createProveedor({
    required String nombre,
    required String cuit,
    required String email,
    String? telefono,
    String? direccion,
  }) async {
    final res = await _request(
      'POST',
      '/proveedores',
      body: {
        'nombre': nombre.trim(),
        'cuit': cuit.trim(),
        'email': email.trim(),
        'telefono': telefono?.trim() ?? '',
        'direccion': direccion?.trim() ?? '',
      },
    );
    return Proveedor.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Proveedor> updateProveedor(
    int id, {
    required String nombre,
    required String cuit,
    required String email,
    String? telefono,
    String? direccion,
  }) async {
    final res = await _request(
      'PUT',
      '/proveedores/$id',
      body: {
        'nombre': nombre.trim(),
        'cuit': cuit.trim(),
        'email': email.trim(),
        'telefono': telefono?.trim() ?? '',
        'direccion': direccion?.trim() ?? '',
      },
    );
    return Proveedor.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteProveedor(int id) async {
    await _request('DELETE', '/proveedores/$id');
  }

  // ==================== Productos ====================

  Future<List<Producto>> listProductos({
    String search = '',
    int? categoriaId,
    int? proveedorId,
    bool onlyLowStock = false,
  }) async {
    final res = await _request(
      'GET',
      '/productos',
      queryParams: {
        'search': search,
        if (categoriaId != null) 'categoria_id': categoriaId.toString(),
        if (proveedorId != null) 'proveedor_id': proveedorId.toString(),
        if (onlyLowStock) 'stock_bajo': 'true',
      },
    );
    final list = (res['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => Producto.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Producto> createProducto({
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    required int stock,
    required int stockMinimo,
    required int categoriaId,
    required int proveedorId,
  }) async {
    final res = await _request(
      'POST',
      '/productos',
      body: {
        'codigo': codigo.trim(),
        'nombre': nombre.trim(),
        'descripcion': descripcion?.trim() ?? '',
        'precio': precio,
        'stock': stock,
        'stock_minimo': stockMinimo,
        'categoria_id': categoriaId,
        'proveedor_id': proveedorId,
      },
    );
    return Producto.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Producto> updateProducto(
    int id, {
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    required int stock,
    required int stockMinimo,
    required int categoriaId,
    required int proveedorId,
  }) async {
    final res = await _request(
      'PUT',
      '/productos/$id',
      body: {
        'codigo': codigo.trim(),
        'nombre': nombre.trim(),
        'descripcion': descripcion?.trim() ?? '',
        'precio': precio,
        'stock': stock,
        'stock_minimo': stockMinimo,
        'categoria_id': categoriaId,
        'proveedor_id': proveedorId,
      },
    );
    return Producto.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteProducto(int id) async {
    await _request('DELETE', '/productos/$id');
  }

  // ==================== Movimientos ====================

  Future<List<Movimiento>> listMovimientos({
    int? productoId,
    String tipo = '',
  }) async {
    final res = await _request(
      'GET',
      '/movimientos',
      queryParams: {
        if (productoId != null) 'producto_id': productoId.toString(),
        'tipo': tipo,
      },
    );
    final list = (res['data'] as List<dynamic>? ?? []);
    return list
        .map((e) => Movimiento.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Movimiento> createMovimiento({
    required int productoId,
    required String tipo,
    required int cantidad,
    required String motivo,
  }) async {
    final res = await _request(
      'POST',
      '/movimientos',
      body: {
        'producto_id': productoId,
        'tipo': tipo,
        'cantidad': cantidad,
        'motivo': motivo.trim(),
      },
    );
    return Movimiento.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Movimiento> updateMovimiento(
    int id, {
    required int productoId,
    required String tipo,
    required int cantidad,
    required String motivo,
  }) async {
    final res = await _request(
      'PUT',
      '/movimientos/$id',
      body: {
        'producto_id': productoId,
        'tipo': tipo,
        'cantidad': cantidad,
        'motivo': motivo.trim(),
      },
    );
    return Movimiento.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteMovimiento(int id) async {
    await _request('DELETE', '/movimientos/$id');
  }
}
