import 'package:flutter/material.dart';

import '../core/theme/stockflow_theme.dart';
import '../core/utils/formatters.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_controller.dart';
import '../widgets/stockflow_widgets.dart';
import '../widgets/touch_pickers.dart';

class MovimientosTab extends StatefulWidget {
  const MovimientosTab({
    super.key,
    required this.controller,
    required this.ensureSession,
    required this.onLoginTap,
  });

  final AppController controller;
  final Future<bool> Function() ensureSession;
  final VoidCallback onLoginTap;

  @override
  State<MovimientosTab> createState() => _MovimientosTabState();
}

class _MovimientosTabState extends State<MovimientosTab> {
  String _tipoFilter = '';

  Future<void> _load() async {
    try {
      await widget.controller.loadMovimientos(tipo: _tipoFilter);
    } catch (e) {
      if (mounted) StockFlowToast.showError(context, e);
    }
  }

  Future<void> _editMovimiento(Movimiento item) async {
    if (!await widget.ensureSession()) return;
    if (!mounted) return;
    await showMovimientoFormSheet(context, widget.controller, existing: item);
  }

  Future<void> _deleteMovimiento(Movimiento item) async {
    if (!await widget.ensureSession()) return;
    if (!mounted) return;
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Eliminar movimiento',
      message:
          '¿Seguro que deseás eliminar este movimiento (${item.tipo} x${item.cantidad})? Se revertirá el stock asociado.',
    );
    if (!confirmed) return;

