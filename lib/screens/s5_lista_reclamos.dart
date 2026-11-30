import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 's3_nuevo_reclamo.dart';
import 's4_mapa.dart';
import 's6_filtros.dart';
import 's7_detalles.dart';
import 's8_actualizar.dart';
import 's9_notificaciones.dart';
import 's10_perfil.dart';

// PANTALLA 5: Lista de reclamos ("Mis Reclamos") — conectada a Supabase
// Tabla real "reclamos": id, created_at, titulo, estado
// (otros campos opcionales se usan si existen: categoria, ubicacion_referencia, etc.)
class ListaReclamosScreen extends StatefulWidget {
  const ListaReclamosScreen({super.key});

  @override
  State<ListaReclamosScreen> createState() => _ListaReclamosScreenState();
}

class _ListaReclamosScreenState extends State<ListaReclamosScreen> {
  final _supabase = Supabase.instance.client;

  // Colores sacados del diseño
  static const Color azulBarra = Color(0xFF0058AA);
  static const Color azulChip = Color(0xFF066AC6);
  static const Color fondo = Color(0xFFF3F8FE);
  static const Color azulTexto = Color(0xFF101928);
  static const Color grisTexto = Color(0xFF575A61);
  static const Color colorIcono = Color(0xFF0B1A3A);

  // Categoría seleccionada arriba (chips)
  String categoriaElegida = 'Todos';

  final List<String> categorias = [
    'Todos',
    'Alumbrado',
    'Limpieza',
    'Seguridad',
    'Vías',
    'Ruido',
  ];

  // Datos reales desde Supabase
  List<Map<String, dynamic>> _reclamos = [];
  bool _cargando = true;
  String? _error;

  // Filtros que llegan desde la ventana 6
  List<String>? _categoriasFiltro;
  List<String>? _estadosFiltro;

  @override
  void initState() {
    super.initState();
    _cargarReclamos();
  }

  Future<void> _cargarReclamos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final filas = List<Map<String, dynamic>>.from(
        await _supabase.from('reclamos').select(),
      );

      // Más recientes primero (created_at)
      filas.sort((a, b) {
        final fa = DateTime.tryParse('${a['created_at']}') ?? DateTime(2000);
        final fb = DateTime.tryParse('${b['created_at']}') ?? DateTime(2000);
        return fb.compareTo(fa);
      });

