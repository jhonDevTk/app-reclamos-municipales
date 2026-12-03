import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 's3_nuevo_reclamo.dart';
import 's4_mapa.dart';
import 's6_filtros.dart';
import 's7_detalles.dart';
import 's8_actualizar.dart';
import 's9_notificaciones.dart';
import 's10_perfil.dart';

class ListaReclamosScreen extends StatefulWidget {
  final String? filtroCategoriaInicial;
  final String? filtroEstadoInicial;

  const ListaReclamosScreen({
    super.key,
    this.filtroCategoriaInicial,
    this.filtroEstadoInicial,
  });

  @override
  State<ListaReclamosScreen> createState() => _ListaReclamosScreenState();
}

class _ListaReclamosScreenState extends State<ListaReclamosScreen> {
  final Color _azul = const Color(0xFF0B57A4);
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _reclamos = [];
  String _categoriaSeleccionada = 'Todos';
  String? _estadoSeleccionado;
  bool _cargando = true;
  String? _error;

  final List<String> _categoriasFiltro = const [
    'Todos',
    'Alumbrado',
    'Limpieza',
    'Seguridad',
    'Pistas y veredas',
    'Áreas verdes',
    'Otros',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.filtroCategoriaInicial != null &&
        widget.filtroCategoriaInicial!.trim().isNotEmpty) {
      _categoriaSeleccionada = widget.filtroCategoriaInicial!.trim();
    }
    if (widget.filtroEstadoInicial != null &&
        widget.filtroEstadoInicial!.trim().isNotEmpty) {
      _estadoSeleccionado = widget.filtroEstadoInicial!.trim();
    }
    _cargarReclamos();
  }

  Future<void> _cargarReclamos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final data = await _supabase
          .from('reclamos')
          .select()
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        _reclamos = List<Map<String, dynamic>>.from(data);
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error al cargar reclamos: $e';
        _cargando = false;
      });
    }
  }

  List<Map<String, dynamic>> get _reclamosFiltrados {
    return _reclamos.where((r) {
      final cat = (r['categoria'] ?? '').toString().toLowerCase();
      final tit = (r['titulo'] ?? '').toString().toLowerCase();
      final est = (r['estado'] ?? '').toString().toLowerCase();

      final cumpleCategoria = _categoriaSeleccionada == 'Todos' ||
          cat.contains(_categoriaSeleccionada.toLowerCase()) ||
          tit.contains(_categoriaSeleccionada.toLowerCase());

      final cumpleEstado = _estadoSeleccionado == null ||
          _estadoSeleccionado == 'Todos' ||
          est.contains(_estadoSeleccionado!.toLowerCase());

      return cumpleCategoria && cumpleEstado;
    }).toList();
  }

  void _irAVentana(String ruta) {
    Widget destino;
    switch (ruta) {
      case 's3':
        destino = const NuevoReclamoScreen();
        break;
      case 's4':
        destino = const MapaScreen();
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
    ).then((_) => _cargarReclamos());
  }

  IconData _iconoCategoria(String? categoria, String? titulo) {
    final texto = '${categoria ?? ''} ${titulo ?? ''}'.toLowerCase();
    if (texto.contains('alumbrado') || texto.contains('luz')) {
      return Icons.lightbulb_outline;
    }
    if (texto.contains('limpieza') || texto.contains('basura')) {
      return Icons.delete_outline;
    }
    if (texto.contains('pista') || texto.contains('vereda')) {
      return Icons.alt_route;
    }
    if (texto.contains('seguridad')) {
      return Icons.shield_outlined;
    }
    if (texto.contains('verde') || texto.contains('parque')) {
      return Icons.park_outlined;
    }
    return Icons.campaign_outlined;
  }

  Color _colorEstado(String? estado) {
    switch ((estado ?? '').toLowerCase()) {
      case 'registrado':
        return const Color(0xFFF5D76E);
      case 'en atención':
      case 'en atencion':
        return const Color(0xFF1982C4);
      case 'derivado':
        return const Color(0xFF8367C7);
      case 'solucionado':
        return const Color(0xFF16A34A);
      case 'cerrado':
      case 'rechazado':
        return const Color(0xFFB0C4D8);
      default:
        return const Color(0xFFF5D76E);
    }
  }

  Color _colorTextoEstado(String? estado) {
    final e = (estado ?? '').toLowerCase();
    if (e == 'registrado' || e == 'cerrado' || e.isEmpty) {
      return const Color(0xFF1E293B);
    }
    return Colors.white;
  }

  String _formatearFecha(dynamic raw) {
    if (raw == null) return 'Sin fecha';
    final dt = DateTime.tryParse(raw.toString())?.toLocal();
    if (dt == null) return raw.toString();

    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year;
    final esPm = dt.hour >= 12;
    final hora12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final hh = hora12.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final sufijo = esPm ? 'p. m.' : 'a. m.';

    return '$dd/$mm/$yyyy - $hh:$min $sufijo';
  }

  Future<void> _mostrarOpcionesReclamo(Map<String, dynamic> reclamo) async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(Icons.visibility_outlined, color: _azul),
                  title: const Text('Ver detalles del reclamo (Ventana 7)'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _irAVentana('s7');
                  },
                ),
                ListTile(
                  leading: Icon(Icons.edit_note, color: _azul),
                  title: const Text('Modificar / Actualizar estado (Ventana 8)'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _irAVentana('s8');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lista = _reclamosFiltrados;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      appBar: AppBar(
        backgroundColor: _azul,
        foregroundColor: Colors.white,
        title: const Text(
          'Mis Reclamos',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt),
            tooltip: 'Filtros avanzados',
            onPressed: () => _irAVentana('s6'),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: Colors.white),
            onSelected: _irAVentana,
            itemBuilder: (context) => const [
              PopupMenuItem(value: 's3', child: Text('3. Nuevo Reclamo')),
              PopupMenuItem(value: 's4', child: Text('4. Mapa')),
              PopupMenuItem(value: 's6', child: Text('6. Filtros')),
              PopupMenuItem(value: 's7', child: Text('7. Detalles')),
              PopupMenuItem(value: 's8', child: Text('8. Actualizar')),
              PopupMenuItem(value: 's9', child: Text('9. Notificaciones')),
              PopupMenuItem(value: 's10', child: Text('10. Perfil')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _azul,
        foregroundColor: Colors.white,
        onPressed: () => _irAVentana('s3'),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 58,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              scrollDirection: Axis.horizontal,
              itemCount: _categoriasFiltro.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = _categoriasFiltro[index];
                final activo = cat == _categoriaSeleccionada;
                return ChoiceChip(
                  label: Text(
                    cat,
                    style: TextStyle(
                      color: activo ? Colors.white : const Color(0xFF1E293B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  selected: activo,
                  selectedColor: _azul,
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  onSelected: (_) {
                    setState(() => _categoriaSeleccionada = cat);
                  },
                );
              },
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _cargarReclamos,
                                child: const Text('Reintentar'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : lista.isEmpty
                        ? RefreshIndicator(
                            onRefresh: _cargarReclamos,
                            child: ListView(
                              children: const [
                                SizedBox(height: 120),
                                Center(
                                  child: Text(
                                    'No hay reclamos registrados en esta categoría.',
                                    style: TextStyle(color: Colors.black54),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _cargarReclamos,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(14, 4, 14, 80),
                              itemCount: lista.length,
                              itemBuilder: (context, index) {
                                final r = lista[index];
                                final titulo =
                                    (r['titulo'] ?? 'Sin título').toString();
                                final direccion = (r['direccion'] ??
                                        'Ubicación no especificada')
                                    .toString();
                                final estado =
                                    (r['estado'] ?? 'Registrado').toString();
                                final codigo =
                                    (r['codigo_reclamo'] ?? '').toString();

                                return Card(
                                  color: Colors.white,
                                  elevation: 1.5,
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => _mostrarOpcionesReclamo(r),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        children: [
                                          Row(
                                            children: [
                                              Icon(
                                                _iconoCategoria(
                                                  r['categoria']?.toString(),
                                                  titulo,
                                                ),
                                                size: 30,
                                                color: const Color(0xFF0F172A),
                                              ),
                                              const SizedBox(width: 14),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      codigo.isNotEmpty
                                                          ? '$titulo ($codigo)'
                                                          : titulo,
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color:
                                                            Color(0xFF0F172A),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      direccion,
                                                      style: const TextStyle(
                                                        fontSize: 13,
                                                        color: Colors.black54,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      _formatearFecha(
                                                          r['created_at']),
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: Colors.black45,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const Icon(
                                                Icons.chevron_right,
                                                color: Colors.black54,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _colorEstado(estado),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              estado,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                                color:
                                                    _colorTextoEstado(estado),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}