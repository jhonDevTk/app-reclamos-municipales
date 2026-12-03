import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 's3_nuevo_reclamo.dart';
import 's5_lista_reclamos.dart';
import 's6_filtros.dart';
import 's7_detalles.dart';
import 's8_actualizar.dart';
import 's9_notificaciones.dart';
import 's10_perfil.dart';

class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  final Color _azul = const Color(0xFF123D69);
  final MapController _mapController = MapController();

  // Coordenada inicial: San Juan de Lurigancho, Lima
  LatLng _puntoSeleccionado = const LatLng(-11.9885, -77.0050);
  final TextEditingController _referenciaController = TextEditingController(
    text: 'Av. Próceres de la Independencia, SJL',
  );

  @override
  void dispose() {
    _referenciaController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _irAVentana(String ruta) {
    Widget destino;
    switch (ruta) {
      case 's3':
        destino = const NuevoReclamoScreen();
        break;
      case 's5':
        destino = const ListaReclamosScreen();
        break;
      case 's6':
        destino = const FiltrosScreen();
        break;
      case 's7':
        destino = const DetallesScreen();
        break;
      case 's8':
        destino = const ActualizarScreen();
        break;
      case 's9':
        destino = const NotificacionesScreen();
        break;
      case 's10':
        destino = const PerfilScreen();
        break;
      default:
        return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => destino));
  }

  void _confirmarUbicacion() {
    final ref = _referenciaController.text.trim();
    final textoFinal = ref.isNotEmpty
        ? ref
        : 'Lat: ${_puntoSeleccionado.latitude.toStringAsFixed(5)}, Lng: ${_puntoSeleccionado.longitude.toStringAsFixed(5)}';

    Navigator.pop(context, {
      'direccion': textoFinal,
      'latitud': _puntoSeleccionado.latitude,
      'longitud': _puntoSeleccionado.longitude,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F8FA),
      appBar: AppBar(
        title: const Text(
          'Seleccionar ubicación',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: _azul,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: Colors.white),
            color: const Color(0xFFF0F8FA),
            onSelected: _irAVentana,
            itemBuilder: (context) => const [
              PopupMenuItem(value: 's3', child: Text('3. Nuevo Reclamo')),
              PopupMenuItem(value: 's5', child: Text('5. Lista de Reclamos')),
              PopupMenuItem(value: 's6', child: Text('6. Filtros')),
              PopupMenuItem(value: 's7', child: Text('7. Detalles')),
              PopupMenuItem(value: 's8', child: Text('8. Actualizar')),
              PopupMenuItem(value: 's9', child: Text('9. Notificaciones')),
              PopupMenuItem(value: 's10', child: Text('10. Perfil')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Toca en el mapa para marcar el punto exacto',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _azul,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Coordenadas: ${_puntoSeleccionado.latitude.toStringAsFixed(5)}, ${_puntoSeleccionado.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _puntoSeleccionado,
                    initialZoom: 15.5,
                    onTap: (tapPosition, point) {
                      setState(() {
                        _puntoSeleccionado = point;
                        _referenciaController.text =
                            'Punto en mapa (${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)})';
                      });
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.certus.reclamos_municipales',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _puntoSeleccionado,
                          width: 48,
                          height: 48,
                          child: const Icon(
                            Icons.location_pin,
                            color: Colors.red,
                            size: 46,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: Column(
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'zoom_in',
                        backgroundColor: Colors.white,
                        foregroundColor: _azul,
                        onPressed: () {
                          _mapController.move(
                            _mapController.camera.center,
                            _mapController.camera.zoom + 1,
                          );
                        },
                        child: const Icon(Icons.add),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'zoom_out',
                        backgroundColor: Colors.white,
                        foregroundColor: _azul,
                        onPressed: () {
                          _mapController.move(
                            _mapController.camera.center,
                            _mapController.camera.zoom - 1,
                          );
                        },
                        child: const Icon(Icons.remove),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 6,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  controller: _referenciaController,
                  decoration: const InputDecoration(
                    labelText: 'Dirección o referencia del lugar',
                    prefixIcon: Icon(Icons.place_outlined),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _confirmarUbicacion,
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text(
                      'CONFIRMAR UBICACIÓN',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _azul,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}