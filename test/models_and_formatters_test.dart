import 'package:flutter_test/flutter_test.dart';
import 'package:stockflow_mobile/core/utils/formatters.dart';
import 'package:stockflow_mobile/models/models.dart';

void main() {
  group('Formatters', () {
    test('formatea montos en pesos argentinos (ARS)', () {
      expect(Formatters.currencyArs(0), '\$ 0,00');
      expect(Formatters.currencyArs(29900), '\$ 29.900,00');
      expect(Formatters.currencyArs(3775600.5), '\$ 3.775.600,50');
    });

    test('formatea fechas ISO o devuelve guion si está vacío', () {
      expect(Formatters.shortDateTime(null), '—');
      expect(Formatters.shortDateTime(''), '—');
      expect(
        Formatters.shortDateTime('2026-11-26T12:30:00.000Z').contains('/2026'),
        isTrue,
      );
    });
  });

  group('Models', () {
    test('Producto detecta alerta de stock bajo correctamente', () {
      final low = Producto.fromJson({
        'id': 2,
        'codigo': 'ELEC-002',
        'nombre': 'Mouse Inalámbrico',
        'precio': 29900,
        'stock': 4,
        'stock_minimo': 6,
        'categoria_id': 1,
        'categoria_nombre': 'Electrónica',
        'proveedor_id': 1,
        'proveedor_nombre': 'TecnoSur S.A.',
      });

      final ok = Producto.fromJson({
        'id': 1,
        'codigo': 'ELEC-001',
        'nombre': 'Teclado Mecánico',
        'precio': 68500,
        'stock': 18,
        'stock_minimo': 5,
        'categoria_id': 1,
        'categoria_nombre': 'Electrónica',
        'proveedor_id': 1,
        'proveedor_nombre': 'TecnoSur S.A.',
      });

      expect(low.isLowStock, isTrue);
      expect(ok.isLowStock, isFalse);
      expect(low.precio, 29900.0);
    });

    test('ResumenInventario parsea correctamente el JSON de /api/resumen', () {
      final resumen = ResumenInventario.fromJson({
        'total_productos': 4,
        'productos_stock_bajo': 1,
        'unidades_en_stock': 41,
        'valor_inventario': 3775600,
        'total_categorias': 3,
        'total_proveedores': 3,
        'total_movimientos': 4,
      });

      expect(resumen.totalProductos, 4);
      expect(resumen.productosStockBajo, 1);
      expect(resumen.valorInventario, 3775600.0);
    });
  });
}
