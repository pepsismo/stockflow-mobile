# StockFlow Mobile (Flutter)

Aplicación móvil **100% diseñada para celulares** (sin versión de escritorio) desarrollada en **Flutter**, que consume la API REST del proyecto [`stockflow-api-web`](../stockflow-api-web) y conserva la identidad visual de la interfaz web.

---

## Principios de Diseño Móvil y Estética

- **Solo móvil (Mobile-First, sin escritorio):** Orientación vertical fija, plataformas móviles (`android` e `ios`) y tarjetas escaneables en lugar de tablas horizontales.
- **Misma estética que la web StockFlow:**
  - Fondo `#F4F6FB`, tarjetas blancas `#FFFFFF` con borde `#E2E8F0` y radio `12px`.
  - Menú hamburguesa oscuro `#0F172A` con isotipo degradado **SF** (`#3B82F6` → `#1D4ED8`) e indicador en vivo de estado de la API.
  - Acentos azul primario `#2563EB`, alertas de stock bajo ámbar `#D97706`, badges semánticos (`ENTRADA` verde, `SALIDA` rojo, `AJUSTE` azul) y toasts oscuros con borde izquierdo de color.
- **Interfaz táctil cómoda:**
  - Navegación simple mediante **barra inferior de 4 secciones** (`Resumen`, `Productos`, `Movimientos`, `Catálogo`) + **menú hamburguesa** con acceso directo a todas las secciones y sesión.
  - Botones primarios de `52px` de alto, acciones rápidas en tarjetas (`Editar`, `Eliminar`, `Mover stock`), filtros con chips deslizables y `Pull-to-Refresh` en todas las pantallas.
- **Formularios pensados para el teclado del celular:**
  - Hojas inferiores desplazables que se ajustan automáticamente a la altura del teclado (`viewInsets`).
  - Teclados adecuados por campo (email, numérico, decimal, teléfono, mayúsculas para código SKU), navegación `Siguiente`/`Listo`, selector buscable en hoja inferior para Categoría/Proveedor/Producto y botones `-` / `+` para cantidad en movimientos.

---

## Estructura del Proyecto

```text
stockflow-mobile/
├── android/app/src/main/AndroidManifest.xml   # Permiso INTERNET + cleartext local + portrait
├── ios/Runner/Info.plist                      # Networking local + portrait
├── lib/
│   ├── main.dart                              # Entrypoint móvil (portrait) y MaterialApp
│   ├── core/
│   │   ├── theme/stockflow_theme.dart         # Paleta y ThemeData fiel a styles.css
│   │   └── utils/formatters.dart              # Formato de moneda ARS y fechas
│   ├── models/models.dart                     # Modelos JSON (Auth, Resumen, CRUDs)
│   ├── services/
│   │   ├── api_client.dart                    # Cliente HTTP REST + Bearer JWT
│   │   └── session_storage.dart               # Persistencia local (token, usuario, URL API)
│   ├── state/app_controller.dart              # Estado reactivo y operaciones CRUD
│   ├── widgets/
│   │   ├── stockflow_widgets.dart             # BrandLogo, Cards, Badges, CodeTag, Toast
│   │   └── touch_pickers.dart                 # Selectores buscables y sheets con teclado
│   └── screens/
│       ├── home_shell.dart                    # AppBar + Drawer oscuro + BottomNav + FAB
│       ├── dashboard_tab.dart                 # KPIs, alertas stock bajo y últimos movimientos
│       ├── productos_tab.dart                 # Lista táctil, filtros y formulario de Producto
│       ├── movimientos_tab.dart               # Historial, filtros y registro de Movimiento
│       ├── catalogo_tab.dart                  # Categorías y Proveedores con toggle segmentado
│       └── auth_sheet.dart                    # Login, Registro y Configuración de Servidor API
└── test/models_and_formatters_test.dart       # Pruebas unitarias de modelos y formatos
```

---

## Cómo Ejecutarla

### 1. Asegurate de tener corriendo la API REST (`stockflow-api-web`)

En la carpeta del backend (`stockflow-api-web`):

```bash
npm start
```

La API debe quedar escuchando en `http://localhost:3000/api`.

### 2. Preparar e instalar dependencias en Flutter

> Si es la primera vez que abrís este proyecto con Flutter SDK instalado, ejecutá `flutter create --platforms=android,ios .` para completar los archivos de compilación nativos de Android/iOS (sin crear plataformas de escritorio):

```bash
cd stockflow-mobile
flutter create --platforms=android,ios .
flutter pub get
```

### 3. Ejecutar en emulador o teléfono físico

```bash
# Emulador Android (usa automáticamente http://10.0.2.2:3000/api)
flutter run

# O especificando una URL personalizada (ej. IP de tu PC en Wi-Fi para celular físico):
flutter run --dart-define=API_URL=http://192.168.1.50:3000/api
```

También podés cambiar la URL del servidor **directamente dentro de la app** abriendo el menú hamburguesa (☰) y tocando el indicador de estado de la API al pie del menú.

### 4. Ejecutar pruebas

```bash
flutter test
```
