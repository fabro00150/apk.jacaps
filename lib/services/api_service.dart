import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../models/usuario_model.dart';
import '../models/evento_model.dart';
import 'auth_client.dart';
import '../repositories/auth_repository.dart';

class ApiService {
  static const String baseUrl = 'http://192.168.0.238:8000/api';

  static final _innerClient = http.Client();
  static final _authRepo = AuthRepository();

  static http.Client get client =>
      AuthClient(_innerClient, () => _authRepo.getAccessToken());

  // ───────────────────── USUARIOS ─────────────────────

  static Future<List<UsuarioModel>> getUsuarios() async {
    try {
      print('========= Solicitando: $baseUrl/usuarios/');

      final response = await client
          .get(
            Uri.parse('$baseUrl/usuarios/'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      print('========== Status: ${response.statusCode}');
      if (response.body.length > 200) {
        print('========== Body: ${response.body.substring(0, 200)}...');
      } else {
        print('=========== Body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        print('============ Decodificado tipo: ${decoded.runtimeType}');

        List<dynamic> data;
        if (decoded is List) {
          data = decoded;
        } else if (decoded is Map && decoded['results'] != null) {
          data = decoded['results'];
        } else {
          throw Exception('Formato de respuesta inesperado');
        }

        print('============== Datos extraídos: ${data.length} elementos');

        final result = data.map((json) => UsuarioModel.fromJson(json)).toList();
        print(
          '================ Convertidos a modelo: ${result.length} usuarios',
        );

        return result;
      } else {
        throw Exception('============ Error HTTP: ${response.statusCode}');
      }
    } catch (e) {      
      throw Exception('Error en GET usuarios: $e');
    }
  }

  static Future<UsuarioModel> createUsuario(UsuarioModel usuario) async {
    try {
      final response = await client
          .post(
            Uri.parse('$baseUrl/usuarios/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(usuario.toMap()),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 201 || response.statusCode == 200) {
        return UsuarioModel.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception(' Error en POST usuario: $e');
    }
  }

  static Future<UsuarioModel> updateUsuario(UsuarioModel usuario) async {
    try {
      final response = await client
          .put(
            Uri.parse('$baseUrl/usuarios/${usuario.id}/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(usuario.toMap()),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return UsuarioModel.fromJson(jsonDecode(response.body));
      } else {
        throw Exception(' Error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception(' Error en PUT usuario: $e');
    }
  }

  static Future<void> deleteUsuario(int id) async {
    try {
      final response = await client
          .delete(
            Uri.parse('$baseUrl/usuarios/$id/'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 204 && response.statusCode != 200) {
        throw Exception(' Error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception(' Error en DELETE usuario: $e');
    }
  }

  static const String _eventosEndpoint = '/eventos/';

  Future<List<EventoModel>> getEventos() async {
    try {
      print('=============== Solicitando: $baseUrl$_eventosEndpoint');

      final response = await ApiService.client
          .get(
            Uri.parse('$baseUrl$_eventosEndpoint'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      print('============== Status: ${response.statusCode}');
      if (response.body.length > 200) {
        print('============= Body: ${response.body.substring(0, 200)}...');
      } else {
        print('================== Body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        List<dynamic> data;
        if (decoded is List) {
          data = decoded;
        } else if (decoded is Map && decoded['results'] != null) {
          data = decoded['results'];
        } else {
          data = [];
        }

        return data.map((e) => EventoModel.fromJson(e)).toList();
      } else {
        throw Exception('Error HTTP eventos: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error en GET eventos: $e');
    }
  }

  Future<EventoModel?> getEvento(int id) async {
    try {
      final url = '$baseUrl$_eventosEndpoint$id/';

      final response = await ApiService.client
          .get(Uri.parse(url), headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return EventoModel.fromJson(decoded);
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw Exception('Error HTTP evento: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error en GET evento: $e');
    }
  }

  Future<EventoModel> createEvento(EventoModel evento) async {
    try {
      final response = await ApiService.client
          .post(
            Uri.parse('$baseUrl$_eventosEndpoint'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(evento.toMap()),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 201 || response.statusCode == 200) {
        return EventoModel.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Error HTTP crear evento: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error en POST evento: $e');
    }
  }

  Future<EventoModel> updateEvento(EventoModel evento) async {
    try {
      final url = '$baseUrl$_eventosEndpoint${evento.id}/';
      final response = await ApiService.client
          .put(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(evento.toMap()),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return EventoModel.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Error HTTP actualizar evento: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error en PUT evento: $e');
    }
  }

  Future<void> deleteEvento(int id) async {
    try {
      final url = '$baseUrl$_eventosEndpoint$id/';
      final response = await ApiService.client
          .delete(Uri.parse(url), headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 204 && response.statusCode != 200) {
        throw Exception('Error HTTP eliminar evento: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error en DELETE evento: $e');
    }
  }

  static Future<List<dynamic>> getList(String endpoint) async {
    try {      
      final response = await client
          .get(
            Uri.parse('$baseUrl$endpoint'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));    
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        if (decoded is List) {
          return decoded;
        } else if (decoded is Map && decoded['results'] != null) {
          return decoded['results'];
        } else {
          return [];
        }
      } else {
        throw Exception('Error: ${response.statusCode}');
      }
    } catch (e) {      
      throw Exception('Error en GET: $e');
    }
  }

  static Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await client
          .post(
            Uri.parse('$baseUrl$endpoint'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));      

      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {      
      throw Exception('Error en POST: $e');
    }
  }

  static Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> payload,
  ) async {
    try {
      print('======== PUT: $baseUrl$endpoint');
      print('========= Payload: $payload');

      final response = await client
          .put(
            Uri.parse('$baseUrl$endpoint'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));

      print('====!!!=== Status: ${response.statusCode}');
      print('====!!!=== Response: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('XXXXXXXXXX Error en PUT genérico: $e');
      throw Exception('Error en PUT: $e');
    }
  }

  static Future<void> delete(String endpoint) async {
    try {
      print('======xx======== DELETE: $baseUrl$endpoint');

      final response = await client
          .delete(
            Uri.parse('$baseUrl$endpoint'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      print('============== Status: ${response.statusCode}');

      if (response.statusCode != 204 && response.statusCode != 200) {
        throw Exception('Error: ${response.statusCode}');
      }
    } catch (e) {
      print('XXXXXXX Error en DELETE genérico: $e');
      throw Exception('Error en DELETE: $e');
    }
  }

  static Future<void> uploadLecturaFoto({
    required File imageFile,
    required int usuarioId,
    required int anio,
    required int mes,
  }) async {
    final uri = Uri.parse('$baseUrl/lecturas/upload_foto/');
    print('--> Subiendo foto lectura: ${imageFile.path}');
    print('--> Tamaño: ${await imageFile.length()} bytes');
    print('--> usuario=$usuarioId anio=$anio mes=$mes');

    // Obtener access token actual
    final accessToken = await _authRepo.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('No hay access token para subir foto');
    }

    final request =
        http.MultipartRequest('POST', uri)
          ..headers['Authorization'] =
              'Bearer $accessToken' // 👈 JWT aquí
          ..fields['usuario'] = usuarioId.toString()
          ..fields['anio'] = anio.toString()
          ..fields['mes'] = mes.toString()
          ..files.add(
            await http.MultipartFile.fromPath(
              'foto',
              imageFile.path,
              filename: p.basename(imageFile.path),
            ),
          );

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Error subir foto: ${response.statusCode} ${response.body}',
      );
    }
  }  

  static Future<Map<String, dynamic>> getMe(String accessToken) async {
    final url = Uri.parse('$baseUrl/me/');

    final resp = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
    print('GET /me status=${resp.statusCode} body=${resp.body}');
    if (resp.statusCode == 200) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    } else {
      throw Exception('Error /me/: ${resp.statusCode} ${resp.body}');
    }
  }

  static Future<Map<String, dynamic>> loginJwt(
    String username,
    String password,
  ) async {
    final url = Uri.parse('$baseUrl/token/');
    final resp = await _innerClient.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    if (resp.statusCode == 200) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    } else {
      throw Exception('Login JWT fallo: ${resp.statusCode} ${resp.body}');
    }
  }
}
