import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/stockflow_theme.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_controller.dart';
import '../widgets/stockflow_widgets.dart';
import '../widgets/touch_pickers.dart';

enum CatalogoMode { categorias, proveedores }

class CatalogoTab extends StatefulWidget {
  const CatalogoTab({
    super.key,
    required this.controller,
    required this.mode,
    required this.onModeChanged,
    required this.ensureSession,
    required this.onLoginTap,
  });

  final AppController controller;
  final CatalogoMode mode;
  final ValueChanged<CatalogoMode> onModeChanged;
  final Future<bool> Function() ensureSession;
  final VoidCallback onLoginTap;

  @override
  State<CatalogoTab> createState() => _CatalogoTabState();
}

class _CatalogoTabState extends State<CatalogoTab> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void didUpdateWidget(covariant CatalogoTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _searchCtrl.clear();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCurrent() async {
    try {
      final q = _searchCtrl.text.trim();
      if (widget.mode == CatalogoMode.categorias) {
        await widget.controller.loadCategorias(search: q);
      } else {
        await widget.controller.loadProveedores(search: q);
      }
    } catch (e) {
      if (mounted) StockFlowToast.showError(context, e);
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), _loadCurrent);
  }

  Future<void> _editCategoria(Categoria item) async {
    if (!await widget.ensureSession()) return;
    if (!mounted) return;
    await showCategoriaFormSheet(context, widget.controller, existing: item);
  }

  Future<void> _deleteCategoria(Categoria item) async {
    if (!await widget.ensureSession()) return;
    if (!mounted) return;
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Eliminar categoría',
      message: '¿Seguro que deseás eliminar la categoría "${item.nombre}"?',
    );
    if (!confirmed) return;

    try {
      await widget.controller.removeCategoria(item.id);
      if (mounted) {
        StockFlowToast.show(
          context,
          'Categoría eliminada.',
          tone: ToastTone.success,
        );
      }
    } catch (e) {
      if (mounted) StockFlowToast.showError(context, e);
    }
  }

  Future<void> _editProveedor(Proveedor item) async {
    if (!await widget.ensureSession()) return;
    if (!mounted) return;
    await showProveedorFormSheet(context, widget.controller, existing: item);
  }

  Future<void> _deleteProveedor(Proveedor item) async {
    if (!await widget.ensureSession()) return;
    if (!mounted) return;
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Eliminar proveedor',
      message: '¿Seguro que deseás eliminar al proveedor "${item.nombre}"?',
    );
    if (!confirmed) return;

    try {
      await widget.controller.removeProveedor(item.id);
      if (mounted) {
        StockFlowToast.show(
          context,
          'Proveedor eliminado.',
          tone: ToastTone.success,
        );
      }
    } catch (e) {
      if (mounted) StockFlowToast.showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCategorias = widget.mode == CatalogoMode.categorias;
    final categorias = widget.controller.categorias;
    final proveedores = widget.controller.proveedores;

    return RefreshIndicator(
      color: StockFlowColors.primary,
      onRefresh: _loadCurrent,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          if (!widget.controller.isAuthenticated)
            GuestReadOnlyBanner(onLoginTap: widget.onLoginTap),

          // Selector segmentado táctil grande (Categorías / Proveedores)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: StockFlowColors.bgCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: StockFlowColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SegmentButton(
                    label: 'Categorías',
                    icon: Icons.category_outlined,
                    selected: isCategorias,
                    onTap: () => widget.onModeChanged(CatalogoMode.categorias),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _SegmentButton(
                    label: 'Proveedores',
                    icon: Icons.local_shipping_outlined,
                    selected: !isCategorias,
                    onTap: () => widget.onModeChanged(CatalogoMode.proveedores),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _loadCurrent(),
            decoration: InputDecoration(
              hintText: isCategorias
                  ? 'Buscar categoría...'
                  : 'Buscar por nombre, CUIT o email...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                        _loadCurrent();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 14),

          if (isCategorias) ...[
            if (widget.controller.loadingCategorias && categorias.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (categorias.isEmpty)
              const EmptyStateCard(
                icon: Icons.category_outlined,
                title: 'No se encontraron categorías',
                subtitle: 'Tocá "+ Categoría" para agregar una clasificación.',
              )
            else
              for (final c in categorias) ...[
                StockFlowCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CodeTag('#${c.id}'),
                          const Spacer(),
                          StatusBadge(
                            label: '${c.totalProductos} prod.',
                            tone: BadgeTone.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        c.nombre,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: StockFlowColors.textMain,
                        ),
                      ),
                      if (c.descripcion != null &&
                          c.descripcion!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          c.descripcion!,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: StockFlowColors.textMuted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TouchCardActions(
                        onEdit: () => _editCategoria(c),
                        onDelete: () => _deleteCategoria(c),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ] else ...[
            if (widget.controller.loadingProveedores && proveedores.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (proveedores.isEmpty)
              const EmptyStateCard(
                icon: Icons.local_shipping_outlined,
                title: 'No se encontraron proveedores',
                subtitle: 'Tocá "+ Proveedor" para cargar un nuevo proveedor.',
              )
            else
              for (final pr in proveedores) ...[
                StockFlowCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CodeTag(pr.cuit),
                          const Spacer(),
                          StatusBadge(
                            label: '${pr.totalProductos} prod.',
                            tone: BadgeTone.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        pr.nombre,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: StockFlowColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _InfoLine(
                        icon: Icons.mail_outline_rounded,
                        text: pr.email,
                      ),
                      if (pr.telefono != null &&
                          pr.telefono!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        _InfoLine(
                          icon: Icons.phone_outlined,
                          text: pr.telefono!,
                        ),
                      ],
                      if (pr.direccion != null &&
                          pr.direccion!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        _InfoLine(
                          icon: Icons.location_on_outlined,
                          text: pr.direccion!,
                        ),
                      ],
                      const SizedBox(height: 12),
                      TouchCardActions(
                        onEdit: () => _editProveedor(pr),
                        onDelete: () => _deleteProveedor(pr),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: selected ? StockFlowColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : StockFlowColors.textMuted,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : StockFlowColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: StockFlowColors.textMuted),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13.5,
              color: StockFlowColors.codeText,
            ),
          ),
        ),
      ],
    );
  }
}

/// Formulario táctil para Categoría.
Future<void> showCategoriaFormSheet(
  BuildContext context,
  AppController controller, {
  Categoria? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CategoriaFormSheet(
      controller: controller,
      existing: existing,
    ),
  );
}

class _CategoriaFormSheet extends StatefulWidget {
  const _CategoriaFormSheet({
    required this.controller,
    this.existing,
  });

  final AppController controller;
  final Categoria? existing;

  @override
  State<_CategoriaFormSheet> createState() => _CategoriaFormSheetState();
}

class _CategoriaFormSheetState extends State<_CategoriaFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _descCtrl;

  bool _submitting = false;
  String? _errorMessage;
  List<String> _errorList = const [];

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nombreCtrl = TextEditingController(text: widget.existing?.nombre ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.descripcion ?? '');
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _submitting = true;
      _errorMessage = null;
      _errorList = const [];
    });

    try {
      await widget.controller.saveCategoria(
        id: widget.existing?.id,
        nombre: _nombreCtrl.text,
        descripcion: _descCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      StockFlowToast.show(
        context,
        _isEdit ? 'Categoría actualizada.' : 'Categoría creada.',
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
    return MobileFormSheetScaffold(
      title: _isEdit ? 'Editar Categoría' : 'Nueva Categoría',
      submitLabel: _isEdit ? 'Guardar cambios' : 'Crear categoría',
      isSubmitting: _submitting,
      onSubmit: _submit,
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            if (_errorMessage != null)
              FormErrorBanner(message: _errorMessage!, errors: _errorList),
            TextFormField(
              controller: _nombreCtrl,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nombre *',
                hintText: 'Ej: Electrónica',
              ),
              validator: (v) {
                if (v == null || v.trim().length < 2) {
                  return 'Ingresá al menos 2 caracteres.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
                hintText: 'Detalle de los artículos de esta categoría',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Formulario táctil para Proveedor.
Future<void> showProveedorFormSheet(
  BuildContext context,
  AppController controller, {
  Proveedor? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ProveedorFormSheet(
      controller: controller,
      existing: existing,
    ),
  );
}

class _ProveedorFormSheet extends StatefulWidget {
  const _ProveedorFormSheet({
    required this.controller,
    this.existing,
  });

  final AppController controller;
  final Proveedor? existing;

  @override
  State<_ProveedorFormSheet> createState() => _ProveedorFormSheetState();
}

class _ProveedorFormSheetState extends State<_ProveedorFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _cuitCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _telCtrl;
  late final TextEditingController _dirCtrl;

  bool _submitting = false;
  String? _errorMessage;
  List<String> _errorList = const [];

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _nombreCtrl = TextEditingController(text: item?.nombre ?? '');
    _cuitCtrl = TextEditingController(text: item?.cuit ?? '');
    _emailCtrl = TextEditingController(text: item?.email ?? '');
    _telCtrl = TextEditingController(text: item?.telefono ?? '');
    _dirCtrl = TextEditingController(text: item?.direccion ?? '');
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _cuitCtrl.dispose();
    _emailCtrl.dispose();
    _telCtrl.dispose();
    _dirCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _submitting = true;
      _errorMessage = null;
      _errorList = const [];
    });

    try {
      await widget.controller.saveProveedor(
        id: widget.existing?.id,
        nombre: _nombreCtrl.text,
        cuit: _cuitCtrl.text,
        email: _emailCtrl.text,
        telefono: _telCtrl.text,
        direccion: _dirCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      StockFlowToast.show(
        context,
        _isEdit ? 'Proveedor actualizado.' : 'Proveedor creado.',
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
    return MobileFormSheetScaffold(
      title: _isEdit ? 'Editar Proveedor' : 'Nuevo Proveedor',
      submitLabel: _isEdit ? 'Guardar cambios' : 'Crear proveedor',
      isSubmitting: _submitting,
      onSubmit: _submit,
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            if (_errorMessage != null)
              FormErrorBanner(message: _errorMessage!, errors: _errorList),
            TextFormField(
              controller: _nombreCtrl,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Razón social / Nombre *',
                hintText: 'Ej: TecnoSur S.A.',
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
              controller: _cuitCtrl,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'CUIT *',
                hintText: '30-71234567-8',
              ),
              validator: (v) {
                if (v == null || v.trim().length < 6) {
                  return 'Ingresá un CUIT válido (mín. 6 caracteres).';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email *',
                hintText: 'ventas@proveedor.com',
              ),
              validator: (v) {
                final text = v?.trim() ?? '';
                if (text.isEmpty || !text.contains('@')) {
                  return 'Ingresá un correo válido.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _telCtrl,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Teléfono (opcional)',
                hintText: '+54 11 4555-1020',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _dirCtrl,
              keyboardType: TextInputType.streetAddress,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Dirección (opcional)',
                hintText: 'Av. Corrientes 1450, CABA',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
