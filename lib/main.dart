import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/stockflow_theme.dart';
import 'screens/home_shell.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Diseño pensado exclusivamente para uso móvil vertical.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: StockFlowColors.bgCard,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  final controller = AppController();
  runApp(StockFlowApp(controller: controller));
}

class StockFlowApp extends StatefulWidget {
  const StockFlowApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<StockFlowApp> createState() => _StockFlowAppState();
}

class _StockFlowAppState extends State<StockFlowApp> {
  @override
  void initState() {
    super.initState();
    widget.controller.init();
  }

  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StockFlow',
      debugShowCheckedModeBanner: false,
      theme: StockFlowTheme.build(),
      home: HomeShell(controller: widget.controller),
    );
  }
}
