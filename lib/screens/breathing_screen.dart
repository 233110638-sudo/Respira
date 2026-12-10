import 'dart:async';
import 'package:flutter/material.dart';
import '../core_theme.dart';
import '../data/breathing_levels.dart';
import '../widgets/crisis_badge_button.dart';

class BreathingScreen extends StatefulWidget {
  const BreathingScreen({super.key});

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

enum _BreathingPhase { inhala, sosten, exhala }

class _BreathingScreenState extends State<BreathingScreen> {
  Timer? _timer;
  bool _isRunning = true;

  _BreathingPhase _currentPhase = _BreathingPhase.inhala;

  /// Posición en [nivelesRespiracion]. Se empieza en el básico (4-4-4).
  int _nivel = 0;
  NivelRespiracion get _actual => nivelesRespiracion[_nivel];

  late int _secondsLeftInPhase = _actual.inhala;

  @override
  void initState() {
    super.initState();
    _startBreathingCycle();
  }

  void _startBreathingCycle() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (!_isRunning) return;

      setState(() {
        if (_secondsLeftInPhase > 1) {
          _secondsLeftInPhase--;
        } else {
          // Cambiar a la siguiente fase
          switch (_currentPhase) {
            case _BreathingPhase.inhala:
              _currentPhase = _BreathingPhase.sosten;
              _secondsLeftInPhase = _actual.sosten;
              break;
            case _BreathingPhase.sosten:
              _currentPhase = _BreathingPhase.exhala;
              _secondsLeftInPhase = _actual.exhala;
              break;
            case _BreathingPhase.exhala:
              _currentPhase = _BreathingPhase.inhala;
              _secondsLeftInPhase = _actual.inhala;
              break;
          }
        }
      });
    });
  }

  bool get _hayNivelSiguiente => _nivel < nivelesRespiracion.length - 1;

  /// Cambia de nivel y reinicia el ciclo desde "Inhala".
  void _cambiarNivel(int nuevo) {
    setState(() {
      _nivel = nuevo;
      _currentPhase = _BreathingPhase.inhala;
      _secondsLeftInPhase = _actual.inhala;
    });
  }

  void _togglePause() {
    setState(() {
      _isRunning = !_isRunning;
    });
  }

  String get _phaseText {
    switch (_currentPhase) {
      case _BreathingPhase.inhala:
        return 'Inhala';
      case _BreathingPhase.sosten:
        return 'Sostén';
      case _BreathingPhase.exhala:
        return 'Exhala';
    }
  }

  double get _circleScale {
    switch (_currentPhase) {
      case _BreathingPhase.inhala:
        final progress = (_actual.inhala - _secondsLeftInPhase) / _actual.inhala;
        return 0.82 + (0.18 * progress);
      case _BreathingPhase.sosten:
        return 1.0;
      case _BreathingPhase.exhala:
        final progress = (_actual.exhala - _secondsLeftInPhase) / _actual.exhala;
        return 1.0 - (0.18 * progress);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoMenta,
      body: SafeArea(
        // Se puede desplazar para que nada se corte en pantallas chicas,
        // en horizontal o con letra grande.
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Column(
                    children: [
                      // Barra superior: botón cerrar (X) y botón "Necesito ayuda ahora"
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.textoPrincipal,
                              size: 28,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const CrisisBadgeButton(),
                        ],
                      ),
                      const SizedBox(height: 36),

                      // Título centrado
                      Text(
                        'Respiración ${_actual.patron}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textoPrincipal,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _IndicadorNivel(nivel: _nivel, total: nivelesRespiracion.length),
                      const SizedBox(height: 8),
                      Text(
                        'Nivel ${_actual.nombre.toLowerCase()} · ${_actual.descripcion}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, color: AppColors.textoSecundario),
                      ),
                      if (_hayNivelSiguiente) ...[
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: () => _cambiarNivel(_nivel + 1),
                          icon: const Icon(Icons.trending_up_rounded, size: 18),
                          label: Text(
                            'Subir dificultad a ${nivelesRespiracion[_nivel + 1].patron}',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primario,
                            side: const BorderSide(color: AppColors.primario),
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            textStyle: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 14),
                        const Text(
                          'Estás en el nivel más alto. Ve a tu ritmo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primario,
                          ),
                        ),
                      ],
                      if (_nivel > 0)
                        TextButton(
                          onPressed: () => _cambiarNivel(_nivel - 1),
                          style: TextButton.styleFrom(foregroundColor: AppColors.textoSecundario),
                          child: Text(
                            'Bajar a ${nivelesRespiracion[_nivel - 1].patron}',
                          ),
                        ),

                      const Spacer(),

                      // Círculo animado de respiración
                      Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeInOut,
                          width: 230 * _circleScale,
                          height: 230 * _circleScale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primario,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primario.withValues(alpha: 0.18),
                                blurRadius: 30,
                                spreadRadius: 8,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _phaseText,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$_secondsLeftInPhase',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 58,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const Spacer(),

                      // Acciones inferiores: Pausar y Terminar
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Botón de texto: Pausar / Reanudar
                            GestureDetector(
                              onTap: _togglePause,
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Text(
                                  _isRunning ? 'Pausar' : 'Reanudar',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textoPrincipal,
                                  ),
                                ),
                              ),
                            ),

                            // Botón cápsula: Terminar
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primario,
                                foregroundColor: Colors.white,
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 36,
                                  vertical: 15,
                                ),
                                elevation: 0,
                              ),
                              child: const Text(
                                'Terminar',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Puntos que muestran en qué nivel va el ejercicio.
class _IndicadorNivel extends StatelessWidget {
  const _IndicadorNivel({required this.nivel, required this.total});

  final int nivel;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Nivel ${nivel + 1} de $total',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == nivel ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i <= nivel
                    ? AppColors.primario
                    : AppColors.primario.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
