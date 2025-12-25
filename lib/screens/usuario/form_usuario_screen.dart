// lib/screens/usuario/form_usuario_screen.dart
import 'package:flutter/material.dart';
import 'package:jappbe/models/usuario_model.dart';
import 'package:jappbe/repositories/usuario_repository.dart';

class FormUsuarioScreen extends StatefulWidget {
  const FormUsuarioScreen({Key? key});

  @override
  _FormUsuarioScreenState createState() => _FormUsuarioScreenState();
}

class _FormUsuarioScreenState extends State<FormUsuarioScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _dniController;
  late TextEditingController _apellidoPaternoController;
  late TextEditingController _apellidoMaternoController;
  late TextEditingController _nombresController;
  late TextEditingController _telefonoController;
  late TextEditingController _sectorController;

  UsuarioModel? _usuarioEditando;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  void _initControllers() {
    _dniController = TextEditingController();
    _apellidoPaternoController = TextEditingController();
    _apellidoMaternoController = TextEditingController();
    _nombresController = TextEditingController();
    _telefonoController = TextEditingController();
    _sectorController = TextEditingController();

    // Si viene un usuario para editar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final usuario =
          ModalRoute.of(context)?.settings.arguments as UsuarioModel?;
      if (usuario != null) {
        _usuarioEditando = usuario;
        _llenarFormulario(usuario);
      }
    });
  }

  void _llenarFormulario(UsuarioModel usuario) {
    _dniController.text = usuario.dniCedula;
    _apellidoPaternoController.text = usuario.apellidoPaterno;
    _apellidoMaternoController.text = usuario.apellidoMaterno ?? '';
    _nombresController.text = usuario.nombres;
    _telefonoController.text = usuario.telefono ?? '';
    _sectorController.text = usuario.sectorId.toString();
  }

  @override
  void dispose() {
    _dniController.dispose();
    _apellidoPaternoController.dispose();
    _apellidoMaternoController.dispose();
    _nombresController.dispose();
    _telefonoController.dispose();
    _sectorController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final usuario = UsuarioModel(
        id: _usuarioEditando?.id,
        dniCedula: _dniController.text.trim(),
        apellidoPaterno: _apellidoPaternoController.text.trim(),
        apellidoMaterno:
            _apellidoMaternoController.text.trim().isEmpty
                ? null
                : _apellidoMaternoController.text.trim(),
        nombres: _nombresController.text.trim(),
        telefono:
            _telefonoController.text.trim().isEmpty
                ? null
                : _telefonoController.text.trim(),
        sectorId: int.parse(_sectorController.text.trim()),
      );

      if (_usuarioEditando == null) {
        // CREAR NUEVO
        print('➕ Creando usuario nuevo...');
        await UsuarioRepository.create(usuario);
        print('Usuario creado localmente');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Usuario creado. Sincronizando...'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        // ACTUALIZAR
        print('✏️ Actualizando usuario ${_usuarioEditando!.id}...');
        await UsuarioRepository.update(usuario);
        print('Usuario actualizado localmente');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Usuario actualizado. Sincronizando...'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }

      // Sincronizar con servidor
      print('🔄 Sincronizando con servidor...');
      await UsuarioRepository.syncWithServer();
      print('Sincronización completada');

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      print('Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _usuarioEditando != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Usuario' : 'Nuevo Usuario'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _dniController,
                decoration: InputDecoration(
                  labelText: 'DNI/Cédula',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.credit_card),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El DNI es requerido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _apellidoPaternoController,
                decoration: InputDecoration(
                  labelText: 'Apellido Paterno',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El apellido paterno es requerido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _apellidoMaternoController,
                decoration: InputDecoration(
                  labelText: 'Apellido Materno',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _nombresController,
                decoration: InputDecoration(
                  labelText: 'Nombres',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Los nombres son requeridos';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _telefonoController,
                decoration: InputDecoration(
                  labelText: 'Teléfono',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _sectorController,
                decoration: InputDecoration(
                  labelText: 'ID Sector',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El sector es requerido';
                  }
                  if (int.tryParse(value) == null) {
                    return 'Debe ser un número';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _guardar,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.blue,
                  ),
                  child:
                      _isLoading
                          ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                          : Text(
                            _usuarioEditando != null ? 'Actualizar' : 'Crear',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                ),
              ),

              if (_usuarioEditando != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _eliminar,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.red,
                    ),
                    child: const Text(
                      'Eliminar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info, color: Colors.blue),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Los datos se guardan localmente y se sincronizan automáticamente.',
                        style: TextStyle(color: Colors.blue, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _eliminar() async {
    final confirma = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Eliminar Usuario'),
            content: const Text('¿Estás seguro?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Eliminar',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );

    if (confirma != true) return;

    setState(() => _isLoading = true);

    try {
      print('Eliminando usuario ${_usuarioEditando!.id}...');
      await UsuarioRepository.delete(_usuarioEditando!);
      print('Usuario eliminado localmente');

      print('🔄 Sincronizando con servidor...');
      await UsuarioRepository.syncWithServer();
      print('Eliminación sincronizada');

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      print('Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }
}
