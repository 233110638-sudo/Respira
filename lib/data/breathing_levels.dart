/// Un nivel del ejercicio de respiración: cuántos segundos dura
/// inhalar, sostener y exhalar.
class NivelRespiracion {
  const NivelRespiracion({
    required this.nombre,
    required this.inhala,
    required this.sosten,
    required this.exhala,
    required this.descripcion,
  });

  final String nombre;
  final int inhala;
  final int sosten;
  final int exhala;
  final String descripcion;

  /// Por ejemplo "4-4-4".
  String get patron => '$inhala-$sosten-$exhala';
}

/// Niveles de menor a mayor dificultad. El ejercicio empieza en el primero.
const List<NivelRespiracion> nivelesRespiracion = [
  NivelRespiracion(
    nombre: 'Básico',
    inhala: 4,
    sosten: 4,
    exhala: 4,
    descripcion: 'Un ritmo tranquilo para empezar.',
  ),
  NivelRespiracion(
    nombre: 'Intermedio',
    inhala: 6,
    sosten: 6,
    exhala: 6,
    descripcion: 'Respiraciones más largas y profundas.',
  ),
  NivelRespiracion(
    nombre: 'Avanzado',
    inhala: 8,
    sosten: 8,
    exhala: 8,
    descripcion: 'Para cuando ya te sientas cómodo/a con el ritmo.',
  ),
];
