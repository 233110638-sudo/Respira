import 'package:flutter/material.dart';
import 'core_theme.dart';
import 'data/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/welcome_screen.dart';
import 'widgets/respira_waves.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _abrirBienvenida();
  }

  /// Si no hay sesión abierta, primero se pide iniciar sesión o
  /// registrarse. Si Firebase no está disponible, se entra directo
  /// para que la app siga sirviendo sin conexión.
  Future<void> _abrirBienvenida() async {
    final espera = Future.delayed(const Duration(milliseconds: 900));
    final haySesion = await AuthService().haySesion();
    await espera;
    if (!mounted) return;
    final Widget destino =
        haySesion == false ? const LoginScreen() : const WelcomeScreen();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => destino),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            RespiraWaves(
              width: 70,
              height: 44,
              color: AppColors.primario,
              strokeWidth: 3.2,
            ),
            SizedBox(height: 20),
            Text(
              'Respira',
              style: TextStyle(
                color: AppColors.textoPrincipal,
                fontSize: 34,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
