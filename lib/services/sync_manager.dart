import 'dart:convert';
import 'dart:io';

import 'package:sqflite/sqflite.dart';

import 'package:jappbe/config/db_conecction.dart';
import 'package:jappbe/services/api_service.dart';

import '../models/sync_queue_model.dart';
import 'connectivity_service.dart';

class SyncManager {
  final DatabaseConnection _db = DatabaseConnection();
  final ApiService _apiService = ApiService();
  final ConnectivityService _connectivity = ConnectivityService();

  Future<void> addToSyncQueue({
    required String tableName,
    required String operation,
    required int recordId,
    required Map<String, dynamic> payload,
  }) async {
    final database = await _db.database;
    await database.insert('sync_queue', {
      'table_name': tableName,
      'operation': operation,
      'record_id': recordId,
      'payload': jsonEncode(payload),
      'status': 'pending',
      'attempts': 0,
      'created_at': DateTime.now().toIso8601String(),
    });

    if (await _connectivity.hasConnection()) {
      syncPending();
    }
  }

  Future<void> syncPending() async {
    if (!await _connectivity.hasConnection()) {
      print('Sin conexión. Sincronización pendiente.');
      return;
    }

    final database = await _db.database;

    final pendingItems = await database.query(
      'sync_queue',
      where: "status = ?",
      whereArgs: ['pending'],
      orderBy: 'created_at ASC',
    );

    for (var item in pendingItems) {
      final syncItem = SyncQueueModel.fromMap(item);
      bool success = false;

      try {
        final payload = jsonDecode(syncItem.payload);

        await database.update(
          'sync_queue',
          {'status': 'syncing'},
          where: 'id = ?',
          whereArgs: [syncItem.id],
        );
        
        switch (syncItem.operation) {
          case 'create':
            await ApiService.post('/${syncItem.tableName}/', payload);
            success = true;
            break;

          case 'update':
            await ApiService.put(
              '/${syncItem.tableName}/${syncItem.recordId}/',
              payload,
            );
            success = true;
            break;

          case 'delete':
            await ApiService.delete(
              '/${syncItem.tableName}/${syncItem.recordId}/',
            );
            success = true;
            break;

          case 'upload_foto': 
            final data =
                payload is Map ? payload : jsonDecode(syncItem.payload);
            final path = data['foto_path'] as String?;
            final usuarioId = data['usuario_id'] as int;
            final anio = data['anio'] as int;
            final mes = data['mes'] as int;

            if (path == null || path.isEmpty) {
              throw Exception('foto_path vacío en cola de sync');
            }

            final file = File(path);
            if (!await file.exists()) {
              throw Exception('Archivo de foto no encontrado: $path');
            }

            await ApiService.uploadLecturaFoto(
              imageFile: file,
              usuarioId: usuarioId,
              anio: anio,
              mes: mes,
            );
            success = true;
            break;
        }
        await debugPrintSyncQueue();
        if (success) {
          await database.update(
            'sync_queue',
            {'status': 'synced', 'synced_at': DateTime.now().toIso8601String()},
            where: 'id = ?',
            whereArgs: [syncItem.id],
          );

          await database.update(
            syncItem.tableName,
            {'synced': 1},
            where: 'id = ?',
            whereArgs: [syncItem.recordId],
          );

          print('Sincronizado: ${syncItem.tableName} #${syncItem.recordId}');
        }
      } catch (e) {
        print('Error sincronizando: $e');

        int newAttempts = (syncItem.attempts ?? 0) + 1;

        if (newAttempts >= 3) {
          await database.update(
            'sync_queue',
            {'status': 'failed', 'attempts': newAttempts},
            where: 'id = ?',
            whereArgs: [syncItem.id],
          );
        } else {
          await database.update(
            'sync_queue',
            {'status': 'pending', 'attempts': newAttempts},
            where: 'id = ?',
            whereArgs: [syncItem.id],
          );
        }
      }
    }
  }

