import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core_theme.dart';
import 'data/pasos_store.dart';
import 'data/respira_store.dart';
import 'firebase_options.dart';
import 'splash_screen.dart';
import 'widgets/sesion_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Si Firebase no arranca (por ejemplo, sin internet), la app
  // sigue funcionando con los datos locales.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('No se pudo iniciar Firebase: $e');
  }
  runApp(const RespiraApp());
}

/// Llave del Navigator, para que la barra de sesión pueda cambiar de pantalla.
final respiraNavigatorKey = GlobalKey<NavigatorState>();

class RespiraApp extends StatelessWidget {
  const RespiraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => RespiraStore()),
        // Los pasos se piden a Firestore al abrir la app.
        ChangeNotifierProvider(create: (_) => PasosStore()..cargar()),
      ],
      child: MaterialApp(
        title: 'Respira',
        navigatorKey: respiraNavigatorKey,
        debugShowCheckedModeBanner: false,
        theme: buildRespiraTheme(),
        home: const SplashScreen(),
        // En pantallas anchas (web o tableta) la app se centra
        // con un ancho máximo para que las tarjetas no se estiren.
        builder: (context, child) => ColoredBox(
          color: const Color(0xFFE9EEEB),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Material(
                elevation: 2,
                color: AppColors.fondo,
                // La barra de sesión queda arriba en todas las pantallas.
                child: SesionBar(
                  navigatorKey: respiraNavigatorKey,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
