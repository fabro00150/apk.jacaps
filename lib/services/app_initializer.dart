import '../repositories/usuario_repository.dart';
import '../repositories/lectura_repository.dart';
import '../repositories/evento_repository.dart';
import '../repositories/asistencia_repository.dart';

class AppInitializer {
  static bool _initialized = false;

  static Future<void> inicializarApp() async {
    if (_initialized) return;
    _initialized = true;

    // Sincronizar pendientes locales del servidor
    await AsistenciaRepository.syncWithServer();
    await LecturaRepository.syncWithServer();
    await EventoRepository.syncWithServer();
    // Descargar datos maestros necesarios para UI
    await UsuarioRepository.syncWithServer(); 
    await EventoRepository.syncWithServer(); 
    await LecturaRepository.syncWithServer(); 
    await AsistenciaRepository.syncWithServer(); 
  }
}
