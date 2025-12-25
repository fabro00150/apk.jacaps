// lib/screens/eventos/list_evento_screen.dart
import 'package:flutter/material.dart';
import 'package:jappbe/models/evento_model.dart';
import 'package:jappbe/repositories/evento_repository.dart';
import 'package:jappbe/screens/asistencias/list_asistencias_screen.dart';

class ListEventoScreen extends StatefulWidget {
  const ListEventoScreen({Key? key}) : super(key: key);

  @override
  State<ListEventoScreen> createState() => _ListEventoScreenState();
}

class _ListEventoScreenState extends State<ListEventoScreen> {
  bool _isLoading = true;
  List<EventoModel> _eventos = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarEventos();
  }

  Future<void> _cargarEventos() async {
    try {
      // forzar sync al entrar
      await EventoRepository.syncWithServer();
      final eventos = await EventoRepository.getEventos();
      setState(() {
        _eventos = eventos;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text('Eventos')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Eventos')),
        body: Center(child: Text('Error: $_error')),
      );
    }

    if (_eventos.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('Eventos')),
        body: Center(child: Text('No hay eventos')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Eventos')),
      body: ListView.builder(
        itemCount: _eventos.length,
        itemBuilder: (context, index) {
          final evento = _eventos[index];
          return ListTile(
            title: Text(evento.nombre),
            subtitle: Text(
              '${evento.fecha.day}/${evento.fecha.month}/${evento.fecha.year} - ${evento.lugar}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ListAsistenciaScreen(evento: evento),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
