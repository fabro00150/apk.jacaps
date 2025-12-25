import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseConnection {
  static final DatabaseConnection _instance = DatabaseConnection._internal();
  static Database? _database;

  factory DatabaseConnection() {
    return _instance;
  }

  DatabaseConnection._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getDatabasesPath();
    final path = join(documentsDirectory, 'sistema_app.db');    

    return await openDatabase(
      path,
      version: 4,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tabla de usuarios (local)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS usuarios (
        id INTEGER PRIMARY KEY,
        dni_cedula TEXT UNIQUE,
        apellido_paterno TEXT,
        apellido_materno TEXT,
        nombres TEXT,
        telefono TEXT,
        sector INTEGER,
        created_at TEXT,
        updated_at TEXT,
        synced BOOLEAN DEFAULT 0
      )
    ''');

    // Tabla de asistencias (local)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS asistencias (
        id INTEGER PRIMARY KEY,
        fecha_hora TEXT,
        asistio BOOLEAN,
        evento INTEGER,
        usuario INTEGER,
        created_at TEXT,
        updated_at TEXT,
        synced BOOLEAN DEFAULT 0
      )
    ''');

    // Tabla de eventos (local)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS eventos (
        id INTEGER PRIMARY KEY,
        nombre TEXT,
        fecha TEXT,
        lugar TEXT,
        descripcion TEXT,
        created_at TEXT,
        updated_at TEXT,
        synced INTEGER DEFAULT 0
      )
    ''');

    // Tabla de lecturas (local)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS lecturas (
        id INTEGER PRIMARY KEY,
        consumo INTEGER,
        mes INTEGER,
        anio INTEGER,
        usuario INTEGER,
        created_at TEXT,
        updated_at TEXT,
        foto_path TEXT, 
        synced BOOLEAN DEFAULT 0
      )
    ''');

    // Tabla de pagos (local)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pagos (
        id INTEGER PRIMARY KEY,
        monto REAL,
        fecha_pago TEXT,
        estado BOOLEAN,
        lectura_id INTEGER,
        usuario_id INTEGER,
        created_at TEXT,
        updated_at TEXT,
        synced BOOLEAN DEFAULT 0
      )
    ''');

    // Cola de sincronización
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        table_name TEXT,
        operation TEXT,
        record_id INTEGER,
        payload TEXT,
        status TEXT DEFAULT 'pending',
        attempts INTEGER DEFAULT 0,
        created_at TEXT,
        synced_at TEXT
      )
    ''');

    // Metadata de sincronización
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_metadata (
        id INTEGER PRIMARY KEY,
        table_name TEXT UNIQUE,
        last_synced_at TEXT
      )
    ''');

    // Usuario autenticado local con JWT
    await db.execute('''
      CREATE TABLE IF NOT EXISTS auth_user_local (
        id INTEGER PRIMARY KEY,
        username TEXT NOT NULL,
        first_name TEXT,
        last_name TEXT,
        email TEXT,
        access_token TEXT NOT NULL,
        refresh_token TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    
    if (oldVersion < 4) {
      // elimina tabla vieja y crea de nuevo para desarrollo, es aceptable, falta para producción
      await db.execute('DROP TABLE IF EXISTS auth_user_local');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS auth_user_local (
          id INTEGER PRIMARY KEY,
          username TEXT NOT NULL,
          first_name TEXT,
          last_name TEXT,
          email TEXT,
          access_token TEXT NOT NULL,
          refresh_token TEXT NOT NULL
        )
      ''');
    }
  }
}
