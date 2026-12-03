import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 's4_mapa.dart';
import 's5_lista_reclamos.dart';
import 's6_filtros.dart';
import 's7_detalles.dart';
import 's8_actualizar.dart';
import 's9_notificaciones.dart';
import 's10_perfil.dart';

class NuevoReclamoScreen extends StatefulWidget {
  const NuevoReclamoScreen({super.key});

  @override
  State<NuevoReclamoScreen> createState() => _NuevoReclamoScreenState();
}

class _NuevoReclamoScreenState extends State<NuevoReclamoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();
  final SupabaseClient _supabase = Supabase.instance.client;

  String? _categoria;
  String _ubicacion = 'No seleccionada';
  double? _latitud;
  double? _longitud;
  bool _guardando = false;

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  void _irAVentana(String ruta) {
    Widget destino;
    switch (ruta) {
      case 's4':
        destino = const MapaScreen();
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

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => destino),
    );
  }

  Future<void> _seleccionarUbicacion() async {
    final resultado = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => const MapaScreen(),
      ),
    );

    if (!mounted || resultado == null) return;

    setState(() {
      _ubicacion = resultado['direccion']?.toString() ?? 'Ubicación marcada';
      _latitud = resultado['latitud'] as double?;
      _longitud = resultado['longitud'] as double?;
    });
  }

  Future<void> _registrarReclamo() async {
    if (!_formKey.currentState!.validate()) return;

    if (_ubicacion == 'No seleccionada') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes seleccionar la ubicación en el mapa'),
        ),
      );
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirmar reclamo'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Revisa los datos antes de enviar:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text('Título: ${_tituloController.text.trim()}'),
                const SizedBox(height: 6),
                Text('Categoría: ${_categoria ?? ''}'),
                const SizedBox(height: 6),
                Text('Descripción: ${_descripcionController.text.trim()}'),
                const SizedBox(height: 6),
                Text('Ubicación: $_ubicacion'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Editar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmar != true) return;

    setState(() => _guardando = true);

    try {
      final codigo =
          '#RM-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

      await _supabase.from('reclamos').insert({
        'codigo_reclamo': codigo,
        'titulo': _tituloController.text.trim(),
        'categoria': _categoria,
        'descripcion': _descripcionController.text.trim(),
        'direccion': _ubicacion,
        'latitud': _latitud,
        'longitud': _longitud,
        'estado': 'Registrado',
      });

      if (!mounted) return;
      setState(() {
        _guardando = false;
        _tituloController.clear();
        _descripcionController.clear();
        _categoria = null;
        _ubicacion = 'No seleccionada';
        _latitud = null;
        _longitud = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reclamo $codigo registrado y enviado a notificaciones'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar en Supabase: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F8FA),
      appBar: AppBar(
        title: const Text(
          'Nuevo Reclamo',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF123D69),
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
              PopupMenuItem(value: 's4', child: Text('4. Mapa')),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Registrar un reclamo',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF123D69),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Título del reclamo',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _tituloController,
                decoration: const InputDecoration(
                  hintText: 'Ej. Alumbrado público dañado',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.edit),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Ingresa el título'
                    : null,
              ),
              const SizedBox(height: 18),
              const Text(
                'Categoría',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _categoria,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Selecciona una categoría',
                  prefixIcon: Icon(Icons.category),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: const [
                  'Alumbrado público',
                  'Limpieza pública',
                  'Pistas y veredas',
                  'Seguridad ciudadana',
                  'Áreas verdes',
                  'Otros',
                ].map((item) {
                  return DropdownMenuItem<String>(
                    value: item,
                    child: Text(item),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _categoria = value),
                validator: (value) =>
                    value == null ? 'Selecciona una categoría' : null,
              ),
              const SizedBox(height: 18),
              const Text(
                'Descripción',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descripcionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Describe el problema...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Ingresa una descripción'
                    : null,
              ),
              const SizedBox(height: 18),
              const Text(
                'Ubicación del reclamo',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _seleccionarUbicacion,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Abrir mapa y marcar ubicación'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _ubicacion == 'No seleccionada'
                        ? Colors.grey.shade300
                        : Colors.teal,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: _ubicacion == 'No seleccionada'
                          ? Colors.grey
                          : Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _ubicacion,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (_latitud != null && _longitud != null)
                            Text(
                              'Lat: ${_latitud!.toStringAsFixed(5)} · Lng: ${_longitud!.toStringAsFixed(5)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _guardando ? null : _registrarReclamo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF123D69),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(16),
                  ),
                  child: _guardando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Registrar reclamo',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}