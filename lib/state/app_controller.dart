import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../services/session_storage.dart';

class AppController extends ChangeNotifier {
  AppController({
    StockFlowApiClient? apiClient,
    SessionStorage? storage,
  })  : api = apiClient ?? StockFlowApiClient(),
        _storage = storage ?? SessionStorage();

  final StockFlowApiClient api;
  final SessionStorage _storage;

  // Estado general
  bool _initialized = false;
  bool? _apiOnline;
  String _apiStatusText = 'Verificando API...';
  AuthUser? _user;

  // Datos
  ResumenInventario _resumen = ResumenInventario.empty;
  List<Producto> _lowStockProductos = const [];
  List<Movimiento> _recentMovimientos = const [];
  List<Producto> _productos = const [];
  List<Categoria> _categorias = const [];
  List<Proveedor> _proveedores = const [];
  List<Movimiento> _movimientos = const [];

  // Carga por sección
  bool _loadingDashboard = false;
  bool _loadingProductos = false;
  bool _loadingCategorias = false;
  bool _loadingProveedores = false;
  bool _loadingMovimientos = false;

  // Últimos filtros aplicados (para recargar correctamente tras mutaciones)
  String _prodSearch = '';
  int? _prodCategoriaFilter;
  bool _prodLowStockOnly = false;
  String _catSearch = '';
  String _provSearch = '';
  String _movTipoFilter = '';

  // Getters
  bool get initialized => _initialized;
  bool? get apiOnline => _apiOnline;
  String get apiStatusText => _apiStatusText;
  AuthUser? get user => _user;
  bool get isAuthenticated => _user != null && api.token != null;
  String get apiBaseUrl => api.baseUrl;

  ResumenInventario get resumen => _resumen;
  List<Producto> get lowStockProductos => _lowStockProductos;
  List<Movimiento> get recentMovimientos => _recentMovimientos;
  List<Producto> get productos => _productos;
  List<Categoria> get categorias => _categorias;
  List<Proveedor> get proveedores => _proveedores;
  List<Movimiento> get movimientos => _movimientos;

  bool get loadingDashboard => _loadingDashboard;
  bool get loadingProductos => _loadingProductos;
  bool get loadingCategorias => _loadingCategorias;
  bool get loadingProveedores => _loadingProveedores;
  bool get loadingMovimientos => _loadingMovimientos;

  Future<void> init() async {
    final savedUrl = await _storage.getSavedApiUrl();
    if (savedUrl != null && savedUrl.isNotEmpty) {
      api.setBaseUrl(savedUrl);
    }

    final savedToken = await _storage.getToken();
    final savedUser = await _storage.getUser();
    if (savedToken != null && savedToken.isNotEmpty) {
      api.setToken(savedToken);
      _user = savedUser;
    }

    _initialized = true;
    notifyListeners();

    await Future.wait([
      checkHealth(),
      verifySession(),
      loadDashboard(),
    ]);
  }

  Future<void> checkHealth() async {
    try {
      final res = await api.checkHealth();
      _apiOnline = true;
      final db = res['database']?.toString() ?? 'connected';
      _apiStatusText = 'API Online ($db)';
    } catch (_) {
      _apiOnline = false;
      _apiStatusText = 'API / MySQL sin conexión';
    }
    notifyListeners();
  }

  Future<void> updateServerUrl(String url) async {
    api.setBaseUrl(url);
    await _storage.saveApiUrl(api.baseUrl);
    notifyListeners();
    await checkHealth();
    await verifySession();
    await loadDashboard();
  }

