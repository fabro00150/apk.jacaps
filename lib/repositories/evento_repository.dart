import 'package:jappbe/config/db_conecction.dart';
import 'package:sqflite/sqflite.dart';
import '../models/evento_model.dart';
import '../services/sync_manager.dart';
import '../services/api_service.dart';

class EventoRepository {
  static final DatabaseConnection _databaseConnection = DatabaseConnection();
  static final SyncManager _syncManager = SyncManager();
  static final ApiService _api = ApiService();
  
  static Future<void> saveFromApi(List<EventoModel> eventos) async {
    final db = await _databaseConnection.database;
    final batch = db.batch();

    for (final e in eventos) {
      batch.insert(
        'eventos',
        e.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);    
  }

  static Future<List<EventoModel>> getEventos() async {
    final db = await _databaseConnection.database;
    final res = await db.query('eventos', orderBy: 'fecha DESC');
    return res.map((e) => EventoModel.fromMap(e)).toList();
  }

  static Future<int> create(EventoModel evento) async {
    final db = await _databaseConnection.database;
    final id = await db.insert(
      'eventos',
      evento.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await _syncManager.addToSyncQueue(
      tableName: 'eventos',
      operation: 'create',
      recordId: id,
      payload: evento.toMap(),
    );
    return id;
  }

  static Future<int> update(EventoModel evento) async {
    final db = await _databaseConnection.database;
    final result = await db.update(
      'eventos',
      evento.toMap(),
      where: 'id = ?',
      whereArgs: [evento.id],
    );

    await _syncManager.addToSyncQueue(
      tableName: 'eventos',
      operation: 'update',
      recordId: evento.id!,
      payload: evento.toMap(),
    );
    return result;
  }

  static Future<int> delete(EventoModel evento) async {
    final db = await _databaseConnection.database;
    final result = await db.delete(
      'eventos',
      where: 'id = ?',
      whereArgs: [evento.id],
    );

    await _syncManager.addToSyncQueue(
      tableName: 'eventos',
      operation: 'delete',
      recordId: evento.id!,
      payload: {'id': evento.id},
    );
    return result;
  }
  
  static Future<void> syncWithServer() async {
    await _syncManager.syncPending();
    await _syncManager.syncDownload(tableName: 'eventos');
  }
  
  static Future<List<EventoModel>> fetchAndSaveFromApi() async {
    final eventosApi = await _api.getEventos();
    await saveFromApi(eventosApi);
    return eventosApi;
  }
}
