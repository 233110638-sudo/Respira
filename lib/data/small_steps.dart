import 'package:flutter/material.dart';

class SmallStep {
  const SmallStep({
    required this.id,
    required this.text,
    required this.minutes,
    this.imageUrl = '',
  });

  /// Crea un paso a partir de un documento de la colección "pasos".
  /// Campos: texto, minutos, grupo e imagenUrl (opcional).
  factory SmallStep.fromFirestore(String id, Map<String, dynamic> data) {
    final texto = data['texto'];
    final minutos = data['minutos'];
    final imagen = data['imagenUrl'];
    return SmallStep(
      id: id,
      text: texto is String ? texto.trim() : '',
      minutes: minutos is num ? minutos.round() : 1,
      imageUrl: imagen is String ? imagen.trim() : '',
    );
  }

  final String id;
  final String text;
  final int minutes;

  /// Imagen de apoyo. Vacío si el paso no tiene imagen.
  final String imageUrl;
}

class StepGroup {
  const StepGroup({
    required this.title,
    required this.description,
    required this.icon,
    required this.steps,
  });

  final String title;
  final String description;
  final IconData icon;
  final List<SmallStep> steps;
}

/// Actividades breves para cuando todo cuesta más trabajo.
/// La idea es empezar por algo pequeño y lograble.
const stepGroups = <StepGroup>[
  StepGroup(
    title: 'Cuidarte',
    description: 'Lo básico también cuenta.',
    icon: Icons.spa_rounded,
    steps: [
      SmallStep(id: 'agua', text: 'Toma un vaso de agua despacio', minutes: 1),
      SmallStep(id: 'comer', text: 'Come algo, aunque sea poco', minutes: 10),
      SmallStep(id: 'ducha', text: 'Date una ducha o lávate la cara', minutes: 10),
    ],
  ),
  StepGroup(
    title: 'Mover el cuerpo',
    description: 'Un poco de movimiento ayuda a despejar la mente.',
    icon: Icons.directions_walk_rounded,
    steps: [
      SmallStep(id: 'luz', text: 'Abre la cortina y deja entrar luz natural', minutes: 1),
      SmallStep(id: 'estirar', text: 'Estira tus brazos, cuello y espalda', minutes: 2),
      SmallStep(id: 'caminar', text: 'Camina un poco, aunque sea dentro de casa', minutes: 5),
    ],
  ),
  StepGroup(
    title: 'Conectar',
    description: 'Hablar con alguien puede aligerar el día.',
    icon: Icons.people_alt_rounded,
    steps: [
      SmallStep(id: 'mensaje', text: 'Mándale un mensaje a alguien que aprecias', minutes: 2),
      SmallStep(id: 'saludar', text: 'Platica un momento con alguien de tu casa', minutes: 5),
      SmallStep(id: 'llamar', text: 'Llama a alguien de confianza o mándale un audio', minutes: 5),
    ],
  ),
  StepGroup(
    title: 'Lograr algo pequeño',
    description: 'Terminar algo, por pequeño que sea, se nota.',
    icon: Icons.task_alt_rounded,
    steps: [
      SmallStep(id: 'cama', text: 'Tiende tu cama u ordena un solo cajón', minutes: 5),
      SmallStep(id: 'pendiente', text: 'Avanza en un pendiente que sea sencillo', minutes: 10),
      SmallStep(id: 'gusto', text: 'Dedica un rato a algo que antes disfrutabas', minutes: 10),
    ],
  ),
];

List<SmallStep> get allSmallSteps => [
      for (final group in stepGroups) ...group.steps,
    ];
