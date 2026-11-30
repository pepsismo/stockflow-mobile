import 'package:flutter/material.dart';

import '../core/theme/stockflow_theme.dart';
import '../services/api_client.dart';
import '../state/app_controller.dart';
import '../widgets/stockflow_widgets.dart';
import '../widgets/touch_pickers.dart';

/// Abre la hoja inferior de inicio de sesión o registro optimizada para teclado móvil.
Future<bool> showAuthSheet(
  BuildContext context,
  AppController controller, {
  bool startWithRegister = false,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AuthSheet(
      controller: controller,
      initialRegister: startWithRegister,
    ),
  );
  return result == true;
}

class _AuthSheet extends StatefulWidget {
  const _AuthSheet({
    required this.controller,
    required this.initialRegister,
  });

  final AppController controller;
  final bool initialRegister;

  @override
  State<_AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends State<_AuthSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  late bool _isRegister;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;
  List<String> _errorList = const [];

  @override
  void initState() {
    super.initState();
    _isRegister = widget.initialRegister;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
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
      if (_isRegister) {
        await widget.controller.register(
          nombre: _nombreCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      } else {
        await widget.controller.login(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
      StockFlowToast.show(
        context,
        _isRegister
            ? 'Cuenta creada e inicio de sesión exitoso.'
            : 'Bienvenido/a, ${widget.controller.user?.nombre ?? ''}',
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
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _fillDemoCredentials() {
    setState(() {
      _isRegister = false;
      _emailCtrl.text = 'admin@stockflow.com';
      _passwordCtrl.text = 'Admin123!';
      _errorMessage = null;
      _errorList = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return MobileFormSheetScaffold(
      title: _isRegister ? 'Crear cuenta' : 'Iniciar sesión',
      subtitle: _isRegister
          ? 'Registrate para operar sobre el inventario'
          : 'Ingresá con tu cuenta de StockFlow',
      submitLabel: _isRegister ? 'Registrarme' : 'Ingresar',
      isSubmitting: _submitting,
      onSubmit: _submit,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMessage != null)
              FormErrorBanner(message: _errorMessage!, errors: _errorList),
            if (_isRegister) ...[
              TextFormField(
                controller: _nombreCtrl,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                decoration: const InputDecoration(
                  labelText: 'Nombre completo *',
                  hintText: 'Ej: Ana Gómez',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 2) {
                    return 'Ingresá al menos 2 caracteres.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _emailCtrl,
              focusNode: _emailFocus,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
              decoration: const InputDecoration(
                labelText: 'Correo electrónico *',
                hintText: 'admin@stockflow.com',
                prefixIcon: Icon(Icons.mail_outline_rounded),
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
              controller: _passwordCtrl,
              focusNode: _passwordFocus,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: _isRegister
                    ? 'Contraseña (mín. 6 caracteres) *'
                    : 'Contraseña *',
                hintText: '••••••••',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) {
                  return 'La contraseña es obligatoria.';
                }
                if (_isRegister && v.length < 6) {
                  return 'Debe tener al menos 6 caracteres.';
                }
                return null;
              },
            ),
            if (!_isRegister) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _fillDemoCredentials,
                  icon: const Icon(Icons.bolt_rounded, size: 18),
                  label: const Text('Completar usuario demo'),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: _submitting
                    ? null
                    : () => setState(() {
                          _isRegister = !_isRegister;
                          _errorMessage = null;
                          _errorList = const [];
                        }),
                child: Text(
                  _isRegister
                      ? '¿Ya tenés cuenta? Iniciar sesión'
                      : '¿No tenés cuenta? Crear cuenta nueva',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hoja para cambiar la URL de la API REST desde el celular (emulador o IP local en Wi-Fi).
Future<void> showServerConfigSheet(
  BuildContext context,
  AppController controller,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ServerConfigSheet(controller: controller),
  );
}

class _ServerConfigSheet extends StatefulWidget {
  const _ServerConfigSheet({required this.controller});

  final AppController controller;

  @override
  State<_ServerConfigSheet> createState() => _ServerConfigSheetState();
}

class _ServerConfigSheetState extends State<_ServerConfigSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _urlCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.controller.apiBaseUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await widget.controller.updateServerUrl(_urlCtrl.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      StockFlowToast.show(
        context,
        widget.controller.apiOnline == true
            ? 'Servidor actualizado y conectado.'
            : 'URL guardada, pero el servidor no respondió.',
        tone: widget.controller.apiOnline == true
            ? ToastTone.success
            : ToastTone.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MobileFormSheetScaffold(
      title: 'Servidor API REST',
      subtitle: 'Configurá la dirección del backend StockFlow',
      submitLabel: 'Guardar y probar conexión',
      isSubmitting: _saving,
      onSubmit: _save,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _urlCtrl,
              keyboardType: TextInputType.url,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                labelText: 'URL Base de la API *',
                hintText: 'http://10.0.2.2:3000/api',
                prefixIcon: Icon(Icons.dns_outlined),
              ),
              validator: (v) {
                final text = v?.trim() ?? '';
                if (!text.startsWith('http://') &&
                    !text.startsWith('https://')) {
                  return 'Debe comenzar con http:// o https://';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            const Text(
              'Accesos rápidos:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: StockFlowColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Emulador Android (10.0.2.2)'),
                  onPressed: () =>
                      _urlCtrl.text = 'http://10.0.2.2:3000/api',
                ),
                ActionChip(
                  label: const Text('Simulador iOS (localhost)'),
                  onPressed: () =>
                      _urlCtrl.text = 'http://localhost:3000/api',
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Si probás desde un teléfono físico en la misma red Wi-Fi, usá la IP local de tu PC, por ejemplo: http://192.168.1.50:3000/api',
              style: TextStyle(
                fontSize: 12.5,
                color: StockFlowColors.textMuted,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