  Future<void> verifySession() async {
    if (api.token == null) {
      _user = null;
      notifyListeners();
      return;
    }
    try {
      final freshUser = await api.me();
      _user = freshUser;
      await _storage.saveSession(api.token!, freshUser);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _clearLocalSession();
      }
    } catch (_) {
      // Mantiene usuario cacheado si no hay conexión temporalmente
    }
    notifyListeners();
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final res = await api.login(email: email, password: password);
    api.setToken(res.accessToken);
    _user = res.user;
    await _storage.saveSession(res.accessToken, res.user);
    notifyListeners();
  }

  Future<void> register({
    required String nombre,
    required String email,
    required String password,
  }) async {
    final res = await api.register(
      nombre: nombre,
      email: email,
      password: password,
    );
    api.setToken(res.accessToken);
    _user = res.user;
    await _storage.saveSession(res.accessToken, res.user);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      if (api.token != null) {
        await api.logout();
      }
    } catch (_) {
      // El cierre es stateless del lado cliente
    }
    await _clearLocalSession();
    notifyListeners();
  }

  Future<void> _clearLocalSession() async {
    api.setToken(null);
    _user = null;
    await _storage.clearSession();
  }

  Future<T> _guardMutation<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _clearLocalSession();
        notifyListeners();
      }
      rethrow;
    }
  }

  // ==================== Carga de secciones ====================

  Future<void> loadDashboard() async {
    _loadingDashboard = true;
    notifyListeners();
    try {
      final results = await Future.wait<dynamic>([
        api.getResumen(),
        api.listProductos(onlyLowStock: true),
        api.listMovimientos(),
      ]);
      _resumen = results[0] as ResumenInventario;
      _lowStockProductos = results[1] as List<Producto>;
      _recentMovimientos = results[2] as List<Movimiento>;
      _apiOnline = true;
      _apiStatusText = 'API Online (connected)';
    } finally {
      _loadingDashboard = false;
      notifyListeners();
    }
  }

  Future<void> loadCatalogRefs() async {
    final results = await Future.wait<dynamic>([
      api.listCategorias(),
      api.listProveedores(),
    ]);
    _categorias = results[0] as List<Categoria>;
    _proveedores = results[1] as List<Proveedor>;
    notifyListeners();
  }

  Future<void> loadProductos({
    String? search,
    int? categoriaId,
    bool clearCategoria = false,
    bool? onlyLowStock,
  }) async {
    if (search != null) _prodSearch = search;
    if (clearCategoria) {
      _prodCategoriaFilter = null;
    } else if (categoriaId != null) {
      _prodCategoriaFilter = categoriaId;
    }
    if (onlyLowStock != null) _prodLowStockOnly = onlyLowStock;

    _loadingProductos = true;
    notifyListeners();
    try {
      _productos = await api.listProductos(
        search: _prodSearch,
        categoriaId: _prodCategoriaFilter,
        onlyLowStock: _prodLowStockOnly,
      );
    } finally {
      _loadingProductos = false;
      notifyListeners();
    }
  }

  Future<void> loadCategorias({String? search}) async {
    if (search != null) _catSearch = search;
    _loadingCategorias = true;
    notifyListeners();
    try {
      _categorias = await api.listCategorias(search: _catSearch);
    } finally {
      _loadingCategorias = false;
      notifyListeners();
    }
  }

  Future<void> loadProveedores({String? search}) async {
    if (search != null) _provSearch = search;
    _loadingProveedores = true;
    notifyListeners();
    try {
      _proveedores = await api.listProveedores(search: _provSearch);
    } finally {
      _loadingProveedores = false;
      notifyListeners();
    }
  }

  Future<void> loadMovimientos({String? tipo}) async {
    if (tipo != null) _movTipoFilter = tipo;
    _loadingMovimientos = true;
    notifyListeners();
    try {
      _movimientos = await api.listMovimientos(tipo: _movTipoFilter);
    } finally {
      _loadingMovimientos = false;
      notifyListeners();
    }
  }

  // ==================== CRUD Categorías ====================

  Future<void> saveCategoria({
    int? id,
    required String nombre,
    String? descripcion,
  }) async {
    await _guardMutation(() async {
      if (id == null) {
        await api.createCategoria(nombre: nombre, descripcion: descripcion);
      } else {
        await api.updateCategoria(id, nombre: nombre, descripcion: descripcion);
      }
    });
    await Future.wait([loadCategorias(), loadDashboard()]);
  }

  Future<void> removeCategoria(int id) async {
    await _guardMutation(() => api.deleteCategoria(id));
    await Future.wait([loadCategorias(), loadDashboard()]);
  }

  // ==================== CRUD Proveedores ====================

  Future<void> saveProveedor({
    int? id,
    required String nombre,
    required String cuit,
    required String email,
    String? telefono,
    String? direccion,
  }) async {
    await _guardMutation(() async {
      if (id == null) {
        await api.createProveedor(
          nombre: nombre,
          cuit: cuit,
          email: email,
          telefono: telefono,
          direccion: direccion,
        );
      } else {
        await api.updateProveedor(
          id,
          nombre: nombre,
          cuit: cuit,
          email: email,
          telefono: telefono,
          direccion: direccion,
        );
      }
    });
    await Future.wait([loadProveedores(), loadDashboard()]);
  }

  Future<void> removeProveedor(int id) async {
    await _guardMutation(() => api.deleteProveedor(id));
    await Future.wait([loadProveedores(), loadDashboard()]);
  }

  // ==================== CRUD Productos ====================

  Future<void> saveProducto({
    int? id,
    required String codigo,
    required String nombre,
    String? descripcion,
    required double precio,
    required int stock,
    required int stockMinimo,
    required int categoriaId,
    required int proveedorId,
  }) async {
    await _guardMutation(() async {
      if (id == null) {
        await api.createProducto(
          codigo: codigo,
          nombre: nombre,
          descripcion: descripcion,
          precio: precio,
          stock: stock,
          stockMinimo: stockMinimo,
          categoriaId: categoriaId,
          proveedorId: proveedorId,
        );
      } else {
        await api.updateProducto(
          id,
          codigo: codigo,
          nombre: nombre,
          descripcion: descripcion,
          precio: precio,
          stock: stock,
          stockMinimo: stockMinimo,
          categoriaId: categoriaId,
          proveedorId: proveedorId,
        );
      }
    });
    await Future.wait([loadProductos(), loadDashboard()]);
  }

  Future<void> removeProducto(int id) async {
    await _guardMutation(() => api.deleteProducto(id));
    await Future.wait([loadProductos(), loadDashboard()]);
  }

  // ==================== CRUD Movimientos ====================

  Future<void> saveMovimiento({
    int? id,
    required int productoId,
    required String tipo,
    required int cantidad,
    required String motivo,
  }) async {
    await _guardMutation(() async {
      if (id == null) {
        await api.createMovimiento(
          productoId: productoId,
          tipo: tipo,
          cantidad: cantidad,
          motivo: motivo,
        );
      } else {
        await api.updateMovimiento(
          id,
          productoId: productoId,
          tipo: tipo,
          cantidad: cantidad,
          motivo: motivo,
        );
      }
    });
    await Future.wait([loadMovimientos(), loadProductos(), loadDashboard()]);
  }

  Future<void> removeMovimiento(int id) async {
    await _guardMutation(() => api.deleteMovimiento(id));
    await Future.wait([loadMovimientos(), loadProductos(), loadDashboard()]);
  }
}
