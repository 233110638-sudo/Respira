import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core_theme.dart';

/// Lugar donde se puede recibir atención psicológica.
class PsicologoLugar {
  const PsicologoLugar({
    required this.nombre,
    required this.especialidad,
    required this.direccion,
    required this.horario,
    required this.telefono,
    required this.ubicacion,
    this.esPublico = false,
  });

  final String nombre;
  final String especialidad;
  final String direccion;
  final String horario;
  final String telefono;
  final LatLng ubicacion;
  final bool esPublico;
}

/// IMPORTANTE: mientras sea true se muestra un aviso en pantalla indicando
/// que los datos son de ejemplo. Cuando el equipo verifique los lugares reales
/// (nombre, dirección, teléfono y coordenadas) cámbialo a false.
const bool kDatosPsicologosDeEjemplo = false;

class PsicologosMapaScreen extends StatefulWidget {
  const PsicologosMapaScreen({super.key});

  @override
  State<PsicologosMapaScreen> createState() => _PsicologosMapaScreenState();
}

class _PsicologosMapaScreenState extends State<PsicologosMapaScreen> {
  // Centro aproximado de Tolcayuca, Hidalgo.
  static const LatLng _centroTolcayuca = LatLng(19.9554, -98.9227);

  final MapController _mapController = MapController();
  final Distance _distance = const Distance();

  LatLng? _miUbicacion;
  PsicologoLugar? _seleccionado;
  bool _cargandoUbicacion = false;
  String? _mensajeUbicacion;

  // Lugares tomados de Google Maps (nombre y coordenadas). Falta confirmar
  // teléfono y horario con cada lugar; cuando los tengas, agrégalos aquí.
  static const List<PsicologoLugar> _lugares = [
    PsicologoLugar(
      nombre: 'DIF Tolcayuca',
      especialidad: 'Atención psicológica municipal',
      direccion: 'Tolcayuca, Hgo.',
      horario: 'Horario por confirmar',
      telefono: '',
      ubicacion: LatLng(19.9553597, -98.9226942),
      esPublico: true,
    ),
    PsicologoLugar(
      nombre: 'Consultorio Psicológico',
      especialidad: 'Consulta psicológica',
      direccion: 'Tolcayuca, Hgo.',
      horario: 'Horario por confirmar',
      telefono: '',
      ubicacion: LatLng(19.9581729, -98.9226921),
    ),
    PsicologoLugar(
      nombre: 'Privada María Angélica #116',
      especialidad: 'Psicología',
      direccion: 'Privada María Angélica #116',
      horario: 'Horario por confirmar',
      telefono: '',
      ubicacion: LatLng(19.9491007, -98.9101531),
    ),
    PsicologoLugar(
      nombre: 'Atención psicológica Michele Rodríguez',
      especialidad: 'Atención psicológica',
      direccion: 'Zona de Zempoala / Tolcayuca, Hgo.',
      horario: 'Horario por confirmar',
      telefono: '',
      ubicacion: LatLng(19.8909506, -98.8063917),
    ),
    PsicologoLugar(
      nombre: 'ICE-Psicología',
      especialidad: 'Psicología',
      direccion: 'Hidalgo',
      horario: 'Horario por confirmar',
      telefono: '',
      ubicacion: LatLng(19.8808427, -98.8189885),
    ),
  ];

  late final LatLngBounds _limites =
      LatLngBounds.fromPoints(_lugares.map((l) => l.ubicacion).toList());

  @override
  void initState() {
    super.initState();
    _seleccionado = _lugares.first;
    _obtenerUbicacion();
  }

