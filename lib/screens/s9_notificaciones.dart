import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 's3_nuevo_reclamo.dart';
import 's4_mapa.dart';
import 's5_lista_reclamos.dart';
import 's6_filtros.dart';
import 's7_detalles.dart';
import 's8_actualizar.dart';
import 's10_perfil.dart';

class NotificacionesScreen extends StatefulWidget {
  const NotificacionesScreen({super.key});

  @override
  State<NotificacionesScreen> createState() => _NotificacionesScreenState();
}

class _NotificacionesScreenState extends State<NotificacionesScreen> {
  final Color azul = const Color(0xFF123D69);
  final SupabaseClient _supabase = Supabase.instance.client;

  final List<Map<String, dynamic>> notificaciones = [];
  bool cargando = true;
  String? errorMensaje;

  @override
  void initState() {
    super.initState();
    cargarNotificaciones();
  }

  Future<void> cargarNotificaciones() async {
    setState(() {
      cargando = true;
      errorMensaje = null;
    });

    try {
      final data = await _supabase
          .from('notificaciones')
          .select()
          .order('created_at', ascending: false);

      setState(() {
        notificaciones
          ..clear()
          ..addAll(List<Map<String, dynamic>>.from(data));
        cargando = false;
      });
    } catch (e) {
      setState(() {
        errorMensaje = 'No se pudieron cargar las notificaciones: $e';
        cargando = false;
      });
    }
  }

  int get noLeidas =>
      notificaciones.where((n) => (n['leida'] ?? false) == false).length;

  void _irAVentana(String ruta) {
    Widget destino;
    switch (ruta) {
      case 's3':
        destino = const NuevoReclamoScreen();
        break;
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

  Future<void> marcarTodasLeidas() async {
    try {
      await _supabase
          .from('notificaciones')
          .update({'leida': true})
          .eq('leida', false);

      setState(() {
        for (var notificacion in notificaciones) {
          notificacion['leida'] = true;
        }
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Todas las notificaciones fueron leídas.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al actualizar: $e')),
      );
    }
  }

  Future<void> marcarLeida(int index) async {
    final notificacion = notificaciones[index];
    final id = notificacion['id'];
    if (id == null || (notificacion['leida'] ?? false) == true) return;

    try {
      await _supabase
          .from('notificaciones')
          .update({'leida': true})
          .eq('id', id);

      setState(() {
        notificaciones[index]['leida'] = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo marcar como leída: $e')),
      );
    }
  }

  Map<String, dynamic> _estiloPorTipo(String? tipo) {
    switch (tipo) {
      case 'alerta':
        return {'icono': Icons.warning, 'color': Colors.red};
      case 'estado':
        return {'icono': Icons.info, 'color': Colors.blue};
      default:
        return {'icono': Icons.notifications, 'color': Colors.amber};
    }
  }

  String _formatearFecha(dynamic rawFecha) {
    if (rawFecha == null) return 'Reciente';
    final fecha = DateTime.tryParse(rawFecha.toString())?.toLocal();
    if (fecha == null) return rawFecha.toString();

    final hora = fecha.hour.toString().padLeft(2, '0');
    final min = fecha.minute.toString().padLeft(2, '0');
    return '${fecha.day}/${fecha.month}/${fecha.year} · $hora:$min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F8FA),
      appBar: AppBar(
        backgroundColor: azul,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Certus Municipal',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: cargarNotificaciones,
            tooltip: 'Actualizar',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: Colors.white),
            color: const Color(0xFFF0F8FA),
            onSelected: _irAVentana,
            itemBuilder: (context) => const [
              PopupMenuItem(value: 's3', child: Text('3. Nuevo Reclamo')),
              PopupMenuItem(value: 's4', child: Text('4. Mapa')),
              PopupMenuItem(value: 's5', child: Text('5. Lista de Reclamos')),
              PopupMenuItem(value: 's6', child: Text('6. Filtros')),
              PopupMenuItem(value: 's7', child: Text('7. Detalles')),
              PopupMenuItem(value: 's8', child: Text('8. Actualizar')),
              PopupMenuItem(value: 's10', child: Text('10. Perfil')),
            ],
          ),
        ],
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : errorMensaje != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          errorMensaje!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: cargarNotificaciones,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: cargarNotificaciones,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        const Text(
                          'Notificaciones y Alertas',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF123D69),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Consulta los avisos municipales y las actualizaciones de tus reclamos.',
                          style: TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 22),
                        Card(
                          elevation: 3,
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Mis notificaciones',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF123D69),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Tienes $noLeidas notificaciones sin leer',
                                  style: const TextStyle(color: Colors.black54),
                                ),
                                const SizedBox(height: 15),
                                if (notificaciones.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: Center(
                                      child: Text(
                                        'No hay notificaciones registradas aún.',
                                        style: TextStyle(color: Colors.black54),
                                      ),
                                    ),
                                  )
                                else
                                  ...List.generate(
                                    notificaciones.length,
                                    (index) => construirNotificacion(index),
                                  ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: noLeidas > 0
                                        ? marcarTodasLeidas
                                        : null,
                                    icon: const Icon(Icons.done_all),
                                    label: const Text(
                                      'MARCAR TODAS COMO LEÍDAS',
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: azul,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 15,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Card(
                          color: Colors.white,
                          elevation: 2,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Resumen de avisos',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF123D69),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                resumen(
                                  'Total de notificaciones',
                                  notificaciones.length,
                                ),
                                resumen('Sin leer', noLeidas),
                                resumen(
                                  'Leídas',
                                  notificaciones.length - noLeidas,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Card(
                          color: Colors.white,
                          child: ListTile(
                            leading: const Icon(
                              Icons.help_outline,
                              color: Color(0xFF123D69),
                            ),
                            title: const Text('¿Necesitas ayuda?'),
                            subtitle: const Text(
                              'Comunícate con atención al vecino.',
                            ),
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Atención al vecino'),
                                  content: const Text(
                                    'Puedes comunicarte mediante la mesa de partes, '
                                    'central telefónica o plataforma web municipal.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Cerrar'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget construirNotificacion(int index) {
    final n = notificaciones[index];
    final leida = (n['leida'] ?? false) == true;
    final estilo = _estiloPorTipo(n['tipo']?.toString());
    final IconData icono = estilo['icono'] as IconData;
    final Color color = estilo['color'] as Color;

    return GestureDetector(
      onTap: () => marcarLeida(index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: leida ? Colors.white : const Color(0xFFF3FBFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: leida ? Colors.grey.shade200 : const Color(0xFF75D5D3),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icono,
                color: color,
                size: 27,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n['titulo']?.toString() ?? 'Aviso',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    n['mensaje']?.toString() ?? '',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _formatearFecha(n['created_at']),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            if (!leida)
              const Icon(
                Icons.circle,
                size: 9,
                color: Color(0xFF35B8B5),
              ),
          ],
        ),
      ),
    );
  }

  Widget resumen(String titulo, int cantidad) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(titulo),
          Text(
            cantidad.toString(),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF123D69),
            ),
          ),
        ],
      ),
    );
  }
}