import 'package:flutter/material.dart';

/// Paleta visual idéntica a la interfaz web de StockFlow (public/css/styles.css),
/// adaptada para pantallas táctiles móviles.
class StockFlowColors {
  StockFlowColors._();

  static const Color bgPage = Color(0xFFF4F6FB);
  static const Color bgCard = Color(0xFFFFFFFF);
  static const Color bgSidebar = Color(0xFF0F172A);
  static const Color bgSidebarHover = Color(0xFF1E293B);
  static const Color border = Color(0xFFE2E8F0);
  static const Color inputBorder = Color(0xFFCBD5E1);

  static const Color textMain = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textSidebar = Color(0xFFCBD5E1);
  static const Color textSidebarMuted = Color(0xFF94A3B8);

  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primarySoft = Color(0xFFEFF6FF);
  static const Color primarySoftBorder = Color(0xFFBFDBFE);
  static const Color primaryDeep = Color(0xFF1E40AF);

  static const Color success = Color(0xFF16A34A);
  static const Color successDot = Color(0xFF22C55E);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color successText = Color(0xFF166534);

  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color warningText = Color(0xFF92400E);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerDot = Color(0xFFEF4444);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color dangerText = Color(0xFF991B1B);
  static const Color dangerSurface = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);

  static const Color infoSoft = Color(0xFFDBEAFE);
  static const Color infoText = Color(0xFF1E40AF);

  static const Color codeBg = Color(0xFFF1F5F9);
  static const Color codeText = Color(0xFF334155);
}

class StockFlowTheme {
  StockFlowTheme._();

  static const double radius = 12.0;
  static const double buttonHeight = 52.0;

  static ThemeData build() {
    const colorScheme = ColorScheme.light(
      primary: StockFlowColors.primary,
      onPrimary: Colors.white,
      secondary: StockFlowColors.bgSidebar,
      onSecondary: Colors.white,
      error: StockFlowColors.danger,
      onError: Colors.white,
      surface: StockFlowColors.bgCard,
      onSurface: StockFlowColors.textMain,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: StockFlowColors.bgPage,
      appBarTheme: const AppBarTheme(
        backgroundColor: StockFlowColors.bgCard,
        foregroundColor: StockFlowColors.textMain,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: StockFlowColors.textMain,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: StockFlowColors.bgCard,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        height: 70,
        indicatorColor: StockFlowColors.primarySoft,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? StockFlowColors.primary
                : StockFlowColors.textMuted,
            size: 24,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? StockFlowColors.primary
                : StockFlowColors.textMuted,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: StockFlowColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        extendedTextStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: StockFlowColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: StockFlowColors.textMain,
          backgroundColor: StockFlowColors.bgCard,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: const BorderSide(color: StockFlowColors.inputBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: StockFlowColors.primary,
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: StockFlowColors.bgCard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(
          color: StockFlowColors.textSidebarMuted,
          fontSize: 15,
        ),
        labelStyle: const TextStyle(
          color: StockFlowColors.codeText,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: StockFlowColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: StockFlowColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: StockFlowColors.primary,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: StockFlowColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: StockFlowColors.danger,
            width: 2,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: StockFlowColors.border,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
