import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/stockflow_theme.dart';
import '../core/utils/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_controller.dart';
import '../widgets/stockflow_widgets.dart';
import '../widgets/touch_pickers.dart';

class ProductosTab extends StatefulWidget {
  const ProductosTab({
    super.key,
    required this.controller,
    required this.ensureSession,
    required this.onLoginTap,
    required this.onQuickMovimiento,
  });

  final AppController controller;
  final Future<bool> Function() ensureSession;
  final VoidCallback onLoginTap;
  final ValueChanged<Producto> onQuickMovimiento;

  @override
  State<ProductosTab> createState() => _ProductosTabState();
}

class _ProductosTabState extends State<ProductosTab> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  int? _selectedCategoryId;
  bool _onlyLowStock = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyFilters() async {
    try {
      await widget.controller.loadProductos(
        search: _searchCtrl.text.trim(),
        categoriaId: _selectedCategoryId,
        clearCategoria: _selectedCategoryId == null,
        onlyLowStock: _onlyLowStock,
      );
    } catch (e) {
      if (mounted) StockFlowToast.showError(context, e);
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), _applyFilters);
  }

  Future<void> _editProducto(Producto item) async {
    if (!await widget.ensureSession()) return;
    if (!mounted) return;
    await showProductoFormSheet(context, widget.controller, existing: item);
  }

  Future<void> _deleteProducto(Producto item) async {
    if (!await widget.ensureSession()) return;
    if (!mounted) return;
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Eliminar producto',
      message:
          '¿Seguro que deseás eliminar "${item.nombre}" (${item.codigo}) y su historial de movimientos?',
    );
    if (!confirmed) return;

    try {
      await widget.controller.removeProducto(item.id);
      if (mounted) {
        StockFlowToast.show(
          context,
          'Producto eliminado.',
          tone: ToastTone.success,
        );
      }
    } catch (e) {
      if (mounted) StockFlowToast.showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productos = widget.controller.productos;
    final categorias = widget.controller.categorias;

    return RefreshIndicator(
      color: StockFlowColors.primary,
      onRefresh: () async {
        try {
          await Future.wait([
            widget.controller.loadCatalogRefs(),
            _applyFilters(),
          ]);
        } catch (e) {
          if (context.mounted) StockFlowToast.showError(context, e);
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          if (!widget.controller.isAuthenticated)
            GuestReadOnlyBanner(onLoginTap: widget.onLoginTap),

          // Búsqueda grande y cómoda
          TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _applyFilters(),
            decoration: InputDecoration(
              hintText: 'Buscar por código o nombre...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                        _applyFilters();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 12),

          // Chips táctiles de filtro (Stock bajo + Categorías)
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                FilterChip(
                  label: const Text('Solo stock bajo'),
                  selected: _onlyLowStock,
                  selectedColor: StockFlowColors.warningSoft,
                  checkmarkColor: StockFlowColors.warningText,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _onlyLowStock
                        ? StockFlowColors.warningText
                        : StockFlowColors.textMain,
                  ),
                  onSelected: (val) {
                    setState(() => _onlyLowStock = val);
                    _applyFilters();
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Todas'),
                  selected: _selectedCategoryId == null,
                  selectedColor: StockFlowColors.primarySoft,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _selectedCategoryId == null
                        ? StockFlowColors.primaryDeep
                        : StockFlowColors.textMain,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedCategoryId = null);
                    _applyFilters();
                  },
                ),
                for (final cat in categorias) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(cat.nombre),
                    selected: _selectedCategoryId == cat.id,
                    selectedColor: StockFlowColors.primarySoft,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _selectedCategoryId == cat.id
                          ? StockFlowColors.primaryDeep
                          : StockFlowColors.textMain,
                    ),
                    onSelected: (_) {
                      setState(() => _selectedCategoryId = cat.id);
                      _applyFilters();
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (widget.controller.loadingProductos && productos.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (productos.isEmpty)
            const EmptyStateCard(
              icon: Icons.inventory_2_outlined,
              title: 'No se encontraron productos',
              subtitle: 'Probá limpiando los filtros o agregá un nuevo producto.',
            )
          else
            for (final p in productos) ...[
              _ProductoCard(
                producto: p,
                onQuickMovimiento: () => widget.onQuickMovimiento(p),
                onEdit: () => _editProducto(p),
                onDelete: () => _deleteProducto(p),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _ProductoCard extends StatelessWidget {
  const _ProductoCard({
    required this.producto,
    required this.onQuickMovimiento,
    required this.onEdit,
    required this.onDelete,
  });

  final Producto producto;
  final VoidCallback onQuickMovimiento;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return StockFlowCard(
      leftAccentColor: producto.isLowStock ? StockFlowColors.warning : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CodeTag(producto.codigo),
              const Spacer(),
              StatusBadge(
                label: producto.isLowStock
                    ? 'Stock: ${producto.stock} (mín. ${producto.stockMinimo})'
                    : 'Stock: ${producto.stock}',
                tone: producto.isLowStock ? BadgeTone.danger : BadgeTone.ok,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            producto.nombre,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: StockFlowColors.textMain,
            ),
          ),
          if (producto.descripcion != null &&
              producto.descripcion!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              producto.descripcion!,
              style: const TextStyle(
                fontSize: 13.5,
                color: StockFlowColors.textMuted,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MetaChip(
                icon: Icons.category_outlined,
                label: producto.categoriaNombre,
              ),
              _MetaChip(
                icon: Icons.local_shipping_outlined,
                label: producto.proveedorNombre,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                Formatters.currencyArs(producto.precio),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: StockFlowColors.textMain,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onQuickMovimiento,
                icon: const Icon(Icons.swap_vert_rounded, size: 18),
                label: const Text('Mover stock'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TouchCardActions(
            onEdit: onEdit,
            onDelete: onDelete,
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: StockFlowColors.bgPage,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: StockFlowColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: StockFlowColors.textMuted),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: StockFlowColors.codeText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hoja de formulario táctil para crear o editar un producto.
Future<void> showProductoFormSheet(
  BuildContext context,
  AppController controller, {
  Producto? existing,
}) async {
  if (controller.categorias.isEmpty || controller.proveedores.isEmpty) {
    try {
      await controller.loadCatalogRefs();
    } catch (e) {
      if (context.mounted) StockFlowToast.showError(context, e);
      return;
    }
  }
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ProductoFormSheet(
      controller: controller,
      existing: existing,
    ),
  );
}

class _ProductoFormSheet extends StatefulWidget {
  const _ProductoFormSheet({
    required this.controller,
    this.existing,
  });

  final AppController controller;
  final Producto? existing;

  @override
  State<_ProductoFormSheet> createState() => _ProductoFormSheetState();
}

class _ProductoFormSheetState extends State<_ProductoFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codigoCtrl;
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _precioCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _stockMinCtrl;

  int? _categoriaId;
  int? _proveedorId;
  String? _catError;
  String? _provError;

  bool _submitting = false;
  String? _errorMessage;
  List<String> _errorList = const [];

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _codigoCtrl = TextEditingController(text: item?.codigo ?? '');
    _nombreCtrl = TextEditingController(text: item?.nombre ?? '');
    _descCtrl = TextEditingController(text: item?.descripcion ?? '');
    _precioCtrl = TextEditingController(
      text: item != null ? item.precio.toStringAsFixed(2) : '',
    );
    _stockCtrl = TextEditingController(text: '${item?.stock ?? 0}');
    _stockMinCtrl = TextEditingController(text: '${item?.stockMinimo ?? 5}');
    _categoriaId = item?.categoriaId;
    _proveedorId = item?.proveedorId;
  }

  @override
  void dispose() {
    _codigoCtrl.dispose();
    _nombreCtrl.dispose();
    _descCtrl.dispose();
    _precioCtrl.dispose();
    _stockCtrl.dispose();
    _stockMinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final validFields = _formKey.currentState?.validate() ?? false;
    setState(() {
      _catError = _categoriaId == null ? 'Seleccioná una categoría.' : null;
      _provError = _proveedorId == null ? 'Seleccioná un proveedor.' : null;
    });
    if (!validFields || _categoriaId == null || _proveedorId == null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _errorMessage = null;
      _errorList = const [];
    });

    try {
      final precio =
          double.parse(_precioCtrl.text.trim().replaceAll(',', '.'));
      final stock = int.parse(_stockCtrl.text.trim());
      final stockMin = int.parse(_stockMinCtrl.text.trim());

      await widget.controller.saveProducto(
        id: widget.existing?.id,
        codigo: _codigoCtrl.text,
        nombre: _nombreCtrl.text,
        descripcion: _descCtrl.text,
        precio: precio,
        stock: stock,
        stockMinimo: stockMin,
        categoriaId: _categoriaId!,
        proveedorId: _proveedorId!,
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      StockFlowToast.show(
        context,
        _isEdit ? 'Producto actualizado.' : 'Producto creado.',
        tone: ToastTone.success,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _errorList = e.errors;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catOptions = widget.controller.categorias
        .map(
          (c) => PickerOption<int>(
            value: c.id,
            title: c.nombre,
            subtitle: c.descripcion,
          ),
        )
        .toList();

    final provOptions = widget.controller.proveedores
        .map(
          (p) => PickerOption<int>(
            value: p.id,
            title: p.nombre,
            subtitle: '${p.cuit} · ${p.email}',
          ),
        )
        .toList();

    return MobileFormSheetScaffold(
      title: _isEdit ? 'Editar Producto' : 'Nuevo Producto',
      subtitle: 'Completá los datos del artículo',
      submitLabel: _isEdit ? 'Guardar cambios' : 'Crear producto',
      isSubmitting: _submitting,
      onSubmit: _submit,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMessage != null)
              FormErrorBanner(message: _errorMessage!, errors: _errorList),
            TextFormField(
              controller: _codigoCtrl,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Código SKU *',
                hintText: 'Ej: ELEC-010',
              ),
              validator: (v) {
                if (v == null || v.trim().length < 2) {
                  return 'Mínimo 2 caracteres.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nombreCtrl,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nombre del producto *',
                hintText: 'Ej: Monitor LED 24"',
              ),
              validator: (v) {
                if (v == null || v.trim().length < 2) {
                  return 'Mínimo 2 caracteres.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descCtrl,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
                hintText: 'Características breves del producto',
              ),
            ),
            const SizedBox(height: 14),
            TouchSelectorField<int>(
              label: 'Categoría *',
              placeholder: 'Seleccionar categoría...',
              options: catOptions,
              selectedValue: _categoriaId,
              errorText: _catError,
              onChanged: (val) => setState(() {
                _categoriaId = val;
                _catError = null;
              }),
            ),
            const SizedBox(height: 14),
            TouchSelectorField<int>(
              label: 'Proveedor *',
              placeholder: 'Seleccionar proveedor...',
              options: provOptions,
              selectedValue: _proveedorId,
              errorText: _provError,
              onChanged: (val) => setState(() {
                _proveedorId = val;
                _provError = null;
              }),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _precioCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Precio (ARS) *',
                hintText: '0.00',
                prefixText: '\$ ',
              ),
              validator: (v) {
                final parsed = double.tryParse(
                  (v ?? '').trim().replaceAll(',', '.'),
                );
                if (parsed == null || parsed < 0) {
                  return 'Ingresá un precio válido (>= 0).';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Stock actual *',
                    ),
                    validator: (v) {
                      final parsed = int.tryParse((v ?? '').trim());
                      if (parsed == null || parsed < 0) {
                        return 'Entero >= 0';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _stockMinCtrl,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: 'Stock mínimo *',
                    ),
                    validator: (v) {
                      final parsed = int.tryParse((v ?? '').trim());
                      if (parsed == null || parsed < 0) {
                        return 'Entero >= 0';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
