// lib/screens/usuario/list_usuario_screen.dart
import 'package:flutter/material.dart';
import 'package:jappbe/models/usuario_model.dart';
import 'package:jappbe/repositories/usuario_repository.dart';
import 'package:jappbe/services/api_service.dart';


class ListUsuarioScreen extends StatefulWidget {
  const ListUsuarioScreen({Key? key});

  @override
  _ListUsuarioScreenState createState() => _ListUsuarioScreenState();
}

class _ListUsuarioScreenState extends State<ListUsuarioScreen> {
  late Future<List<UsuarioModel>> _listUsuarios;

  @override
  void initState() {
    super.initState();
    _loadUsuarios();
  }

  // ← MÉTODO MODIFICADO
  void _loadUsuarios() {
    setState(() {
      _listUsuarios = _fetchAndSaveUsuarios();
    });
  }
  
  Future<List<UsuarioModel>> _fetchAndSaveUsuarios() async {
    try {
      print('Descargando usuarios de la API...');

      // Se Descarga de la API
      final usuariosApi = await ApiService.getUsuarios();
      print('======> ${usuariosApi.length} usuarios descargados');

      // Guardar en SQLite
      await UsuarioRepository.saveFromApi(usuariosApi);

      // Retornar lo que descargamos (o leemos de nuevo local)
      return usuariosApi;
    } catch (e) {
      print('Error en API: $e');
      print('Cargando desde SQLite local...');

      // Si falla API, leer desde local
      return UsuarioRepository.getUsuarios();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Lista de Usuarios")),
      body: FutureBuilder<List<UsuarioModel>>(
        future: _listUsuarios,
        builder: (context, snapshot) {
          print('Estado: ${snapshot.connectionState}');
          print('Tiene datos: ${snapshot.hasData}');
          print('Error: ${snapshot.error}');

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 60, color: Colors.red),
                  const SizedBox(height: 16),
                  Text("Error: ${snapshot.error}"),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _loadUsuarios,
                    child: const Text("Reintentar"),
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No hay datos"));
          }

          final usuarios = snapshot.data!;
          print('Usuarios a mostrar: ${usuarios.length}');

          return RefreshIndicator(
            onRefresh: () async => _loadUsuarios(),
            child: ListView.builder(
              itemCount: usuarios.length,
              itemBuilder: (context, index) {
                final usuario = usuarios[index];
                return ListTile(
                  title: Text(
                    "${usuario.nombres} ${usuario.apellidoPaterno} | ${usuario.apellidoMaterno ?? ''}",
                  ),
                  subtitle: Text(
                    "DNI: ${usuario.dniCedula} | Sector: ${usuario.sectorId}",
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            '/usuario/form',
                            arguments: usuario,
                          ).then((_) => _loadUsuarios());
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _eliminar(usuario),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue,
        onPressed: () {
          Navigator.pushNamed(
            context,
            '/usuario/form',
          ).then((_) => _loadUsuarios());
        },
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Future<void> _eliminar(UsuarioModel usuario) async {
    final respuesta = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Eliminar Usuario"),
          content: const Text("¿Estás seguro de eliminar este usuario?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancelar"),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Eliminar"),
            ),
          ],
        );
      },
    );
    if (respuesta == true && usuario.id != null) {
      await UsuarioRepository.delete(usuario);
      _loadUsuarios();
    }
  }
}