      if (!mounted) return;
      setState(() {
        _reclamos = filas;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar los reclamos: $e';
        _cargando = false;
      });
    }
  }

  // ---------- Helpers según esquema real ----------

  /// Infere categoría desde el campo categoria (si existe) o desde el título.
  String _categoriaCorta(Map<String, dynamic> r) {
    final raw = (r['categoria'] ?? r['titulo'] ?? '').toString().toLowerCase();
    if (raw.contains('alumbrado') || raw.contains('luz') || raw.contains('poste')) {
      return 'Alumbrado';
    }
    if (raw.contains('limpieza') || raw.contains('basura') || raw.contains('residuo')) {
      return 'Limpieza';
    }
    if (raw.contains('seguridad') || raw.contains('robo') || raw.contains('vigil')) {
      return 'Seguridad';
    }
    if (raw.contains('vía') ||
        raw.contains('via') ||
        raw.contains('pista') ||
        raw.contains('vereda') ||
        raw.contains('bache') ||
        raw.contains('avenida') ||
        raw.contains('calle')) {
      return 'Vías';
    }
    if (raw.contains('ruido') || raw.contains('sonido')) return 'Ruido';
    if (raw.contains('parque') || raw.contains('jardín') || raw.contains('jardin')) {
      return 'Parques';
    }
    if (r['categoria'] != null && r['categoria'].toString().trim().isNotEmpty) {
      return r['categoria'].toString();
    }
    return 'Otros';
  }

  String _claveCategoria(Map<String, dynamic> r) {
    final c = _categoriaCorta(r).toLowerCase();
    if (c.contains('alumbrado')) return 'alumbrado';
    if (c.contains('limpieza')) return 'limpieza';
    if (c.contains('seguridad')) return 'seguridad';
    if (c.contains('vía') || c.contains('via') || c == 'vías' || c == 'vias') return 'vias';
    if (c.contains('parque')) return 'parques';
    if (c.contains('ruido')) return 'ruido';
    return 'otros';
  }

  String _tituloDe(Map<String, dynamic> r) =>
      (r['titulo'] ?? 'Reclamo #${r['id']}').toString();

  String _ubicacionDe(Map<String, dynamic> r) =>
      (r['ubicacion_referencia'] ?? r['direccion'] ?? r['titulo'] ?? 'Sin ubicación')
          .toString();

  String _estadoDe(Map<String, dynamic> r) =>
      (r['estado'] ?? 'Pendiente').toString();

  String _formatoFecha(dynamic valor) {
    final f = valor == null ? null : DateTime.tryParse(valor.toString())?.toLocal();
    if (f == null) return '-';
    final h = f.hour;
    final m = f.minute.toString().padLeft(2, '0');
    final ampm = h >= 12 ? 'p. m.' : 'a. m.';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year} - ${h12.toString().padLeft(2, '0')}:$m $ampm';
  }

  /// Compara estado de la BD con los chips de la ventana 6.
  /// BD real: Pendiente, En proceso, Atendido, Rechazado (y variantes).
  bool _estadoCoincide(String estadoDb, List<String> estadosMarcados) {
    if (estadosMarcados.isEmpty) return true;
    final e = estadoDb.toLowerCase().trim();

    for (final m in estadosMarcados) {
      final mm = m.toLowerCase();
      // Registrado / Pendiente
      if (mm == 'registrado' &&
          (e == 'registrado' || e == 'pendiente' || e.contains('registr'))) {
        return true;
      }
      // En Proceso
      if (mm == 'en proceso' &&
          (e.contains('proceso') ||
              e.contains('atención') ||
              e.contains('atencion') ||
              e == 'en proceso')) {
        return true;
      }
      // Solucionado / Atendido
      if (mm == 'solucionado' &&
          (e.contains('solucion') || e.contains('atendido') || e == 'solucionado')) {
        return true;
      }
      // En espera / Derivado / Rechazado
      if (mm == 'en espera' &&
          (e.contains('espera') ||
              e.contains('derivado') ||
              e.contains('rechaz') ||
              e == 'en espera')) {
        return true;
      }
      if (e == mm) return true;
    }
    return false;
  }

  List<Map<String, dynamic>> get _listaFiltrada {
    var lista = List<Map<String, dynamic>>.from(_reclamos);

    // Chip de categoría (barra superior) — infiere desde título/categoria
    if (categoriaElegida != 'Todos') {
      lista = lista.where((r) => _categoriaCorta(r) == categoriaElegida).toList();
    }

    // Filtros de la ventana 6 (categorías)
    if (_categoriasFiltro != null && _categoriasFiltro!.isNotEmpty) {
      lista = lista
          .where((r) => _categoriasFiltro!.contains(_claveCategoria(r)))
          .toList();
    }

    // Filtros de estados de la ventana 6
    if (_estadosFiltro != null && _estadosFiltro!.isNotEmpty) {
      lista = lista
          .where((r) => _estadoCoincide(_estadoDe(r), _estadosFiltro!))
          .toList();
    }

    return lista;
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
    );
  }

  Future<void> _abrirFiltros() async {
    final resultado = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const FiltrosScreen()),
    );

    if (!mounted || resultado == null) return;

    setState(() {
      final cats = resultado['categorias'];
      final ests = resultado['estados'];
      _categoriasFiltro =
          cats is List ? cats.map((e) => e.toString()).toList() : null;
      _estadosFiltro =
          ests is List ? ests.map((e) => e.toString()).toList() : null;
      if (_categoriasFiltro != null && _categoriasFiltro!.isNotEmpty) {
        categoriaElegida = 'Todos';
      }
    });
  }

  Widget iconoCategoria(String categoria) {
    switch (categoria) {
      case 'Alumbrado':
        return const Icon(Icons.lightbulb_outline, size: 30, color: colorIcono);
      case 'Seguridad':
        return const Icon(Icons.security, size: 30, color: colorIcono);
      case 'Vías':
        return const Icon(Icons.alt_route, size: 30, color: colorIcono);
      case 'Limpieza':
        return const Icon(Icons.delete, size: 30, color: colorIcono);
      case 'Parques':
        return const Icon(Icons.park, size: 30, color: colorIcono);
      default:
        return const Icon(Icons.campaign, size: 32, color: colorIcono);
    }
  }

  Color colorEstado(String estado) {
    final e = estado.toLowerCase();
    if (e.contains('registr') || e == 'pendiente') return const Color(0xFFF8DB73);
    if (e.contains('atención') ||
        e.contains('atencion') ||
        e.contains('proceso')) {
      return const Color(0xFF1588E5);
    }
    if (e.contains('deriv') || e.contains('espera')) return const Color(0xFF9965E1);
    if (e.contains('solucion') || e.contains('atendido')) {
      return const Color(0xFF0DB45A);
    }
    if (e.contains('cerrado') || e.contains('rechaz')) return const Color(0xFFB0C4D6);
    return const Color(0xFFB0C4D6);
  }

  Color colorTextoEstado(String estado) {
    final e = estado.toLowerCase();
    if (e.contains('registr') || e == 'pendiente') return const Color(0xFF2B2A1F);
    if (e.contains('cerrado') || e.contains('rechaz')) return const Color(0xFF5E7388);
    return Colors.white;
  }

  Widget chip(String texto) {
    final elegido = categoriaElegida == texto;
    return GestureDetector(
      onTap: () => setState(() => categoriaElegida = texto),
      child: Container(
        height: 36,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: elegido ? azulChip : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          texto,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: elegido ? Colors.white : const Color(0xFF1E2F4A),
          ),
        ),
      ),
    );
  }

  Widget tarjeta(Map<String, dynamic> r) {
    final cat = _categoriaCorta(r);
    final titulo = _tituloDe(r);
    final subtitulo = _ubicacionDe(r);
    final fecha = _formatoFecha(r['created_at']);
    final estado = _estadoDe(r);
    final id = r['id'];

    return Container(
      height: 111,
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE6EBF1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetallesScreen(reclamoId: id),
            ),
          ).then((_) {
            _cargarReclamos();
          });
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 55,
              height: 60,
              child: Center(child: iconoCategoria(cat)),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: azulTexto,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: grisTexto,
                      ),
                    ),
                    Text(
                      fecha,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: grisTexto,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Container(
                      height: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colorEstado(estado),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        estado,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: colorTextoEstado(estado),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(
              width: 34,
              height: 111,
              child: Center(
                child: Icon(
                  Icons.chevron_right,
                  size: 28,
                  color: Color(0xFF1A2233),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  void _irMenuInferior(int index) {
    if (index == 2) return;
    Widget destino;
    switch (index) {
      case 0:
        destino = const ListaReclamosScreen();
        break;
      case 1:
        destino = const NuevoReclamoScreen();
        break;
      case 2:
        destino = const ListaReclamosScreen();
        break;
      case 3:
        destino = const NotificacionesScreen();
        break;
      case 4:
        destino = const PerfilScreen();
        break;
      default:
        return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => destino),
    );
  }

  Widget _menuInferior() {
    return BottomNavigationBar(
      currentIndex: 2,
      selectedItemColor: const Color(0xFF2E2463),
      unselectedItemColor: Colors.grey,
      type: BottomNavigationBarType.fixed,
      onTap: _irMenuInferior,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Inicio'),
        BottomNavigationBarItem(icon: Icon(Icons.assignment), label: 'Trámites'),
        BottomNavigationBarItem(icon: Icon(Icons.report_problem), label: 'Reclamos'),
        BottomNavigationBarItem(icon: Icon(Icons.notifications), label: 'Notificaciones'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Mi Perfil'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lista = _listaFiltrada;

    return Scaffold(
      backgroundColor: fondo,
      bottomNavigationBar: _menuInferior(),
      appBar: AppBar(
        backgroundColor: azulBarra,
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Icon(Icons.arrow_back, size: 22),
            ),
            const SizedBox(width: 6),
            const Text(
              'Mis Reclamos',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 24),
            tooltip: 'Actualizar',
            onPressed: _cargarReclamos,
          ),
          IconButton(
            icon: const Icon(Icons.filter_alt, size: 28),
            onPressed: _abrirFiltros,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: Colors.white),
            color: fondo,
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
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [for (final cat in categorias) chip(cat)],
            ),
          ),
          const SizedBox(height: 22),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _cargarReclamos,
                                child: const Text('Reintentar'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : lista.isEmpty
                        ? const Center(
                            child: Text(
                              'No hay reclamos para mostrar.',
                              style: TextStyle(fontSize: 16, color: grisTexto),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _cargarReclamos,
                            child: ListView(
                              padding: const EdgeInsets.symmetric(horizontal: 17),
                              children: [for (final r in lista) tarjeta(r)],
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
