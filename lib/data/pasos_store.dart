import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'small_steps.dart';

/// Carga los "Pequeños pasos" desde la colección "pasos" de Firestore.
///
/// Mientras carga, o si no hay conexión, se usa la lista local
/// de small_steps.dart para que la pantalla nunca quede vacía.
class PasosStore extends ChangeNotifier {
  PasosStore({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  List<StepGroup> _groups = stepGroups;
  bool _cargando = false;
  bool _desdeFirestore = false;

  List<StepGroup> get groups => _groups;
  List<SmallStep> get allSteps => [for (final group in _groups) ...group.steps];
  bool get cargando => _cargando;

  /// true cuando los pasos que se muestran vienen de la base de datos.
  bool get desdeFirestore => _desdeFirestore;

  Future<void> cargar() async {
    if (_cargando) return;
    _cargando = true;
    notifyListeners();

    try {
      final db = _firestore ?? FirebaseFirestore.instance;
      final snapshot = await db.collection('pasos').get();
      final grupos = _agrupar([
        for (final doc in snapshot.docs) (doc.data()['grupo'], SmallStep.fromFirestore(doc.id, doc.data())),
      ]);
      if (grupos.isNotEmpty) {
        _groups = grupos;
        _desdeFirestore = true;
      }
    } catch (e) {
      debugPrint('No se pudieron leer los pasos de Firestore: $e');
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  /// Junta los pasos por su campo "grupo". Los grupos que ya existen
  /// en la lista local conservan su nombre, ícono y orden.
  static List<StepGroup> _agrupar(List<(Object?, SmallStep)> pasos) {
    final porGrupo = <String, List<SmallStep>>{};
    final nombres = <String, String>{};

    for (final (grupo, paso) in pasos) {
      if (paso.text.isEmpty) continue;
      final nombre = grupo is String && grupo.trim().isNotEmpty ? grupo.trim() : 'Otros';
      final clave = nombre.toLowerCase();
      nombres.putIfAbsent(clave, () => nombre);
      porGrupo.putIfAbsent(clave, () => []).add(paso);
    }

    final resultado = <StepGroup>[];
    for (final local in stepGroups) {
      final pasosDelGrupo = porGrupo.remove(local.title.toLowerCase());
      if (pasosDelGrupo != null) {
        resultado.add(StepGroup(
          title: local.title,
          description: local.description,
          icon: local.icon,
          steps: pasosDelGrupo,
        ));
      }
    }
    // Grupos nuevos que solo existen en la base de datos.
    for (final entrada in porGrupo.entries) {
      final nombre = nombres[entrada.key]!;
      resultado.add(StepGroup(
        title: nombre[0].toUpperCase() + nombre.substring(1),
        description: '',
        icon: Icons.star_rounded,
        steps: entrada.value,
      ));
    }
    return resultado;
  }
}
