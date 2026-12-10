import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Datos de un administrador.
/// Vienen del documento administradores/{uid} de Firestore.
class Administrador {
  const Administrador({
    required this.uid,
    required this.nombre,
    required this.correo,
    required this.rol,
  });

  final String uid;
  final String nombre;
  final String correo;
  final String rol;
}

/// La persona que inició sesión. Si además es administrador,
/// [admin] trae sus datos.
class Sesion {
  const Sesion({
    required this.uid,
    required this.nombre,
    required this.correo,
    this.admin,
  });

  final String uid;
  final String nombre;
  final String correo;
  final Administrador? admin;

  bool get esAdmin => admin != null;
}

/// Error con un mensaje listo para mostrarse en pantalla.
class AuthException implements Exception {
  const AuthException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Registro e inicio de sesión con correo y contraseña
/// (Firebase Authentication).
///
/// Los usuarios se guardan en la colección "usuarios". Un usuario es
/// administrador si existe administradores/{uid} con activo en true.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _authOverride = auth,
        _dbOverride = firestore;

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _dbOverride;

  // Se piden hasta que se usan, para no fallar si Firebase no arrancó.
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  /// true si hay una sesión guardada, false si no la hay y null si
  /// Firebase no está disponible (por ejemplo, sin configuración).
  Future<bool?> haySesion() async {
    try {
      final usuario = await _auth
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 5), onTimeout: () => _auth.currentUser);
      return usuario != null;
    } catch (e) {
      debugPrint('Firebase Authentication no está disponible: $e');
      return null;
    }
  }

  /// Avisa cada vez que se abre (true) o se cierra (false) la sesión.
  /// Si Firebase no está disponible, siempre es false.
  Stream<bool> get sesionAbierta {
    try {
      return _auth.authStateChanges().map((usuario) => usuario != null);
    } catch (_) {
      return Stream.value(false);
    }
  }

  /// Nombre de quien tiene la sesión abierta, si se conoce.
  String? get nombreActual {
    try {
      final nombre = _auth.currentUser?.displayName?.trim();
      return (nombre == null || nombre.isEmpty) ? null : nombre;
    } catch (_) {
      return null;
    }
  }

  Future<Sesion> iniciarSesion(String correo, String contrasena) async {
    final User? usuario;
    try {
      final credencial = await _auth.signInWithEmailAndPassword(
        email: correo.trim(),
        password: contrasena,
      );
      usuario = credencial.user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mensajeDeError(e.code));
    } catch (_) {
      throw const AuthException(
        'No se pudo conectar. Revisa tu conexión a internet.',
      );
    }
    if (usuario == null) {
      throw const AuthException('No se pudo iniciar sesión. Intenta de nuevo.');
    }
    return _sesionDe(usuario);
  }

  Future<Sesion> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    final User? usuario;
    try {
      final credencial = await _auth.createUserWithEmailAndPassword(
        email: correo.trim(),
        password: contrasena,
      );
      usuario = credencial.user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mensajeDeError(e.code));
    } catch (_) {
      throw const AuthException(
        'No se pudo conectar. Revisa tu conexión a internet.',
      );
    }
    if (usuario == null) {
      throw const AuthException('No se pudo crear la cuenta. Intenta de nuevo.');
    }

    // El perfil es secundario: si no se guarda, la cuenta sí queda creada.
    try {
      await usuario.updateDisplayName(nombre.trim());
      await _db.collection('usuarios').doc(usuario.uid).set({
        'nombre': nombre.trim(),
        'correo': correo.trim(),
        'creado': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('No se pudo guardar el perfil del usuario: $e');
    }

    return Sesion(uid: usuario.uid, nombre: nombre.trim(), correo: correo.trim());
  }

  Future<void> cerrarSesion() async {
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('No se pudo cerrar la sesión: $e');
    }
  }

  /// Arma la sesión y revisa si el usuario es administrador.
  Future<Sesion> _sesionDe(User usuario) async {
    final correo = usuario.email ?? '';
    final nombre = _texto(usuario.displayName, correo);
    Administrador? admin;
    try {
      final doc = await _db.collection('administradores').doc(usuario.uid).get();
      final datos = doc.data();
      if (datos != null && datos['activo'] == true) {
        admin = Administrador(
          uid: usuario.uid,
          nombre: _texto(datos['nombre'], nombre),
          correo: _texto(datos['correo'], correo),
          rol: _texto(datos['rol'], 'admin'),
        );
      }
    } catch (e) {
      // Si no se puede leer, se entra como usuario normal.
      debugPrint('No se pudo revisar si es administrador: $e');
    }
    return Sesion(uid: usuario.uid, nombre: nombre, correo: correo, admin: admin);
  }

  static String _texto(Object? valor, String siVacio) =>
      valor is String && valor.trim().isNotEmpty ? valor.trim() : siVacio;

  static String _mensajeDeError(String codigo) {
    switch (codigo) {
      case 'invalid-email':
        return 'El correo no es válido.';
      case 'user-disabled':
        return 'Esta cuenta está deshabilitada.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Correo o contraseña incorrectos.';
      case 'email-already-in-use':
        return 'Ya existe una cuenta con ese correo. Inicia sesión.';
      case 'weak-password':
        return 'La contraseña debe tener al menos 6 caracteres.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera unos minutos e intenta de nuevo.';
      case 'network-request-failed':
        return 'No hay conexión a internet.';
      case 'operation-not-allowed':
        return 'El inicio de sesión con correo no está activado en Firebase.';
      default:
        return 'No se pudo completar. Intenta de nuevo.';
    }
  }
}
