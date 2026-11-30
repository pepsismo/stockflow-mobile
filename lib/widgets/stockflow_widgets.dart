import 'package:flutter/material.dart';

import '../core/theme/stockflow_theme.dart';
import '../services/api_client.dart';

enum BadgeTone { ok, warn, danger, info }

enum ToastTone { info, success, error }

/// Isotipo "SF" con el mismo degradado azul de la web.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [StockFlowColors.primaryLight, StockFlowColors.primaryDark],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        'SF',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.38,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Tarjeta base fiel al estilo `.card` / `.kpi-card` de StockFlow web.
class StockFlowCard extends StatelessWidget {
  const StockFlowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.leftAccentColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? leftAccentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      decoration: BoxDecoration(
        color: StockFlowColors.bgCard,
        borderRadius: BorderRadius.circular(StockFlowTheme.radius),
        border: Border.all(color: StockFlowColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 23, 42, 0.05),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(StockFlowTheme.radius - 1),
        child: Container(
          decoration: leftAccentColor == null
              ? null
              : BoxDecoration(
                  border: Border(
                    left: BorderSide(color: leftAccentColor!, width: 4),
                  ),
                ),
          padding: padding,
          child: child,
        ),
      ),
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(StockFlowTheme.radius),
        child: content,
      ),
    );
  }
}

/// Badge redondeado tipo píldora (`.badge-*`).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = BadgeTone.info,
  });

  final String label;
  final BadgeTone tone;

  factory StatusBadge.tipoMovimiento(String tipo) {
    final upper = tipo.toUpperCase();
    final tone = upper == 'ENTRADA'
        ? BadgeTone.ok
        : upper == 'SALIDA'
            ? BadgeTone.danger
            : BadgeTone.info;
    return StatusBadge(label: upper, tone: tone);
  }

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    switch (tone) {
      case BadgeTone.ok:
        bg = StockFlowColors.successSoft;
        fg = StockFlowColors.successText;
        break;
      case BadgeTone.warn:
        bg = StockFlowColors.warningSoft;
        fg = StockFlowColors.warningText;
        break;
      case BadgeTone.danger:
        bg = StockFlowColors.dangerSoft;
        fg = StockFlowColors.dangerText;
        break;
      case BadgeTone.info:
        bg = StockFlowColors.infoSoft;
        fg = StockFlowColors.infoText;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Etiqueta monoespaciada para códigos SKU y CUIT (`.code-tag`).
class CodeTag extends StatelessWidget {
  const CodeTag(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: StockFlowColors.codeBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: StockFlowColors.codeText,
        ),
      ),
    );
  }
}

/// Banner azul de modo solo lectura cuando el usuario aún no inició sesión.
class GuestReadOnlyBanner extends StatelessWidget {
  const GuestReadOnlyBanner({
    super.key,
    required this.onLoginTap,
  });

  final VoidCallback onLoginTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: StockFlowColors.primarySoft,
        borderRadius: BorderRadius.circular(StockFlowTheme.radius),
        border: Border.all(color: StockFlowColors.primarySoftBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: StockFlowColors.primaryDeep,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Modo solo lectura',
                  style: TextStyle(
                    color: StockFlowColors.primaryDeep,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Podés consultar el inventario libremente. Iniciá sesión para crear, editar o eliminar registros.',
            style: TextStyle(
              color: Color(0xFF1E3A8A),
              fontSize: 13.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: onLoginTap,
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Iniciar sesión'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
                textStyle: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Caja de errores de validación/API dentro de formularios (`.form-error`).
class FormErrorBanner extends StatelessWidget {
  const FormErrorBanner({
    super.key,
    required this.message,
    this.errors = const [],
  });

  final String message;
  final List<String> errors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: StockFlowColors.dangerSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: StockFlowColors.dangerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: const TextStyle(
              color: StockFlowColors.dangerText,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          if (errors.isNotEmpty) ...[
            const SizedBox(height: 6),
            ...errors.map(
              (err) => Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(
                        color: StockFlowColors.dangerText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        err,
                        style: const TextStyle(
                          color: StockFlowColors.dangerText,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Fila de botones táctiles grandes (Editar / Eliminar) dentro de cada tarjeta CRUD.
class TouchCardActions extends StatelessWidget {
  const TouchCardActions({
    super.key,
    required this.onEdit,
    required this.onDelete,
    this.extraAction,
  });

  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Widget? extraAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (extraAction != null) ...[
          extraAction!,
          const SizedBox(width: 8),
        ],
        Expanded(
          child: SizedBox(
            height: 44,
            child: OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Editar'),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Eliminar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: StockFlowColors.dangerSoft,
                foregroundColor: StockFlowColors.danger,
                minimumSize: const Size(0, 44),
                elevation: 0,
                textStyle: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Estado vacío amigable para listas móviles.
class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return StockFlowCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Column(
        children: [
          Icon(icon, size: 40, color: StockFlowColors.textSidebarMuted),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: StockFlowColors.textMain,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                color: StockFlowColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Toast oscuro `#0F172A` con borde izquierdo de color, igual al `.toast` web.
class StockFlowToast {
  StockFlowToast._();

  static void show(
    BuildContext context,
    String message, {
    ToastTone tone = ToastTone.info,
  }) {
    final accent = tone == ToastTone.success
        ? StockFlowColors.successDot
        : tone == ToastTone.error
            ? StockFlowColors.dangerDot
            : StockFlowColors.primary;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          duration: const Duration(milliseconds: 3400),
          content: Container(
            decoration: BoxDecoration(
              color: StockFlowColors.bgSidebar,
              borderRadius: BorderRadius.circular(10),
              border: Border(
                left: BorderSide(color: accent, width: 4),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(15, 23, 42, 0.25),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      );
  }

  static void showError(BuildContext context, Object error) {
    final msg = error is ApiException
        ? error.message
        : error.toString().replaceFirst('Exception: ', '');
    show(context, msg, tone: ToastTone.error);
  }
}

/// Diálogo de confirmación de borrado con botones grandes para móvil.
Future<bool> showConfirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: StockFlowColors.bgCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: StockFlowColors.textMain,
        ),
      ),
      content: Text(
        message,
        style: const TextStyle(
          fontSize: 14.5,
          color: StockFlowColors.textMuted,
          height: 1.4,
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: StockFlowColors.danger,
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: const Text('Sí, eliminar'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancelar'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return result == true;
}
