import 'package:jappbe/config/db_conecction.dart';
import 'package:sqflite/sqflite.dart';
import '../models/asistencia_model.dart';
import '../services/sync_manager.dart';

class AsistenciaRepository {
  static final DatabaseConnection _databaseConnection = DatabaseConnection();
  static final SyncManager _syncManager = SyncManager();

  static Future<List<AsistenciaModel>> getAsistenciaPorEvento(
    int eventoId,
  ) async {
    final db = await _databaseConnection.database;
    final res = await db.query(
      'asistencias',
      where: 'evento = ?',
      whereArgs: [eventoId],
    );
    return res.map((e) => AsistenciaModel.fromMap(e)).toList();
  }

  static Future<int> create(AsistenciaModel asistencia) async {
    final db = await _databaseConnection.database;
    final id = await db.insert(
      'asistencias',
      asistencia.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await _syncManager.addToSyncQueue(
      tableName: 'asistencias',
      operation: 'create',
      recordId: id,
      payload: asistencia.toMap(),
    );
    return id;
  }

  static Future<int> update(AsistenciaModel asistencia) async {
    final db = await _databaseConnection.database;
    final result = await db.update(
      'asistencias',
      asistencia.toMap(),
      where: 'id = ?',
      whereArgs: [asistencia.id],
    );

    await _syncManager.addToSyncQueue(
      tableName: 'asistencias',
      operation: 'update',
      recordId: asistencia.id!,
      payload: asistencia.toMap(),
    );
    return result;
  }

  static Future<void> syncWithServer() async {
    await _syncManager.syncPending();
    await _syncManager.syncDownload(tableName: 'asistencias');
  }
}
