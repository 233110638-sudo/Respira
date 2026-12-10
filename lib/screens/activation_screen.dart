import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core_theme.dart';
import '../data/pasos_store.dart';
import '../data/respira_store.dart';
import '../data/small_steps.dart';
import '../widgets/calm_scene.dart';
import '../widgets/crisis_badge_button.dart';

/// "Pequeños pasos": lista de actividades breves que la persona
/// puede marcar como hechas.
class ActivationScreen extends StatelessWidget {
  const ActivationScreen({super.key});

  String _mensaje(int hechos) {
    if (hechos == 0) return 'Elige solo uno. Empezar ya es un logro.';
    if (hechos == 1) return '¡Diste el primer paso! Eso cuenta mucho.';
    if (hechos < 4) return 'Vas muy bien. Cada paso pequeño suma.';
    return '¡Mira todo lo que hiciste hoy! Reconócelo.';
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RespiraStore>();
    final pasos = context.watch<PasosStore>();
    final total = pasos.allSteps.length;
    final hechos = pasos.allSteps.where((step) => store.isStepDone(step.id)).length;

    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: AppColors.textoPrincipal,
                    size: 22,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                const CrisisBadgeButton(),
              ],
            ),
            const SizedBox(height: 22),
            const Text(
              'Pequeños pasos',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.textoPrincipal,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Cuando todo cuesta más trabajo, hacer algo pequeño puede ayudar a mover el ánimo. No tienes que hacerlos todos.',
              style: TextStyle(fontSize: 15, color: AppColors.textoSecundario, height: 1.4),
            ),
            const SizedBox(height: 18),
            const CalmScene(height: 120, mood: SceneMood.amanecer),
            const SizedBox(height: 18),
            // Progreso del día
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.calidoFondo,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded, color: AppColors.calido),
                      const SizedBox(width: 8),
                      Text(
                        '$hechos de $total pasos',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textoPrincipal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: total == 0 ? 0.0 : hechos / total),
                      duration: const Duration(milliseconds: 350),
                      builder: (context, value, _) => LinearProgressIndicator(
                        value: value,
                        minHeight: 8,
                        backgroundColor: Colors.white,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.calido),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _mensaje(hechos),
                    style: const TextStyle(fontSize: 13.5, color: AppColors.textoPrincipal),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            if (pasos.cargando && !pasos.desdeFirestore) ...[
              const LinearProgressIndicator(minHeight: 2),
              const SizedBox(height: 14),
            ],
            for (final group in pasos.groups) ...[
              Row(
                children: [
                  Icon(group.icon, size: 20, color: AppColors.primario),
                  const SizedBox(width: 8),
                  Text(
                    group.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textoPrincipal,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 28, top: 2),
                child: Text(
                  group.description,
                  style: const TextStyle(fontSize: 13, color: AppColors.textoSecundario),
                ),
              ),
              const SizedBox(height: 10),
              for (final step in group.steps) ...[
                _StepTile(
                  step: step,
                  done: store.isStepDone(step.id),
                  onTap: () => store.toggleStep(step.id),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.step, required this.done, required this.onTap});

  final SmallStep step;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: done ? const Color(0xFFE8F1EC) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: done ? AppColors.primario : AppColors.borde,
            ),
          ),
          child: Row(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Icon(
                  done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  key: ValueKey(done),
                  color: done ? AppColors.primario : const Color(0xFF9AA59F),
                ),
              ),
              const SizedBox(width: 12),
              if (step.imageUrl.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    step.imageUrl,
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    // Si la imagen no carga, simplemente no se muestra.
                    errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  step.text,
                  style: TextStyle(
                    fontSize: 14.5,
                    color: AppColors.textoPrincipal,
                    fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => _mostrarGuia(context, step),
                icon: const Icon(Icons.menu_book_rounded, size: 18),
                label: const Text('Ver guía'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primario,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '${step.minutes} min',
                style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Muestra la guía ilustrada del paso (imagen local en guias/<id>.png).
void _mostrarGuia(BuildContext context, SmallStep step) {
  showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(20),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.asset(
                'guias/${step.id}.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Esta guía todavía no está disponible.'),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filledTonal(
                tooltip: 'Cerrar',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
