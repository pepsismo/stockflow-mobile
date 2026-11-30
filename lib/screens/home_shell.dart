import 'package:flutter/material.dart';

import '../core/theme/stockflow_theme.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import '../widgets/stockflow_widgets.dart';
import 'auth_sheet.dart';
import 'catalogo_tab.dart';
import 'dashboard_tab.dart';
import 'movimientos_tab.dart';
import 'productos_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  CatalogoMode _catalogoMode = CatalogoMode.categorias;

  AppController get _ctrl => widget.controller;

  String get _pageTitle {
    switch (_tabIndex) {
      case 0:
        return 'Resumen General';
      case 1:
        return 'Productos';
      case 2:
        return 'Movimientos';
      case 3:
        return _catalogoMode == CatalogoMode.categorias
            ? 'Categorías'
            : 'Proveedores';
      default:
        return 'StockFlow';
    }
  }

  String get _pageSubtitle {
    switch (_tabIndex) {
      case 0:
        return 'Estado del inventario en tiempo real';
      case 1:
        return 'Alta, edición y alertas de stock';
      case 2:
        return 'Entradas, salidas y ajustes';
      case 3:
        return _catalogoMode == CatalogoMode.categorias
            ? 'Clasificación de artículos'
            : 'Directorio de proveedores';
      default:
        return '';
    }
  }

  Future<void> _selectTab(int index, {CatalogoMode? catalogoMode}) async {
    setState(() {
      _tabIndex = index;
      if (catalogoMode != null) _catalogoMode = catalogoMode;
    });

    try {
      if (index == 0) {
        await _ctrl.loadDashboard();
      } else if (index == 1) {
        await Future.wait([
          _ctrl.loadCatalogRefs(),
          _ctrl.loadProductos(),
        ]);
      } else if (index == 2) {
        await Future.wait([
          if (_ctrl.productos.isEmpty) _ctrl.loadProductos(),
          _ctrl.loadMovimientos(),
        ]);
      } else if (index == 3) {
        if (_catalogoMode == CatalogoMode.categorias) {
          await _ctrl.loadCategorias();
        } else {
          await _ctrl.loadProveedores();
        }
      }
    } catch (e) {
      if (mounted) StockFlowToast.showError(context, e);
    }
  }

  Future<bool> _ensureSession() async {
    if (_ctrl.isAuthenticated) return true;
    StockFlowToast.show(
      context,
      'Debés iniciar sesión para crear, modificar o eliminar registros.',
      tone: ToastTone.error,
    );
    return showAuthSheet(context, _ctrl);
  }

  Future<void> _openCreateForCurrentTab() async {
    if (!await _ensureSession()) return;
    if (!mounted) return;

    if (_tabIndex == 1) {
      await showProductoFormSheet(context, _ctrl);
    } else if (_tabIndex == 2) {
      await showMovimientoFormSheet(context, _ctrl);
    } else if (_tabIndex == 3) {
      if (_catalogoMode == CatalogoMode.categorias) {
        await showCategoriaFormSheet(context, _ctrl);
      } else {
        await showProveedorFormSheet(context, _ctrl);
      }
    }
  }

  Future<void> _openQuickMovimiento(Producto producto) async {
    if (!await _ensureSession()) return;
    if (!mounted) return;
    await showMovimientoFormSheet(
      context,
      _ctrl,
      preselectedProducto: producto,
    );
  }

  Future<void> _handleLogout() async {
    await _ctrl.logout();
    if (!mounted) return;
    StockFlowToast.show(context, 'Sesión cerrada correctamente.');
  }

  Widget? _buildFab() {
    if (_tabIndex == 0) return null;

    final String label;
    if (_tabIndex == 1) {
      label = 'Producto';
    } else if (_tabIndex == 2) {
      label = 'Movimiento';
    } else {
      label = _catalogoMode == CatalogoMode.categorias
          ? 'Categoría'
          : 'Proveedor';
    }

    return FloatingActionButton.extended(
      onPressed: _openCreateForCurrentTab,
      icon: const Icon(Icons.add_rounded),
      label: Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_pageTitle),
                Text(
                  _pageSubtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: StockFlowColors.textMuted,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _ctrl.isAuthenticated
                    ? InkWell(
                        onTap: () => _showSessionQuickMenu(context),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: StockFlowColors.primarySoft,
                            border: Border.all(
                              color: StockFlowColors.primarySoftBorder,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: StockFlowColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 96),
                                child: Text(
                                  _ctrl.user?.nombre.split(' ').first ?? 'User',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: StockFlowColors.primaryDeep,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : TextButton(
                        onPressed: () => showAuthSheet(context, _ctrl),
                        child: const Text('Ingresar'),
                      ),
              ),
            ],
          ),
          drawer: _StockFlowDrawer(
            controller: _ctrl,
            activeTab: _tabIndex,
            catalogoMode: _catalogoMode,
            onNavigate: (tab, mode) {
              Navigator.of(context).pop();
              _selectTab(tab, catalogoMode: mode);
            },
            onLogin: () {
              Navigator.of(context).pop();
              showAuthSheet(context, _ctrl);
            },
            onRegister: () {
              Navigator.of(context).pop();
              showAuthSheet(context, _ctrl, startWithRegister: true);
            },
            onLogout: () {
              Navigator.of(context).pop();
              _handleLogout();
            },
            onServerConfig: () {
              Navigator.of(context).pop();
              showServerConfigSheet(context, _ctrl);
            },
          ),
          body: IndexedStack(
            index: _tabIndex,
            children: [
              DashboardTab(
                controller: _ctrl,
                onLoginTap: () => showAuthSheet(context, _ctrl),
                onGoToProductos: () => _selectTab(1),
                onGoToMovimientos: () => _selectTab(2),
              ),
              ProductosTab(
                controller: _ctrl,
                ensureSession: _ensureSession,
                onLoginTap: () => showAuthSheet(context, _ctrl),
                onQuickMovimiento: _openQuickMovimiento,
              ),
              MovimientosTab(
                controller: _ctrl,
                ensureSession: _ensureSession,
                onLoginTap: () => showAuthSheet(context, _ctrl),
              ),
              CatalogoTab(
                controller: _ctrl,
                mode: _catalogoMode,
                onModeChanged: (mode) => _selectTab(3, catalogoMode: mode),
                ensureSession: _ensureSession,
                onLoginTap: () => showAuthSheet(context, _ctrl),
              ),
            ],
          ),
          floatingActionButton: _buildFab(),
          bottomNavigationBar: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: StockFlowColors.border),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (idx) => _selectTab(idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: 'Resumen',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2_rounded),
                  label: 'Productos',
                ),
                NavigationDestination(
                  icon: Icon(Icons.swap_horiz_rounded),
                  selectedIcon: Icon(Icons.swap_horizontal_circle_rounded),
                  label: 'Movimientos',
                ),
                NavigationDestination(
                  icon: Icon(Icons.folder_copy_outlined),
                  selectedIcon: Icon(Icons.folder_copy_rounded),
                  label: 'Catálogo',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSessionQuickMenu(BuildContext context) {
    final user = _ctrl.user;
    if (user == null) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: StockFlowColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: StockFlowColors.inputBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const BrandLogo(size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.nombre,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: StockFlowColors.textMain,
                          ),
                        ),
                        Text(
                          user.email,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: StockFlowColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(label: user.rol, tone: BadgeTone.info),
                ],
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  showServerConfigSheet(context, _ctrl);
                },
                icon: const Icon(Icons.dns_outlined),
                label: const Text('Configurar servidor API'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _handleLogout();
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Cerrar sesión'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: StockFlowColors.dangerSoft,
                  foregroundColor: StockFlowColors.danger,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Menú hamburguesa oscuro (`#0F172A`) que conserva la identidad visual exacta del sidebar web.
class _StockFlowDrawer extends StatelessWidget {
  const _StockFlowDrawer({
    required this.controller,
    required this.activeTab,
    required this.catalogoMode,
    required this.onNavigate,
    required this.onLogin,
    required this.onRegister,
    required this.onLogout,
    required this.onServerConfig,
  });

  final AppController controller;
  final int activeTab;
  final CatalogoMode catalogoMode;
  final void Function(int tab, CatalogoMode? mode) onNavigate;
  final VoidCallback onLogin;
  final VoidCallback onRegister;
  final VoidCallback onLogout;
  final VoidCallback onServerConfig;

  @override
  Widget build(BuildContext context) {
    final online = controller.apiOnline;
    final dotColor = online == null
        ? StockFlowColors.textSidebarMuted
        : online
            ? StockFlowColors.successDot
            : StockFlowColors.dangerDot;

    return Drawer(
      backgroundColor: StockFlowColors.bgSidebar,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Brand header igual al sidebar web
              const Row(
                children: [
                  BrandLogo(size: 42),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'StockFlow',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Inventario & API REST',
                        style: TextStyle(
                          color: StockFlowColors.textSidebarMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(color: Color.fromRGBO(255, 255, 255, 0.1)),
              const SizedBox(height: 12),

              // Accesos directos táctiles
              _DrawerNavItem(
                icon: Icons.dashboard_rounded,
                label: 'Resumen',
                active: activeTab == 0,
                onTap: () => onNavigate(0, null),
              ),
              _DrawerNavItem(
                icon: Icons.inventory_2_rounded,
                label: 'Productos',
                active: activeTab == 1,
                onTap: () => onNavigate(1, null),
              ),
              _DrawerNavItem(
                icon: Icons.category_rounded,
                label: 'Categorías',
                active: activeTab == 3 &&
                    catalogoMode == CatalogoMode.categorias,
                onTap: () => onNavigate(3, CatalogoMode.categorias),
              ),
              _DrawerNavItem(
                icon: Icons.local_shipping_rounded,
                label: 'Proveedores',
                active: activeTab == 3 &&
                    catalogoMode == CatalogoMode.proveedores,
                onTap: () => onNavigate(3, CatalogoMode.proveedores),
              ),
              _DrawerNavItem(
                icon: Icons.swap_horiz_rounded,
                label: 'Movimientos',
                active: activeTab == 2,
                onTap: () => onNavigate(2, null),
              ),

              const Spacer(),

              // Bloque de sesión
              if (controller.isAuthenticated) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: StockFlowColors.bgSidebarHover,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.user?.nombre ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${controller.user?.email ?? ''} · ${controller.user?.rol ?? ''}',
                        style: const TextStyle(
                          color: StockFlowColors.textSidebarMuted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: OutlinedButton(
                          onPressed: onLogout,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: Colors.transparent,
                            side: const BorderSide(
                              color: Color.fromRGBO(255, 255, 255, 0.25),
                            ),
                            minimumSize: const Size(double.infinity, 40),
                          ),
                          child: const Text('Cerrar sesión'),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                ElevatedButton(
                  onPressed: onLogin,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 46),
                  ),
                  child: const Text('Iniciar sesión'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: onRegister,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.transparent,
                    side: const BorderSide(
                      color: Color.fromRGBO(255, 255, 255, 0.25),
                    ),
                    minimumSize: const Size(double.infinity, 46),
                  ),
                  child: const Text('Crear cuenta'),
                ),
              ],

              const SizedBox(height: 14),
              const Divider(color: Color.fromRGBO(255, 255, 255, 0.1)),
              const SizedBox(height: 12),

              // Estado de la API + configuración de URL
              InkWell(
                onTap: onServerConfig,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              controller.apiStatusText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              controller.apiBaseUrl,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: StockFlowColors.textSidebarMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.settings_outlined,
                        color: StockFlowColors.textSidebarMuted,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerNavItem extends StatelessWidget {
  const _DrawerNavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: active ? StockFlowColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: active ? Colors.white : StockFlowColors.textSidebar,
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    color: active ? Colors.white : StockFlowColors.textSidebar,
                    fontSize: 15,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
