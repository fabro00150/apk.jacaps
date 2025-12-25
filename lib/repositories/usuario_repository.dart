import 'package:jappbe/config/db_conecction.dart';
import 'package:sqflite/sqflite.dart';
import '../models/usuario_model.dart';
import '../services/sync_manager.dart';

class UsuarioRepository {
  static final DatabaseConnection _databaseConnection = DatabaseConnection();
  static final SyncManager _syncManager = SyncManager();
  static Future<void> saveFromApi(List<UsuarioModel> usuarios) async {
    final database = await _databaseConnection.database;
    final batch = database.batch();

    for (var usuario in usuarios) {
      batch.insert(
        'usuarios',
        usuario.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
    print('================ ${usuarios.length} usuarios guardados en SQLite');
  }

  // Obtener todos los usuarios
  static Future<List<UsuarioModel>> getUsuarios() async {
    final database = await _databaseConnection.database;
    final res = await database.query('usuarios', orderBy: 'nombres ASC');
    print('===================== Se leyeron ${res.length} usuarios de SQLite');
    return res.isNotEmpty
        ? res.map((u) => UsuarioModel.fromMap(u)).toList()
        : [];
  }

  // Obtener usuario por ID
  static Future<UsuarioModel?> getUsuario(int id) async {
    final database = await _databaseConnection.database;
    final res = await database.query(
      'usuarios',
      where: 'id = ?',
      whereArgs: [id],
    );
    return res.isNotEmpty ? UsuarioModel.fromMap(res.first) : null;
  }

  // Crear usuario: guarda localmente + agrega a sync
  static Future<int> create(UsuarioModel usuario) async {
    final database = await _databaseConnection.database;

    final id = await database.insert(
      'usuarios',
      usuario.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Agregar a cola de sincronización
    await _syncManager.addToSyncQueue(
      tableName: 'usuarios',
      operation: 'create',
      recordId: id,
      payload: usuario.toMap(),
    );
    return id;
  }

  // Actualizar usuario (actualiza localmente + agrega a sync)
  static Future<int> update(UsuarioModel usuario) async {
    final database = await _databaseConnection.database;
    final result = await database.update(
      'usuarios',
      usuario.toMap(),
      where: 'id = ?',
      whereArgs: [usuario.id],
    );

    // Agregar a cola de sincronización
    await _syncManager.addToSyncQueue(
      tableName: 'usuarios',
      operation: 'update',
      recordId: usuario.id!,
      payload: usuario.toMap(),
    );
    return result;
  }
  
  static Future<int> delete(UsuarioModel usuario) async {
    final database = await _databaseConnection.database;
    final result = await database.delete(
      'usuarios',
      where: 'id = ?',
      whereArgs: [usuario.id],
    );
    
    await _syncManager.addToSyncQueue(
      tableName: 'usuarios',
      operation: 'delete',
      recordId: usuario.id!,
      payload: {'id': usuario.id},
    );
    return result;
  }
  
  static Future<void> syncWithServer() async {
    await _syncManager.syncPending();
    await _syncManager.syncDownload(tableName: 'usuarios');
  }
}