    try {
      await widget.controller.removeMovimiento(item.id);
      if (mounted) {
        StockFlowToast.show(
          context,
          'Movimiento eliminado.',
          tone: ToastTone.success,
        );
      }
    } catch (e) {
      if (mounted) StockFlowToast.showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final movs = widget.controller.movimientos;

    return RefreshIndicator(
      color: StockFlowColors.primary,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          if (!widget.controller.isAuthenticated)
            GuestReadOnlyBanner(onLoginTap: widget.onLoginTap),

          // Filtros táctiles por tipo
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final entry in const [
                  ('', 'Todos'),
                  ('ENTRADA', 'Entradas'),
                  ('SALIDA', 'Salidas'),
                  ('AJUSTE', 'Ajustes'),
                ]) ...[
                  ChoiceChip(
                    label: Text(entry.$2),
                    selected: _tipoFilter == entry.$1,
                    selectedColor: StockFlowColors.primarySoft,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _tipoFilter == entry.$1
                          ? StockFlowColors.primaryDeep
                          : StockFlowColors.textMain,
                    ),
                    onSelected: (_) {
                      setState(() => _tipoFilter = entry.$1);
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (widget.controller.loadingMovimientos && movs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (movs.isEmpty)
            const EmptyStateCard(
              icon: Icons.swap_horiz_rounded,
              title: 'No hay movimientos registrados',
              subtitle: 'Tocá el botón inferior para registrar una entrada, salida o ajuste.',
            )
          else
            for (final m in movs) ...[
              _MovimientoCard(
                movimiento: m,
                onEdit: () => _editMovimiento(m),
                onDelete: () => _deleteMovimiento(m),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _MovimientoCard extends StatelessWidget {
  const _MovimientoCard({
    required this.movimiento,
    required this.onEdit,
    required this.onDelete,
  });

  final Movimiento movimiento;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final prefix = movimiento.tipo == 'ENTRADA'
        ? '+'
        : movimiento.tipo == 'SALIDA'
            ? '-'
            : '=';

    return StockFlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge.tipoMovimiento(movimiento.tipo),
              const SizedBox(width: 8),
              CodeTag(movimiento.productoCodigo),
              const Spacer(),
              Text(
                '$prefix${movimiento.cantidad}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: movimiento.tipo == 'SALIDA'
                      ? StockFlowColors.danger
                      : movimiento.tipo == 'ENTRADA'
                          ? StockFlowColors.success
                          : StockFlowColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            movimiento.productoNombre,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: StockFlowColors.textMain,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            movimiento.motivo,
            style: const TextStyle(
              fontSize: 14,
              color: StockFlowColors.codeText,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 14,
                color: StockFlowColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                Formatters.shortDateTime(movimiento.fecha),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: StockFlowColors.textMuted,
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.person_outline_rounded,
                size: 14,
                color: StockFlowColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  movimiento.usuarioNombre ?? 'Sistema',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: StockFlowColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TouchCardActions(onEdit: onEdit, onDelete: onDelete),
        ],
      ),
    );
  }
}

/// Hoja de formulario táctil para registrar o editar un movimiento de inventario.
Future<void> showMovimientoFormSheet(
  BuildContext context,
  AppController controller, {
  Movimiento? existing,
  Producto? preselectedProducto,
}) async {
  if (controller.productos.isEmpty) {
    try {
      await controller.loadProductos(
        search: '',
        clearCategoria: true,
        onlyLowStock: false,
      );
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
    builder: (ctx) => _MovimientoFormSheet(
      controller: controller,
      existing: existing,
      preselectedProducto: preselectedProducto,
    ),
  );
}

class _MovimientoFormSheet extends StatefulWidget {
  const _MovimientoFormSheet({
    required this.controller,
    this.existing,
    this.preselectedProducto,
  });

  final AppController controller;
  final Movimiento? existing;
  final Producto? preselectedProducto;

  @override
  State<_MovimientoFormSheet> createState() => _MovimientoFormSheetState();
}

class _MovimientoFormSheetState extends State<_MovimientoFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cantidadCtrl;
  late final TextEditingController _motivoCtrl;

  int? _productoId;
  String _tipo = 'ENTRADA';
  String? _prodError;

  bool _submitting = false;
  String? _errorMessage;
  List<String> _errorList = const [];

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _productoId = item?.productoId ?? widget.preselectedProducto?.id;
    _tipo = item?.tipo ?? 'ENTRADA';
    _cantidadCtrl = TextEditingController(text: '${item?.cantidad ?? 1}');
    _motivoCtrl = TextEditingController(text: item?.motivo ?? '');
  }

  @override
  void dispose() {
    _cantidadCtrl.dispose();
    _motivoCtrl.dispose();
    super.dispose();
  }

  void _stepCantidad(int delta) {
    final current = int.tryParse(_cantidadCtrl.text.trim()) ?? 1;
    final next = (current + delta).clamp(1, 999999);
    _cantidadCtrl.text = '$next';
  }

  Future<void> _submit() async {
    final validFields = _formKey.currentState?.validate() ?? false;
    setState(() {
      _prodError = _productoId == null ? 'Seleccioná un producto.' : null;
    });
    if (!validFields || _productoId == null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _errorMessage = null;
      _errorList = const [];
    });

    try {
      await widget.controller.saveMovimiento(
        id: widget.existing?.id,
        productoId: _productoId!,
        tipo: _tipo,
        cantidad: int.parse(_cantidadCtrl.text.trim()),
        motivo: _motivoCtrl.text,
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      StockFlowToast.show(
        context,
        _isEdit
            ? 'Movimiento actualizado y stock recalculado.'
            : 'Movimiento registrado y stock actualizado.',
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
    final prodOptions = widget.controller.productos
        .map(
          (p) => PickerOption<int>(
            value: p.id,
            title: p.nombre,
            subtitle: '${p.codigo} · Stock actual: ${p.stock}',
          ),
        )
        .toList();

    return MobileFormSheetScaffold(
      title: _isEdit ? 'Editar Movimiento' : 'Registrar Movimiento',
      subtitle: 'Actualiza automáticamente el stock del producto',
      submitLabel: _isEdit ? 'Guardar cambios' : 'Registrar movimiento',
      isSubmitting: _submitting,
      onSubmit: _submit,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMessage != null)
              FormErrorBanner(message: _errorMessage!, errors: _errorList),
            TouchSelectorField<int>(
              label: 'Producto *',
              placeholder: 'Seleccionar producto...',
              options: prodOptions,
              selectedValue: _productoId,
              errorText: _prodError,
              onChanged: (val) => setState(() {
                _productoId = val;
                _prodError = null;
              }),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tipo de movimiento *',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: StockFlowColors.codeText,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _TipoOptionCard(
                    label: 'ENTRADA',
                    hint: 'Suma stock',
                    selected: _tipo == 'ENTRADA',
                    selectedBg: StockFlowColors.successSoft,
                    selectedFg: StockFlowColors.successText,
                    selectedBorder: StockFlowColors.success,
                    onTap: () => setState(() => _tipo = 'ENTRADA'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TipoOptionCard(
                    label: 'SALIDA',
                    hint: 'Resta stock',
                    selected: _tipo == 'SALIDA',
                    selectedBg: StockFlowColors.dangerSoft,
                    selectedFg: StockFlowColors.dangerText,
                    selectedBorder: StockFlowColors.danger,
                    onTap: () => setState(() => _tipo = 'SALIDA'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TipoOptionCard(
                    label: 'AJUSTE',
                    hint: 'Fija stock',
                    selected: _tipo == 'AJUSTE',
                    selectedBg: StockFlowColors.infoSoft,
                    selectedFg: StockFlowColors.infoText,
                    selectedBorder: StockFlowColors.primary,
                    onTap: () => setState(() => _tipo = 'AJUSTE'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 54,
                  height: 54,
                  child: OutlinedButton(
                    onPressed: () => _stepCantidad(-1),
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                    child: const Icon(Icons.remove_rounded),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _cantidadCtrl,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    textInputAction: TextInputAction.next,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Cantidad *',
                    ),
                    validator: (v) {
                      final parsed = int.tryParse((v ?? '').trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Entero > 0';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 54,
                  height: 54,
                  child: OutlinedButton(
                    onPressed: () => _stepCantidad(1),
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                    child: const Icon(Icons.add_rounded),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _motivoCtrl,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Motivo *',
                hintText: 'Ej: Compra a proveedor / Despacho cliente',
              ),
              validator: (v) {
                if (v == null || v.trim().length < 3) {
                  return 'Ingresá un motivo (mín. 3 caracteres).';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TipoOptionCard extends StatelessWidget {
  const _TipoOptionCard({
    required this.label,
    required this.hint,
    required this.selected,
    required this.selectedBg,
    required this.selectedFg,
    required this.selectedBorder,
    required this.onTap,
  });

  final String label;
  final String hint;
  final bool selected;
  final Color selectedBg;
  final Color selectedFg;
  final Color selectedBorder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? selectedBg : StockFlowColors.bgPage,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? selectedBorder : StockFlowColors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: selected ? selectedFg : StockFlowColors.textMain,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              hint,
              style: TextStyle(
                fontSize: 11,
                color: selected ? selectedFg : StockFlowColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
