import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Datos del administrador que inició sesión.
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

/// Error con un mensaje listo para mostrarse en pantalla.
class AuthException implements Exception {
  const AuthException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Inicio de sesión de administradores con correo y contraseña.
///
/// Además de que la cuenta exista en Firebase Authentication, debe
/// haber un documento en "administradores" cuyo id sea el UID del
/// usuario y con el campo activo en true.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _authOverride = auth,
        _dbOverride = firestore;

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _dbOverride;

  // Se piden hasta que se usan, para no fallar si Firebase no arrancó.
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  Future<Administrador> iniciarSesion(String correo, String contrasena) async {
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

    try {
      final doc = await _db.collection('administradores').doc(usuario.uid).get();
      final datos = doc.data();
      if (datos == null || datos['activo'] != true) {
        throw const AuthException('Esta cuenta no tiene acceso de administrador.');
      }
      return Administrador(
        uid: usuario.uid,
        nombre: _texto(datos['nombre'], usuario.email ?? 'Administrador'),
        correo: _texto(datos['correo'], usuario.email ?? ''),
        rol: _texto(datos['rol'], 'admin'),
      );
    } catch (e) {
      // Si no es administrador, no se deja la sesión abierta.
      await _auth.signOut();
      if (e is AuthException) rethrow;
      throw const AuthException('Esta cuenta no tiene acceso de administrador.');
    }
  }

  Future<void> cerrarSesion() => _auth.signOut();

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
      case 'too-many-requests':
        return 'Demasiados intentos. Espera unos minutos e intenta de nuevo.';
      case 'network-request-failed':
        return 'No hay conexión a internet.';
      case 'operation-not-allowed':
        return 'El inicio de sesión con correo no está activado en Firebase.';
      default:
        return 'No se pudo iniciar sesión. Intenta de nuevo.';
    }
  }
}
