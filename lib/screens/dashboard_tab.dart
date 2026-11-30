import 'package:flutter/material.dart';

import '../core/theme/stockflow_theme.dart';
import '../core/utils/formatters.dart';
import '../state/app_controller.dart';
import '../widgets/stockflow_widgets.dart';

class DashboardTab extends StatelessWidget {
  const DashboardTab({
    super.key,
    required this.controller,
    required this.onLoginTap,
    required this.onGoToProductos,
    required this.onGoToMovimientos,
  });

  final AppController controller;
  final VoidCallback onLoginTap;
  final VoidCallback onGoToProductos;
  final VoidCallback onGoToMovimientos;

  @override
  Widget build(BuildContext context) {
    final resumen = controller.resumen;
    final lowStock = controller.lowStockProductos;
    final recentMovs = controller.recentMovimientos;

    return RefreshIndicator(
      color: StockFlowColors.primary,
      onRefresh: () async {
        try {
          await controller.loadDashboard();
        } catch (e) {
          if (context.mounted) StockFlowToast.showError(context, e);
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          if (!controller.isAuthenticated)
            GuestReadOnlyBanner(onLoginTap: onLoginTap),

          if (controller.loadingDashboard && resumen.totalProductos == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            // KPI principal destacado: Valor del inventario
            StockFlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'VALOR DEL INVENTARIO',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: StockFlowColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    Formatters.currencyArs(resumen.valorInventario),
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: StockFlowColors.textMain,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Valuación total actual del stock',
                    style: TextStyle(
                      fontSize: 13,
                      color: StockFlowColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Grilla táctil 2 columnas para métricas clave
            Row(
              children: [
                Expanded(
                  child: _KpiTile(
                    label: 'PRODUCTOS',
                    value: '${resumen.totalProductos}',
                    subtitle: '${resumen.unidadesEnStock} u. en stock',
                    onTap: onGoToProductos,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KpiTile(
                    label: 'STOCK BAJO',
                    value: '${resumen.productosStockBajo}',
                    subtitle: 'En o bajo mínimo',
                    accentColor: StockFlowColors.warning,
                    valueColor: resumen.productosStockBajo > 0
                        ? StockFlowColors.warning
                        : StockFlowColors.textMain,
                    onTap: onGoToProductos,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            StockFlowCard(
              onTap: onGoToMovimientos,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CATÁLOGO Y MOVIMIENTOS',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: StockFlowColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${resumen.totalCategorias} categorías · ${resumen.totalProveedores} proveedores',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: StockFlowColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${resumen.totalMovimientos} movimientos registrados',
                          style: const TextStyle(
                            fontSize: 13,
                            color: StockFlowColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: StockFlowColors.textMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Panel 1: Alertas de stock bajo
            _SectionHeader(
              title: 'Productos con stock bajo',
              actionLabel: 'Ver todos',
              onAction: onGoToProductos,
            ),
            const SizedBox(height: 8),
            if (lowStock.isEmpty)
              const EmptyStateCard(
                icon: Icons.check_circle_outline_rounded,
                title: 'Sin alertas de stock bajo',
                subtitle: 'Todos los productos están por encima de su stock mínimo.',
              )
            else
              StockFlowCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (int i = 0; i < lowStock.take(5).length; i++) ...[
                      if (i > 0) const Divider(),
                      _LowStockRow(
                        codigo: lowStock[i].codigo,
                        nombre: lowStock[i].nombre,
                        stock: lowStock[i].stock,
                        stockMinimo: lowStock[i].stockMinimo,
                        onTap: onGoToProductos,
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 20),

            // Panel 2: Últimos movimientos
            _SectionHeader(
              title: 'Últimos movimientos',
              actionLabel: 'Ver todos',
              onAction: onGoToMovimientos,
            ),
            const SizedBox(height: 8),
            if (recentMovs.isEmpty)
              const EmptyStateCard(
                icon: Icons.swap_horiz_rounded,
                title: 'No hay movimientos registrados',
                subtitle: 'Registrá entradas, salidas o ajustes desde la pestaña Movimientos.',
              )
            else
              StockFlowCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (int i = 0; i < recentMovs.take(5).length; i++) ...[
                      if (i > 0) const Divider(),
                      InkWell(
                        onTap: onGoToMovimientos,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      recentMovs[i].productoNombre,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                        color: StockFlowColors.textMain,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      recentMovs[i].motivo,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: StockFlowColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  StatusBadge.tipoMovimiento(
                                    recentMovs[i].tipo,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Cant.: ${recentMovs[i].cantidad}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: StockFlowColors.textMain,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.subtitle,
    this.accentColor,
    this.valueColor,
    this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color? accentColor;
  final Color? valueColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return StockFlowCard(
      leftAccentColor: accentColor,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: StockFlowColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: valueColor ?? StockFlowColors.textMain,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: StockFlowColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: StockFlowColors.textMain,
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

class _LowStockRow extends StatelessWidget {
  const _LowStockRow({
    required this.codigo,
    required this.nombre,
    required this.stock,
    required this.stockMinimo,
    required this.onTap,
  });

  final String codigo;
  final String nombre;
  final int stock;
  final int stockMinimo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CodeTag(codigo),
                  const SizedBox(height: 6),
                  Text(
                    nombre,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: StockFlowColors.textMain,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusBadge(
                  label: 'Stock: $stock',
                  tone: BadgeTone.danger,
                ),
                const SizedBox(height: 4),
                Text(
                  'Mín.: $stockMinimo',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: StockFlowColors.textMuted,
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
