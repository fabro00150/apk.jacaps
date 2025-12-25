import 'package:jappbe/config/db_conecction.dart';
import 'package:sqflite/sqflite.dart';
import '../models/lectura_model.dart';
import '../services/sync_manager.dart';

class LecturaRepository {
  static final DatabaseConnection _databaseConnection = DatabaseConnection();
  static final SyncManager _syncManager = SyncManager();

  // Guardar desde API
  static Future<void> saveFromApi(List<LecturaModel> lecturas) async {
    final database = await _databaseConnection.database;
    final batch = database.batch();

    for (var lectura in lecturas) {
      batch.insert(
        'lecturas',
        lectura.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);  
  }

  // Obtener todas las lecturas
  static Future<List<LecturaModel>> getLecturas() async {
    final database = await _databaseConnection.database;
    final res = await database.query(
      'lecturas',
      orderBy: 'anio DESC, mes DESC',
    );
    return res.map((e) => LecturaModel.fromMap(e)).toList();
  }

  // Obtener lecturas de un usuario
  static Future<List<LecturaModel>> getLecturasUsuario(int usuarioId) async {
    final database = await _databaseConnection.database;
    final res = await database.query(
      'lecturas',
      where: 'usuario = ?',
      whereArgs: [usuarioId],
      orderBy: 'anio DESC, mes DESC',
    );
    return res.map((e) => LecturaModel.fromMap(e)).toList();
  }
  
  static Future<LecturaModel?> getLecturaMesAnio(
    int usuarioId,
    int mes,
    int anio,
  ) async {
    final database = await _databaseConnection.database;
    final res = await database.query(
      'lecturas',
      where: 'usuario = ? AND mes = ? AND anio = ?',
      whereArgs: [usuarioId, mes, anio],
    );
    return res.isEmpty ? null : LecturaModel.fromMap(res.first);
  }
  
  static Future<LecturaModel?> getLecturaAnterior(
    int usuarioId,
    int mesActual,
    int anioActual,
  ) async {
    final database = await _databaseConnection.database;

    // Calcular mes anterior
    int mesAnterior = mesActual - 1;
    int anioAnterior = anioActual;

    if (mesAnterior < 1) {
      mesAnterior = 12;
      anioAnterior = anioActual - 1;
    }

    // Buscar lectura del mes anterior
    var res = await database.query(
      'lecturas',
      where: 'usuario = ? AND mes = ? AND anio = ?',
      whereArgs: [usuarioId, mesAnterior, anioAnterior],
    );

    if (res.isNotEmpty) {
      return LecturaModel.fromMap(res.first);
    }
    
    res = await database.query(
      'lecturas',
      where: 'usuario = ? AND (anio < ? OR (anio = ? AND mes < ?))',
      whereArgs: [usuarioId, anioActual, anioActual, mesActual],
      orderBy: 'anio DESC, mes DESC',
      limit: 1,
    );

    return res.isEmpty ? null : LecturaModel.fromMap(res.first);
  }

  // Obtener última lectura de un usuario (cualquier mes)
  static Future<LecturaModel?> getUltimaLectura(int usuarioId) async {
    final database = await _databaseConnection.database;
    final res = await database.query(
      'lecturas',
      where: 'usuario = ?',
      whereArgs: [usuarioId],
      orderBy: 'anio DESC, mes DESC',
      limit: 1,
    );
    return res.isEmpty ? null : LecturaModel.fromMap(res.first);
  }
  
  static Future<int> createOrUpdate(LecturaModel lectura) async {
    final existente = await getLecturaMesAnio(
      lectura.usuarioId,
      lectura.mes,
      lectura.anio,
    );

    if (existente != null) {
      print(
        'Actualizando lectura existente de ${lectura.mes}/${lectura.anio}',
      );
      final lecturaActualizada = LecturaModel(
        id: existente.id,
        consumo: lectura.consumo,
        mes: lectura.mes,
        anio: lectura.anio,
        usuarioId: lectura.usuarioId,
        createdAt: existente.createdAt,
        updatedAt: lectura.updatedAt,
        fotoPath: lectura.fotoPath ?? existente.fotoPath,
      );
      return update(lecturaActualizada); 
    } else {
      print('Creando nueva lectura');
      return create(lectura); 
    }
  }
  
  static Future<int> create(LecturaModel lectura) async {
    final db = await _databaseConnection.database;

    final id = await db.insert(
      'lecturas',
      lectura.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await _syncManager.addToSyncQueue(
      tableName: 'lecturas',
      operation: 'create',
      recordId: id,
      payload: lectura.toMap(),
    );

    if (lectura.fotoPath != null && lectura.fotoPath!.isNotEmpty) {
      await _syncManager.addToSyncQueue(
        tableName: 'lecturas',
        operation: 'upload_foto',
        recordId: id,
        payload: {
          'usuario_id': lectura.usuarioId,
          'anio': lectura.anio,
          'mes': lectura.mes,
          'foto_path': lectura.fotoPath,
        },
      );
    }

    return id;
  }
  
  static Future<int> update(LecturaModel lectura) async {
    final db = await _databaseConnection.database;

    final result = await db.update(
      'lecturas',
      lectura.toMap(),
      where: 'id = ?',
      whereArgs: [lectura.id],
    );

    await _syncManager.addToSyncQueue(
      tableName: 'lecturas',
      operation: 'update',
      recordId: lectura.id!,
      payload: lectura.toMap(),
    );

    if (lectura.fotoPath != null && lectura.fotoPath!.isNotEmpty) {
      await _syncManager.addToSyncQueue(
        tableName: 'lecturas',
        operation: 'upload_foto',
        recordId: lectura.id!,
        payload: {
          'usuario_id': lectura.usuarioId,
          'anio': lectura.anio,
          'mes': lectura.mes,
          'foto_path': lectura.fotoPath,
        },
      );
    }

    return result;
  }

  // Sincronizar con servidor
  static Future<void> syncWithServer() async {
    await _syncManager.syncPending();
    await _syncManager.syncDownload(tableName: 'lecturas');
  }
}
