import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:jappbe/models/asistencia_model.dart';
import 'package:jappbe/models/evento_model.dart';
import 'package:jappbe/repositories/asistencia_repository.dart';
import 'package:jappbe/repositories/usuario_repository.dart';
import 'barcode_asistencia_screen.dart';

class ListAsistenciaScreen extends StatefulWidget {
  final EventoModel evento;

  const ListAsistenciaScreen({Key? key, required this.evento})
    : super(key: key);

  @override
  _ListAsistenciaScreenState createState() => _ListAsistenciaScreenState();
}

class _ListAsistenciaScreenState extends State<ListAsistenciaScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<AsistenciaModel> _asistencias = [];
  List<AsistenciaModel> _asistenciasFiltradas = [];
  List<UsuarioConDatos> _usuarios = [];

  bool _soloAsistieron = false;
  bool _soloFaltaron = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
    _searchController.addListener(_filtrar);
  }

  Future<void> _cargarDatos() async {
    setState(() => _isLoading = true);

    try {
      final usuarios = await UsuarioRepository.getUsuarios();
      _usuarios =
          usuarios
              .map(
                (u) => UsuarioConDatos(
                  id: u.id ?? 0,
                  nombre: u.nombres,
                  dniCedula: u.dniCedula,
                ),
              )
              .toList();

      // todas las asistencias de este evento
      final asistenciasDelEvento =
          await AsistenciaRepository.getAsistenciaPorEvento(widget.evento.id!);

      final List<AsistenciaModel> asistenciasCompletas = [];

      for (final usuario in _usuarios) {
        final asistencia = asistenciasDelEvento.firstWhere(
          (a) => a.usuario == usuario.id,
          orElse:
              () => AsistenciaModel(
                id: null,
                usuario: usuario.id,
                evento: widget.evento.id!,
                asistio: false,
                fechaHora: widget.evento.fecha,
                createdAt: null,
                updatedAt: null,
              ),
        );
        asistenciasCompletas.add(asistencia);
      }

      asistenciasCompletas.sort((a, b) {
        final usuarioA = _usuarios.firstWhere(
          (u) => u.id == a.usuario,
          orElse: () => _usuarios.first,
        );
        final usuarioB = _usuarios.firstWhere(
          (u) => u.id == b.usuario,
          orElse: () => _usuarios.first,
        );

        if (a.asistio != b.asistio) {
          return a.asistio ? -1 : 1;
        }
        return usuarioA.nombre.compareTo(usuarioB.nombre);
      });

      setState(() {
        _asistencias = asistenciasCompletas;
        _asistenciasFiltradas = asistenciasCompletas;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error cargando asistencias: $e');
      setState(() => _isLoading = false);
    }
  }

  void _filtrar() {
    final query = _searchController.text.toLowerCase();

    setState(() {
      _asistenciasFiltradas =
          _asistencias.where((a) {
            final usuario = _usuarios.firstWhere(
              (u) => u.id == a.usuario,
              orElse: () => _usuarios.first,
            );

            final nombre = usuario.nombre.toLowerCase();
            final cedula = usuario.dniCedula.toLowerCase();

            final coincideNombre = nombre.contains(query);
            final coincideCedula = cedula.contains(query);
            final coincideEstado =
                _soloAsistieron
                    ? a.asistio
                    : _soloFaltaron
                    ? !a.asistio
                    : true;

            return (coincideNombre || coincideCedula) && coincideEstado;
          }).toList();
    });
  }

  Future<void> _marcarManualmente(AsistenciaModel asistencia) async {
    final nueva = asistencia.copyWith(asistio: !asistencia.asistio);

    try {
      if (nueva.id != null) {
        await AsistenciaRepository.update(nueva);
      } else {
        await AsistenciaRepository.create(nueva);
      }
      await AsistenciaRepository.syncWithServer();

      final index = _asistencias.indexWhere(
        (a) => a.usuario == asistencia.usuario && a.evento == asistencia.evento,
      );

      if (index != -1) {
        setState(() {
          _asistencias[index] = nueva;
        });
        _filtrar();
      }

      final usuario = _usuarios.firstWhere((u) => u.id == asistencia.usuario);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nueva.asistio
                ? '✅ ${usuario.nombre} marcado como presente'
                : '❌ ${usuario.nombre} marcado como ausente',
          ),
          backgroundColor: nueva.asistio ? Colors.green : Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('❌ Error marcando asistencia manual: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _abrirLectorBarras() async {
    final cameras = await availableCameras();
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => BarcodeAsistenciaScreen(
              cameras: cameras,
              evento: widget.evento,
            ),
      ),
    );

    _cargarDatos();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Asistencias - ${widget.evento.nombre}')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _abrirLectorBarras,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Escanear asistencias'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Buscador
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o cédula...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                suffixIcon:
                    _searchController.text.isNotEmpty
                        ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _filtrar();
                          },
                        )
                        : null,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Filtros
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: FilterChip(
                    label: const Text('Asistieron'),
                    selected: _soloAsistieron,
                    onSelected: (value) {
                      setState(() {
                        _soloAsistieron = value;
                        _soloFaltaron = false;
                      });
                      _filtrar();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilterChip(
                    label: const Text('Faltaron'),
                    selected: _soloFaltaron,
                    onSelected: (value) {
                      setState(() {
                        _soloFaltaron = value;
                        _soloAsistieron = false;
                      });
                      _filtrar();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Estadísticas
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildEstadistica(
                  'Total',
                  '${_asistenciasFiltradas.length}',
                  Colors.blue,
                ),
                _buildEstadistica(
                  'Asistieron',
                  '${_asistenciasFiltradas.where((a) => a.asistio).length}',
                  Colors.green,
                ),
                _buildEstadistica(
                  'Faltaron',
                  '${_asistenciasFiltradas.where((a) => !a.asistio).length}',
                  Colors.red,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (_isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_asistenciasFiltradas.isEmpty)
            const Expanded(child: Center(child: Text('No hay registros')))
          else
            Expanded(
              child: ListView.builder(
                itemCount: _asistenciasFiltradas.length,
                itemBuilder: (context, index) {
                  final asistencia = _asistenciasFiltradas[index];
                  final usuario = _usuarios.firstWhere(
                    (u) => u.id == asistencia.usuario,
                    orElse: () => _usuarios.first,
                  );

                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            asistencia.asistio ? Colors.green : Colors.red,
                        child: Icon(
                          asistencia.asistio ? Icons.check : Icons.close,
                          color: Colors.white,
                        ),
                      ),
                      title: Text(
                        usuario.nombre,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('Cédula: ${usuario.dniCedula}'),
                      trailing: IconButton(
                        icon: Icon(
                          asistencia.asistio
                              ? Icons.check_circle
                              : Icons.cancel,
                          color: asistencia.asistio ? Colors.green : Colors.red,
                          size: 28,
                        ),
                        onPressed: () => _marcarManualmente(asistencia),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEstadistica(String label, String valor, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(
          valor,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

// helper
class UsuarioConDatos {
  final int id;
  final String nombre;
  final String dniCedula;

  UsuarioConDatos({
    required this.id,
    required this.nombre,
    required this.dniCedula,
  });
}
