import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core_theme.dart';
import '../data/auth_service.dart';
import '../data/pasos_store.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';

/// Panel para que un administrador agregue, edite o borre
/// los "Pequeños pasos" de la colección pasos.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key, required this.admin, this.authService});

  final Administrador admin;
  final AuthService? authService;

  CollectionReference<Map<String, dynamic>> get _pasos =>
      FirebaseFirestore.instance.collection('pasos');

  Future<void> _cerrarSesion(BuildContext context) async {
    await (authService ?? AuthService()).cerrarSesion();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  /// Vuelve a leer los pasos para que el resto de la app se actualice.
  void _recargarApp(BuildContext context) => context.read<PasosStore>().cargar();

  Future<void> _editar(BuildContext context, [_PasoAdmin? paso]) async {
    final datos = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _PasoDialog(paso: paso),
    );
    if (datos == null || !context.mounted) return;
    try {
      if (paso == null) {
        await _pasos.add(datos);
      } else {
        await _pasos.doc(paso.id).set(datos);
      }
      if (!context.mounted) return;
      _recargarApp(context);
      _avisar(context, paso == null ? 'Paso agregado.' : 'Paso actualizado.');
    } catch (e) {
      if (context.mounted) _avisar(context, _mensajeDeError(e));
    }
  }

  Future<void> _borrar(BuildContext context, _PasoAdmin paso) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Borrar paso'),
        content: Text('¿Seguro que quieres borrar "${paso.texto}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.alerta),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !context.mounted) return;
    try {
      await _pasos.doc(paso.id).delete();
      if (!context.mounted) return;
      _recargarApp(context);
      _avisar(context, 'Paso borrado.');
    } catch (e) {
      if (context.mounted) _avisar(context, _mensajeDeError(e));
    }
  }

  static void _avisar(BuildContext context, String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto), behavior: SnackBarBehavior.floating),
    );
  }

  static String _mensajeDeError(Object e) {
    if (e is FirebaseException && e.code == 'permission-denied') {
      return 'No tienes permiso para hacer cambios. Revisa las reglas de Firestore.';
    }
    return 'No se pudo guardar el cambio. Intenta de nuevo.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondo,
      appBar: AppBar(
        backgroundColor: AppColors.fondo,
        elevation: 0,
        foregroundColor: AppColors.textoPrincipal,
        title: const Text(
          'Panel de administración',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Abrir la app',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WelcomeScreen()),
            ),
            icon: const Icon(Icons.spa_rounded),
          ),
          TextButton.icon(
            onPressed: () => _cerrarSesion(context),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Cerrar sesión'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editar(context),
        backgroundColor: AppColors.primario,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Agregar paso'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 96),
        children: [
          _AdminCard(admin: admin),
          const SizedBox(height: 22),
          const Text(
            'Pequeños pasos',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textoPrincipal,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Los cambios se ven en la app la próxima vez que se carguen los pasos.',
            style: TextStyle(fontSize: 13, color: AppColors.textoSecundario),
          ),
          const SizedBox(height: 14),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _pasos.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const _Aviso(
                  icono: Icons.cloud_off_rounded,
                  texto: 'No se pudieron leer los pasos de la base de datos.',
                );
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final pasos = [
                for (final doc in snapshot.data!.docs) _PasoAdmin.fromDoc(doc.id, doc.data()),
              ]..sort((a, b) {
                  final grupo = a.grupo.toLowerCase().compareTo(b.grupo.toLowerCase());
                  return grupo != 0 ? grupo : a.texto.compareTo(b.texto);
                });
              if (pasos.isEmpty) {
                return const _Aviso(
                  icono: Icons.inbox_rounded,
                  texto: 'Todavía no hay pasos. Agrega el primero.',
                );
              }
              return Column(
                children: [
                  for (final paso in pasos) ...[
                    _PasoTile(
                      paso: paso,
                      onEditar: () => _editar(context, paso),
                      onBorrar: () => _borrar(context, paso),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Un documento de la colección pasos, tal como se edita en el panel.
class _PasoAdmin {
  const _PasoAdmin({
    required this.id,
    required this.texto,
    required this.grupo,
    required this.minutos,
    required this.imagenUrl,
  });

  factory _PasoAdmin.fromDoc(String id, Map<String, dynamic> data) {
    String texto(Object? valor) => valor is String ? valor.trim() : '';
    final minutos = data['minutos'];
    return _PasoAdmin(
      id: id,
      texto: texto(data['texto']),
      grupo: texto(data['grupo']),
      minutos: minutos is num ? minutos.round() : 1,
      imagenUrl: texto(data['imagenUrl']),
    );
  }

  final String id;
  final String texto;
  final String grupo;
  final int minutos;
  final String imagenUrl;
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({required this.admin});

  final Administrador admin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarioClaro,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primario,
            child: Icon(Icons.admin_panel_settings_rounded, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hola, ${admin.nombre}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textoPrincipal,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${admin.correo} · ${admin.rol}',
                  style: const TextStyle(fontSize: 13, color: AppColors.textoSecundario),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PasoTile extends StatelessWidget {
  const _PasoTile({required this.paso, required this.onEditar, required this.onBorrar});

  final _PasoAdmin paso;
  final VoidCallback onEditar;
  final VoidCallback onBorrar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borde),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paso.texto.isEmpty ? '(sin texto)' : paso.texto,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textoPrincipal,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${paso.grupo.isEmpty ? 'Sin grupo' : paso.grupo} · ${paso.minutos} min · id: ${paso.id}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Editar',
            onPressed: onEditar,
            icon: const Icon(Icons.edit_rounded, color: AppColors.primario),
          ),
          IconButton(
            tooltip: 'Borrar',
            onPressed: onBorrar,
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.alerta),
          ),
        ],
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(icono, size: 36, color: AppColors.textoSecundario),
          const SizedBox(height: 8),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textoSecundario),
          ),
        ],
      ),
    );
  }
}

