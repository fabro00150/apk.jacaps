import 'package:sqflite/sqflite.dart';
import '../config/db_conecction.dart';
import '../models/auth_user_local_model.dart';
import '../services/api_service.dart';

class AuthRepository {
  static final DatabaseConnection _dbConn = DatabaseConnection();

  Future<AuthUserLocal> login(String username, String password) async {
    final db = await _dbConn.database;
    
    final tokens = await ApiService.loginJwt(username, password);
    final access = tokens['access'] as String;
    final refresh = tokens['refresh'] as String;    
    final me = await ApiService.getMe(access);    

    final user = AuthUserLocal(
      id: me['id'] as int,
      username: me['username'] as String,
      firstName: me['first_name'] as String?,
      lastName: me['last_name'] as String?,
      email: me['email'] as String?,
      accessToken: access,
      refreshToken: refresh,
    );

    final map = user.toMap();
    print('💾 Insertando en auth_user_local: $map');

    await db.insert(
      'auth_user_local',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    final rows = await db.query('auth_user_local');
    print('📋 auth_user_local tras login JWT: $rows');

    return user;
  }
  
  Future<AuthUserLocal?> getLoggedUser() async {
    final db = await _dbConn.database;
    final rows = await db.query('auth_user_local', limit: 1);
    print('👤 getLoggedUser rows: $rows');
    if (rows.isEmpty) return null;
    return AuthUserLocal.fromMap(rows.first);
  }
  
  Future<String?> getAccessToken() async {
    final user = await getLoggedUser();
    return user?.accessToken;
  }
  
  Future<String?> getRefreshToken() async {
    final user = await getLoggedUser();
    return user?.refreshToken;
  }
  
  Future<void> updateTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    final db = await _dbConn.database;
    final rows = await db.query('auth_user_local', limit: 1);
    if (rows.isEmpty) return;
    final id = rows.first['id'] as int;

    final updated = await db.update(
      'auth_user_local',
      {
        'access_token': accessToken,
        'refresh_token': refreshToken,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    print('🔄 updateTokens: filas actualizadas = $updated');
  }

  Future<void> logout() async {
    final db = await _dbConn.database;
    final deleted = await db.delete('auth_user_local');
    print('logout: filas borradas de auth_user_local = $deleted');
  }
}
