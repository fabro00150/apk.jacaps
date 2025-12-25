import 'package:flutter/material.dart';
import 'package:jappbe/models/usuario_model.dart';
import 'package:jappbe/models/lectura_model.dart';
import 'package:jappbe/repositories/usuario_repository.dart';
import 'package:jappbe/repositories/lectura_repository.dart';
import 'package:jappbe/screens/lecturas/ocr_lectura_screen.dart';
import 'package:camera/camera.dart';

class ListLecturaScreen extends StatefulWidget {
  const ListLecturaScreen({Key? key});

  @override
  _ListLecturaScreenState createState() => _ListLecturaScreenState();
}

class _ListLecturaScreenState extends State<ListLecturaScreen> {
  late Future<List<UsuarioModel>> _usuariosFuture;
  final TextEditingController _searchController = TextEditingController();
  List<UsuarioModel> _usuariosCompletos = [];
  List<UsuarioModel> _usuariosFiltrados = [];
  Map<int, LecturaModel?> _ultimasLecturas = {};

  @override
  void initState() {
    super.initState();
    _loadDatos();
    _searchController.addListener(_filtrarUsuarios);
  }
  

  void _loadDatos() async {
    try {
      final usuarios = await UsuarioRepository.getUsuarios();

      if (!mounted) return;
      setState(() {
        _usuariosCompletos = usuarios;
        _usuariosFiltrados = usuarios;
      });

      final ahora = DateTime.now();

      for (var usuario in usuarios) {
        if (usuario.id != null) {
          final anterior = await LecturaRepository.getLecturaAnterior(
            usuario.id!,
            ahora.month,
            ahora.year,
          );

          if (!mounted) return;
          setState(() {
            _ultimasLecturas[usuario.id!] = anterior;
          });
        }
      }
    } catch (e) {
      if (!mounted) return;
      print('Error cargando datos: $e');
    }
  }

  // ... resto del código igual

  void _filtrarUsuarios() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _usuariosFiltrados =
          _usuariosCompletos
              .where(
                (u) =>
                    u.nombres.toLowerCase().contains(query) ||
                    u.dniCedula.toLowerCase().contains(query),
              )
              .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lecturas de Medidores')),
      body: Column(
        children: [
          // Búsqueda
          Padding(
            padding: const EdgeInsets.all(16),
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
                            _filtrarUsuarios();
                          },
                        )
                        : null,
              ),
            ),
          ),

          // Lista de usuarios
          Expanded(
            child:
                _usuariosFiltrados.isEmpty
                    ? const Center(child: Text('No hay usuarios'))
                    : ListView.builder(
                      itemCount: _usuariosFiltrados.length,
                      itemBuilder: (context, index) {
                        final usuario = _usuariosFiltrados[index];
                        final ultimaLectura =
                            usuario.id != null
                                ? _ultimasLecturas[usuario.id]
                                : null;

                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Nombre y cédula
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${usuario.nombres} ${usuario.apellidoPaterno}',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Cédula: ${usuario.dniCedula}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed:
                                          usuario.id != null
                                              ? () => _abrirOCR(usuario)
                                              : null,
                                      icon: const Icon(Icons.camera_alt),
                                      label: const Text('Lectura'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blue,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 12),

                                // Última lectura
                                if (ultimaLectura != null)
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[100],
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Última lectura:',
                                              style: TextStyle(fontSize: 11),
                                            ),
                                            Text(
                                              '${ultimaLectura.consumo} m³ - ${ultimaLectura.mes}/${ultimaLectura.anio}',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.orange[50],
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'Sin lecturas registradas',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.orange,
                                      ),
                                    ),
                                  ),
                              ],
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

  void _abrirOCR(UsuarioModel usuario) async {
    final cameras = await availableCameras();
    if (!mounted) return;

    final resultado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OCRLecturaScreen(cameras: cameras, usuario: usuario),
      ),
    );

    // Si OCR + corrección terminó OK (Navigator.pop(context, true))
    if (resultado == true && mounted) {
      _loadDatos(); // recarga usuarios + últimas lecturas
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
