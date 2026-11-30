class AuthUser {
  final int id;
  final String nombre;
  final String email;
  final String rol;

  const AuthUser({
    required this.id,
    required this.nombre,
    required this.email,
    required this.rol,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num).toInt(),
      nombre: (json['nombre'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      rol: (json['rol'] ?? 'OPERADOR').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'email': email,
        'rol': rol,
      };
}

class AuthResponse {
  final AuthUser user;
  final String accessToken;

  const AuthResponse({
    required this.user,
    required this.accessToken,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      user: AuthUser.fromJson(json['user'] as Map<String, dynamic>),
      accessToken: (json['access_token'] ?? '').toString(),
    );
  }
}

class ResumenInventario {
  final int totalProductos;
  final int productosStockBajo;
  final int unidadesEnStock;
  final double valorInventario;
  final int totalCategorias;
  final int totalProveedores;
  final int totalMovimientos;

  const ResumenInventario({
    required this.totalProductos,
    required this.productosStockBajo,
    required this.unidadesEnStock,
    required this.valorInventario,
    required this.totalCategorias,
    required this.totalProveedores,
    required this.totalMovimientos,
  });

  static const empty = ResumenInventario(
    totalProductos: 0,
    productosStockBajo: 0,
    unidadesEnStock: 0,
    valorInventario: 0,
    totalCategorias: 0,
    totalProveedores: 0,
    totalMovimientos: 0,
  );

  factory ResumenInventario.fromJson(Map<String, dynamic> json) {
    return ResumenInventario(
      totalProductos: _toInt(json['total_productos']),
      productosStockBajo: _toInt(json['productos_stock_bajo']),
      unidadesEnStock: _toInt(json['unidades_en_stock']),
      valorInventario: _toDouble(json['valor_inventario']),
      totalCategorias: _toInt(json['total_categorias']),
      totalProveedores: _toInt(json['total_proveedores']),
      totalMovimientos: _toInt(json['total_movimientos']),
    );
  }
}

class Categoria {
  final int id;
  final String nombre;
  final String? descripcion;
  final int totalProductos;

  const Categoria({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.totalProductos = 0,
  });

  factory Categoria.fromJson(Map<String, dynamic> json) {
    return Categoria(
      id: _toInt(json['id']),
      nombre: (json['nombre'] ?? '').toString(),
      descripcion: json['descripcion']?.toString(),
      totalProductos: _toInt(json['total_productos']),
    );
  }
}

class Proveedor {
  final int id;
  final String nombre;
  final String cuit;
  final String email;
  final String? telefono;
  final String? direccion;
  final int totalProductos;

  const Proveedor({
    required this.id,
    required this.nombre,
    required this.cuit,
    required this.email,
    this.telefono,
    this.direccion,
    this.totalProductos = 0,
  });

  factory Proveedor.fromJson(Map<String, dynamic> json) {
    return Proveedor(
      id: _toInt(json['id']),
      nombre: (json['nombre'] ?? '').toString(),
      cuit: (json['cuit'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      telefono: json['telefono']?.toString(),
      direccion: json['direccion']?.toString(),
      totalProductos: _toInt(json['total_productos']),
    );
  }
}

class Producto {
  final int id;
  final String codigo;
  final String nombre;
  final String? descripcion;
  final double precio;
  final int stock;
  final int stockMinimo;
  final int categoriaId;
  final String categoriaNombre;
  final int proveedorId;
  final String proveedorNombre;

  const Producto({
    required this.id,
    required this.codigo,
    required this.nombre,
    this.descripcion,
    required this.precio,
    required this.stock,
    required this.stockMinimo,
    required this.categoriaId,
    required this.categoriaNombre,
    required this.proveedorId,
    required this.proveedorNombre,
  });

  bool get isLowStock => stock <= stockMinimo;

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: _toInt(json['id']),
      codigo: (json['codigo'] ?? '').toString(),
      nombre: (json['nombre'] ?? '').toString(),
      descripcion: json['descripcion']?.toString(),
      precio: _toDouble(json['precio']),
      stock: _toInt(json['stock']),
      stockMinimo: _toInt(json['stock_minimo']),
      categoriaId: _toInt(json['categoria_id']),
      categoriaNombre: (json['categoria_nombre'] ?? '').toString(),
      proveedorId: _toInt(json['proveedor_id']),
      proveedorNombre: (json['proveedor_nombre'] ?? '').toString(),
    );
  }
}

class Movimiento {
  final int id;
  final int productoId;
  final String productoCodigo;
  final String productoNombre;
  final int? usuarioId;
  final String? usuarioNombre;
  final String tipo;
  final int cantidad;
  final String motivo;
  final String? fecha;

  const Movimiento({
    required this.id,
    required this.productoId,
    required this.productoCodigo,
    required this.productoNombre,
    this.usuarioId,
    this.usuarioNombre,
    required this.tipo,
    required this.cantidad,
    required this.motivo,
    this.fecha,
  });

  factory Movimiento.fromJson(Map<String, dynamic> json) {
    return Movimiento(
      id: _toInt(json['id']),
      productoId: _toInt(json['producto_id']),
      productoCodigo: (json['producto_codigo'] ?? '').toString(),
      productoNombre: (json['producto_nombre'] ?? '').toString(),
      usuarioId: json['usuario_id'] == null ? null : _toInt(json['usuario_id']),
      usuarioNombre: json['usuario_nombre']?.toString(),
      tipo: (json['tipo'] ?? '').toString().toUpperCase(),
      cantidad: _toInt(json['cantidad']),
      motivo: (json['motivo'] ?? '').toString(),
      fecha: json['fecha']?.toString(),
    );
  }
}

int _toInt(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? 0;
}

double _toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}
