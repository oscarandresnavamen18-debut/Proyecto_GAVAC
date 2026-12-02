import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/connectivity/connectivity_sync_monitor.dart';
import 'core/routing/app_routes.dart';
import 'core/session/app_session.dart';
import 'core/theme/gavac_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  bool isLoggedIn = false;
  try {
    isLoggedIn = await AppSession.tryRestoreSession();
  } catch (_) {}
  runApp(GAVACApp(initialRoute: isLoggedIn ? AppRoutes.dashboard : AppRoutes.initial));
}

class GAVACApp extends StatefulWidget {
  const GAVACApp({super.key, this.initialRoute = AppRoutes.initial});

  final String initialRoute;

  /// Espanol de Colombia: calendarios, meses y botones del sistema.
  static const locale = Locale('es', 'CO');

  @override
  State<GAVACApp> createState() => _GAVACAppState();
}

class _GAVACAppState extends State<GAVACApp> with WidgetsBindingObserver {
  late final ConnectivitySyncMonitor _syncMonitor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncMonitor = ConnectivitySyncMonitor();
    _syncMonitor.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncMonitor.checkAndSync());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _syncMonitor.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GAVAC - Gestion Ganadera',
      debugShowCheckedModeBanner: false,
      theme: GavacTheme.lightTheme,
      darkTheme: GavacTheme.darkTheme,
      themeMode: ThemeMode.system,
      locale: GAVACApp.locale,
      supportedLocales: const [GAVACApp.locale, Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      initialRoute: widget.initialRoute,
      routes: AppRoutes.routes,
    );
  }
}