  Future<void> _obtenerUbicacion() async {
    setState(() {
      _cargandoUbicacion = true;
      _mensajeUbicacion = null;
    });

    try {
      final servicioActivo = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!servicioActivo) {
        setState(() {
          _mensajeUbicacion =
              'Activa tu GPS para calcular la distancia desde tu ubicación.';
          _cargandoUbicacion = false;
        });
        return;
      }

      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (!mounted) return;

      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        setState(() {
          _mensajeUbicacion =
              'Sin permiso de ubicación. Mostrando el mapa centrado en Tolcayuca.';
          _cargandoUbicacion = false;
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _miUbicacion = LatLng(pos.latitude, pos.longitude);
        _cargandoUbicacion = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _mensajeUbicacion =
            'No se pudo obtener tu ubicación. Mostrando Tolcayuca, Hgo.';
        _cargandoUbicacion = false;
      });
    }
  }

  List<PsicologoLugar> get _lugaresOrdenados {
    final referencia = _miUbicacion ?? _centroTolcayuca;
    final copia = List<PsicologoLugar>.from(_lugares);
    copia.sort((a, b) {
      final da = _distance.as(LengthUnit.Meter, referencia, a.ubicacion);
      final db = _distance.as(LengthUnit.Meter, referencia, b.ubicacion);
      return da.compareTo(db);
    });
    return copia;
  }

  String _textoDistancia(LatLng destino) {
    final referencia = _miUbicacion ?? _centroTolcayuca;
    final metros = _distance.as(LengthUnit.Meter, referencia, destino);
    final prefijo = _miUbicacion != null ? 'A ' : 'Desde Tolcayuca: ';
    if (metros < 1000) return '$prefijo${metros.round()} m';
    return '$prefijo${(metros / 1000).toStringAsFixed(1)} km';
  }

  Future<void> _abrir(Uri uri, {LaunchMode mode = LaunchMode.platformDefault}) async {
    final ok = await launchUrl(uri, mode: mode).catchError((_) => false);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir en este dispositivo.')),
      );
    }
  }

  Future<void> _abrirEnGoogleMaps(PsicologoLugar lugar) => _abrir(
        Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=${lugar.ubicacion.latitude},${lugar.ubicacion.longitude}',
        ),
        mode: LaunchMode.externalApplication,
      );

  Future<void> _buscarMasEnMaps() => _abrir(
        Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=psicologos+Tolcayuca+Hidalgo',
        ),
        mode: LaunchMode.externalApplication,
      );

  Future<void> _llamar(String telefono) {
    return _abrir(Uri(scheme: 'tel', path: telefono.trim()));
  }

  void _seleccionar(PsicologoLugar lugar) {
    setState(() => _seleccionado = lugar);
    _mapController.move(lugar.ubicacion, 15.5);
  }

  @override
  Widget build(BuildContext context) {
    final lista = _lugaresOrdenados;

    return Scaffold(
      backgroundColor: AppColors.fondo,
      appBar: AppBar(
        title: const Text(
          'Psicólogos en Tolcayuca',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar mi ubicación',
            onPressed: _cargandoUbicacion ? null : _obtenerUbicacion,
            icon: _cargandoUbicacion
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 270,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCameraFit: CameraFit.bounds(
                      bounds: _limites,
                      padding: const EdgeInsets.all(48),
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.proyecto',
                    ),
                    MarkerLayer(
                      markers: [
                        if (_miUbicacion != null)
                          Marker(
                            point: _miUbicacion!,
                            width: 36,
                            height: 36,
                            child: const Icon(
                              Icons.person_pin_circle,
                              color: Colors.blueAccent,
                              size: 36,
                            ),
                          ),
                        for (final lugar in lista)
                          Marker(
                            point: lugar.ubicacion,
                            width: 44,
                            height: 44,
                            child: GestureDetector(
                              onTap: () => _seleccionar(lugar),
                              child: Icon(
                                Icons.location_on,
                                size: _seleccionado?.nombre == lugar.nombre
                                    ? 42
                                    : 34,
                                color: _seleccionado?.nombre == lugar.nombre
                                    ? AppColors.primarioOscuro
                                    : AppColors.primario,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution('© OpenStreetMap contributors'),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  right: 12,
                  top: 12,
                  child: FloatingActionButton.small(
                    heroTag: 'centrar_tolcayuca',
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primario,
                    tooltip: 'Ver todos los lugares',
                    onPressed: () => _mapController.fitCamera(
                      CameraFit.bounds(
                        bounds: _limites,
                        padding: const EdgeInsets.all(48),
                      ),
                    ),
                    child: const Icon(Icons.center_focus_strong),
                  ),
                ),
              ],
            ),
          ),
          if (kDatosPsicologosDeEjemplo)
            Container(
              width: double.infinity,
              color: AppColors.calidoFondo,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: const Text(
                'Datos de ejemplo: confirma dirección y horario antes de acudir.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textoPrincipal),
              ),
            ),
          if (_mensajeUbicacion != null)
            Container(
              width: double.infinity,
              color: AppColors.primarioClaro,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                _mensajeUbicacion!,
                style: const TextStyle(fontSize: 12.5, color: AppColors.textoPrincipal),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Opciones cercanas en Tolcayuca y alrededores',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textoPrincipal,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _buscarMasEnMaps,
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('Ver más en Maps'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              itemCount: lista.length,
              itemBuilder: (context, index) {
                final lugar = lista[index];
                final activo = _seleccionado?.nombre == lugar.nombre;
                return _LugarCard(
                  lugar: lugar,
                  activo: activo,
                  distancia: _textoDistancia(lugar.ubicacion),
                  onTap: () => _seleccionar(lugar),
                  onComoLlegar: () => _abrirEnGoogleMaps(lugar),
                  onLlamar: lugar.telefono.isEmpty
                      ? null
                      : () => _llamar(lugar.telefono),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LugarCard extends StatelessWidget {
  const _LugarCard({
    required this.lugar,
    required this.activo,
    required this.distancia,
    required this.onTap,
    required this.onComoLlegar,
    required this.onLlamar,
  });

  final PsicologoLugar lugar;
  final bool activo;
  final String distancia;
  final VoidCallback onTap;
  final VoidCallback onComoLlegar;
  final VoidCallback? onLlamar;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: activo ? 3 : 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: activo ? AppColors.primario : AppColors.borde,
          width: activo ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      lugar.nombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.textoPrincipal,
                      ),
                    ),
                  ),
                  if (lugar.esPublico)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primarioClaro,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Público',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primario,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                lugar.especialidad,
                style: const TextStyle(color: AppColors.textoSecundario),
              ),
              const SizedBox(height: 6),
              Text(
                '${lugar.direccion} · $distancia',
                style: const TextStyle(fontSize: 13, color: AppColors.textoPrincipal),
              ),
              Text(
                lugar.horario,
                style: const TextStyle(fontSize: 12.5, color: AppColors.textoSecundario),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: onComoLlegar,
                    icon: const Icon(Icons.directions, size: 18),
                    label: const Text('Cómo llegar'),
                  ),
                  if (onLlamar != null)
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primario,
                      ),
                      onPressed: onLlamar,
                      icon: const Icon(Icons.call, size: 18),
                      label: const Text('Llamar'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