  // Descargar cambios del servidor hacia SQLite
  Future<void> syncDownload({String? tableName, DateTime? since}) async {
    if (!await _connectivity.hasConnection()) return;

    final database = await _db.database;
    final targetTable = tableName ?? 'usuarios';

    try {
      // Última fecha de sync
      final metadata = await database.query(
        'sync_metadata',
        where: 'table_name = ?',
        whereArgs: [targetTable],
      );

      DateTime? lastSync;
      if (metadata.isNotEmpty) {
        lastSync = DateTime.parse(metadata.first['last_synced_at'] as String);
      }

      // Llamada al endpoint /<tabla>/sync/
      final response = await ApiService.post('/$targetTable/sync/', {
        'updated_after': (lastSync ?? since)?.toIso8601String(),
      });

      if (response['data'] != null) {
        for (var record in response['data']) {
          final map = Map<String, dynamic>.from(record);

          if (targetTable == 'usuarios') {
            final row = <String, dynamic>{
              'id': map['id'],
              'dni_cedula': map['dni_cedula'],
              'apellido_paterno': map['apellido_paterno'],
              'apellido_materno': map['apellido_materno'],
              'nombres': map['nombres'],
              'telefono': map['telefono'],
              'sector': map['sector'],
              'created_at': map['created_at'],
              'updated_at': map['updated_at'],
              'synced': 1,
            };

            await database.insert(
              'usuarios',
              row,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          } else if (targetTable == 'asistencias') {
            await database.delete('asistencias');

            for (var record in response['data']) {
              final map = Map<String, dynamic>.from(record);

              final row = <String, dynamic>{
                'id': map['id'],
                'fecha_hora': map['fecha_hora'],
                'asistio': (map['asistio'] ?? false) == true ? 1 : 0,
                'evento': map['evento'],
                'usuario': map['usuario'],
                'created_at': map['created_at'],
                'updated_at': map['updated_at'],
                'synced': 1,
              };

              await database.insert(
                'asistencias',
                row,
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
            }
          } else if (targetTable == 'lecturas') {
            final row = <String, dynamic>{
              'id': map['id'],
              'consumo': map['consumo'],
              'mes': map['mes'],
              'anio': map['anio'],
              'usuario': map['usuario'],
              'created_at': map['created_at'],
              'updated_at': map['updated_at'],
              'synced': 1,
            };

            await database.insert(
              'lecturas',
              row,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          } else if (targetTable == 'pagos') {
            final row = <String, dynamic>{
              'id': map['id'],
              'monto': map['monto'],
              'fecha_pago': map['fecha_pago'],
              'estado': (map['estado'] ?? false) == true ? 1 : 0,
              'lectura_id': map['lectura'],
              'usuario_id': map['usuario'],
              'created_at': map['created_at'],
              'updated_at': map['updated_at'],
              'synced': 1,
            };

            await database.insert(
              'pagos',
              row,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          } else if (targetTable == 'eventos') {
            await database.delete('eventos');

            for (var record in response['data']) {
              final map = Map<String, dynamic>.from(record);

              final row = <String, dynamic>{
                'id': map['id'],
                'nombre': map['nombre'],
                'fecha': map['fecha'],
                'lugar': map['lugar'],
                'descripcion': map['descripcion'],
                'created_at': map['created_at'],
                'updated_at': map['updated_at'],
                'synced': 1,
              };

              await database.insert(
                'eventos',
                row,
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
            }
          }
        }

        await database.insert('sync_metadata', {
          'table_name': targetTable,
          'last_synced_at': DateTime.now().toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);

        print('Descargados cambios: $targetTable');
      }
    } catch (e) {
      print('Error descargando: $e');
    }
  }

  Future<void> debugPrintSyncQueue() async {
    final db = await DatabaseConnection().database;
    final rows = await db.rawQuery('''
    SELECT id, table_name, operation, record_id, status, payload
    FROM sync_queue
    ORDER BY id DESC
    LIMIT 20
  ''');
    
    for (final row in rows) {
      print(row);
    }
  }
}
