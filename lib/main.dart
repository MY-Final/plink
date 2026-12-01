import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'pages/home_shell.dart';
import 'state/ledger_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = LedgerController();
  unawaited(controller.loadFromDisk());
  runApp(PlinkLedgerApp(controller: controller));
}

/// Root Material 3 personal ledger application.
class PlinkLedgerApp extends StatefulWidget {
  const PlinkLedgerApp({
    super.key,
    this.controller,
  });

  final LedgerController? controller;

  @override
  State<PlinkLedgerApp> createState() => _PlinkLedgerAppState();
}

class _PlinkLedgerAppState extends State<PlinkLedgerApp> {
  late final LedgerController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? LedgerController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        _controller.seedColorNotifier,
        _controller.themeModeNotifier,
      ]),
      builder: (context, _) {
        final seedColor = _controller.seedColor;
        return MaterialApp(
          title: 'Plink 极简记账',
          debugShowCheckedModeBanner: false,
          locale: const Locale('zh', 'CN'),
          supportedLocales: const <Locale>[
            Locale('zh', 'CN'),
            Locale('en', 'US'),
          ],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: AppTheme.build(seedColor, brightness: Brightness.light),
          darkTheme: AppTheme.build(seedColor, brightness: Brightness.dark),
          themeMode: _controller.themeMode,
          home: HomeShell(controller: _controller),
        );
      },
    );
  }
}