/// Formulario para crear o editar un paso.
/// Devuelve los campos listos para guardarse en Firestore.
class _PasoDialog extends StatefulWidget {
  const _PasoDialog({this.paso});

  final _PasoAdmin? paso;

  @override
  State<_PasoDialog> createState() => _PasoDialogState();
}

class _PasoDialogState extends State<_PasoDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _texto = TextEditingController(text: widget.paso?.texto ?? '');
  late final _grupo = TextEditingController(text: widget.paso?.grupo ?? '');
  late final _minutos = TextEditingController(text: '${widget.paso?.minutos ?? 5}');
  late final _imagen = TextEditingController(text: widget.paso?.imagenUrl ?? '');

  static const _gruposSugeridos = [
    'Mover el cuerpo',
    'Cuidarte',
    'Conectar',
    'Lograr algo pequeño',
  ];

  @override
  void dispose() {
    _texto.dispose();
    _grupo.dispose();
    _minutos.dispose();
    _imagen.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, <String, dynamic>{
      'texto': _texto.text.trim(),
      'grupo': _grupo.text.trim(),
      'minutos': int.parse(_minutos.text.trim()),
      'imagenUrl': _imagen.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.paso == null ? 'Agregar paso' : 'Editar paso'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _texto,
                  decoration: const InputDecoration(labelText: 'Texto del paso'),
                  maxLines: 2,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Escribe el texto del paso' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _grupo,
                  decoration: const InputDecoration(labelText: 'Grupo'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Escribe o elige un grupo' : null,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final grupo in _gruposSugeridos)
                      ActionChip(
                        label: Text(grupo),
                        onPressed: () => setState(() => _grupo.text = grupo),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _minutos,
                  decoration: const InputDecoration(labelText: 'Minutos'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    final n = int.tryParse(v?.trim() ?? '');
                    if (n == null || n < 1 || n > 120) return 'Entre 1 y 120 minutos';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _imagen,
                  decoration: const InputDecoration(
                    labelText: 'URL de imagen (opcional)',
                  ),
                  keyboardType: TextInputType.url,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _guardar,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primario,
            foregroundColor: Colors.white,
          ),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
