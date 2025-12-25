import 'package:flutter/material.dart';

import 'screens/usuario/list_usuario_screen.dart';
import 'screens/usuario/form_usuario_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/lecturas/list_lectura_screen.dart';
import 'screens/evento/list_evento_screen.dart';
import 'screens/login/login.dart';

import 'repositories/usuario_repository.dart';
import 'repositories/lectura_repository.dart';
import 'repositories/asistencia_repository.dart';
import 'repositories/evento_repository.dart';
import 'repositories/auth_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final authRepo = AuthRepository();
  final loggedUser = await authRepo.getLoggedUser();
  final bool isLoggedIn = loggedUser != null;

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class AppInitializer {
  static bool _initialized = false;

  static Future<void> inicializarApp() async {
    if (_initialized) return;
    _initialized = true;

    await Future.wait([
      AsistenciaRepository.syncWithServer(),
      LecturaRepository.syncWithServer(),            
    ]);

    await Future.wait([
      UsuarioRepository.syncWithServer(), 
      EventoRepository.syncWithServer(),
    ]);
    
  }
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "J.AAP.B.E",
      debugShowCheckedModeBanner: false,
      routes: {
        '/menu': (context) => MenuScreen(),
        '/usuario/list': (context) => ListUsuarioScreen(),
        '/usuario/form': (context) => FormUsuarioScreen(),
        '/lectura/list': (context) => ListLecturaScreen(),
        '/evento/list': (context) => ListEventoScreen(),
        '/login': (context) => LoginScreen(),
      },
      home: isLoggedIn ? MenuScreen() : LoginScreen(),
    );
  }
}
