import 'dart:async';

import 'package:flutter/material.dart';

import '../core_theme.dart';
import '../data/auth_service.dart';
import '../screens/login_screen.dart';
import 'respira_waves.dart';

/// Barra superior que se muestra en todas las pantallas mientras haya
/// una sesión abierta, con el botón para cerrarla.
///
/// Vive fuera del Navigator (en el builder de MaterialApp), por eso
/// recibe la llave del Navigator para abrir diálogos y cambiar de pantalla.
class SesionBar extends StatefulWidget {
  const SesionBar({
    super.key,
    required this.navigatorKey,
    required this.child,
    this.authService,
  });

  final GlobalKey<NavigatorState> navigatorKey;

  /// La pantalla actual, que se muestra debajo de la barra.
  final Widget child;
  final AuthService? authService;

  @override
  State<SesionBar> createState() => _SesionBarState();
}

class _SesionBarState extends State<SesionBar> {
  late final AuthService _auth = widget.authService ?? AuthService();
  StreamSubscription<bool>? _suscripcion;
  bool _abierta = false;

  @override
  void initState() {
    super.initState();
    _suscripcion = _auth.sesionAbierta.listen(
      (abierta) {
        if (mounted) setState(() => _abierta = abierta);
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }

  Future<void> _cerrarSesion() async {
    final navigatorContext = widget.navigatorKey.currentContext;
    if (navigatorContext == null) return;
    final confirmar = await showDialog<bool>(
      context: navigatorContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Quieres cerrar tu sesión en Respira?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    await _auth.cerrarSesion();
    widget.navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_abierta) return widget.child;
    return Column(
      children: [
        _barra(),
        // La barra ya ocupa el espacio de arriba de la pantalla.
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: widget.child,
          ),
        ),
      ],
    );
  }

  Widget _barra() {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
        decoration: const BoxDecoration(
          color: AppColors.fondo,
          border: Border(bottom: BorderSide(color: Color(0xFFE8ECE8))),
        ),
        child: Row(
          children: [
            const RespiraWaves(
              width: 28,
              height: 18,
              color: AppColors.primario,
              strokeWidth: 2.2,
            ),
            const SizedBox(width: 10),
            const Text(
              'Respira',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textoPrincipal,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _cerrarSesion,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Cerrar sesión'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textoSecundario,
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
