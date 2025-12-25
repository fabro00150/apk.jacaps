import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:jappbe/models/usuario_model.dart';
import 'package:jappbe/models/lectura_model.dart';
import 'package:jappbe/repositories/lectura_repository.dart';

class CorrectionLecturaScreen extends StatefulWidget {
  final File imageFile;
  final List<int> initialValues;
  final UsuarioModel usuario;

  const CorrectionLecturaScreen({
    Key? key,
    required this.imageFile,
    required this.initialValues,
    required this.usuario,
    required List<Uint8List> imagenSegmentos,
  }) : super(key: key);

  @override
  _CorrectionLecturaScreenState createState() =>
      _CorrectionLecturaScreenState();
}

class _CorrectionLecturaScreenState extends State<CorrectionLecturaScreen> {
  late List<int> selectedValues;
  late int _mes;
  late int _anio;
  bool _isLoading = false;
  LecturaModel? _lecturaAnterior;
  LecturaModel? _lecturaExistente;

  @override
  void initState() {
    super.initState();
    selectedValues = List.from(widget.initialValues);
    final ahora = DateTime.now();
    _mes = ahora.month;
    _anio = ahora.year;
    _loadLecturaPrevia();
  }

  Future<void> _loadLecturaPrevia() async {
    // Obtener lectura anterior
    final anterior = await LecturaRepository.getLecturaAnterior(
      widget.usuario.id ?? 0,
      _mes,
      _anio,
    );

    // Obtener lectura existente del mes/año actual
    final existente = await LecturaRepository.getLecturaMesAnio(
      widget.usuario.id ?? 0,
      _mes,
      _anio,
    );

    setState(() {
      _lecturaAnterior = anterior;
      _lecturaExistente = existente;
    });
  }

  Widget buildSelector(int index) {
    return SizedBox(
      height: 150,
      width: 60,
      child: CupertinoPicker(
        itemExtent: 50,
        scrollController: FixedExtentScrollController(
          initialItem: selectedValues[index],
        ),
        onSelectedItemChanged: (value) {
          selectedValues[index] = value;
        },
        children: List.generate(
          10,
          (i) =>
              Center(child: Text('$i', style: const TextStyle(fontSize: 24))),
        ),
      ),
    );
  }

  Future<void> _guardar() async {
    if (_isLoading) return; // evita doble toque
    final consumoFinal = int.parse(selectedValues.join());

    // Validar mes/año permitidos => solo actual o anterior)
    final ahora = DateTime.now();
    final mesActual = ahora.month;
    final anioActual = ahora.year;

    // Fecha seleccionada
    final seleccion = DateTime(_anio, _mes, 1);
    final actual = DateTime(anioActual, mesActual, 1);

    // Mes anterior al actual
    final mesAnteriorDate = DateTime(
      mesActual == 1 ? anioActual - 1 : anioActual,
      mesActual == 1 ? 12 : mesActual - 1,
      1,
    );

    final esMesActual = seleccion == actual;
    final esMesAnterior = seleccion == mesAnteriorDate;

    if (!esMesActual && !esMesAnterior) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Solo se puede registrar la lectura del mes actual o del mes anterior',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validaciones
    if (_lecturaAnterior != null && consumoFinal < _lecturaAnterior!.consumo) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ' Error: La lectura (${consumoFinal}m³) no puede ser menor que la anterior (${_lecturaAnterior!.consumo}m³)',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (consumoFinal < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(' Error: El consumo no puede ser negativo'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final lectura = LecturaModel(
        id: _lecturaExistente?.id,
        consumo: consumoFinal,
        mes: _mes,
        anio: _anio,
        usuarioId: widget.usuario.id ?? 0,
        fotoPath: widget.imageFile.path,
      );

      print('Guardando lectura: ${consumoFinal}m³ - $_mes/$_anio');
      await LecturaRepository.createOrUpdate(lectura);
      print('Lectura guardada localmente');

      print('Sincronizando...');
      await LecturaRepository.syncWithServer();
      print('Lectura sincronizada');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _lecturaExistente != null
                  ? 'Lectura actualizada'
                  : 'Lectura guardada',
            ),
          ),
        );
        Navigator.pop(context, true); // Correction
        Navigator.pop(context, true); // OCR -> vuelve a la lista
      }
    } catch (e) {
      print('Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final consumoFinal = selectedValues.join();
    final esActualizacion = _lecturaExistente != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Corrección Manual')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Imagen
            Image.file(widget.imageFile, height: 150),
            const SizedBox(height: 20),

            // Info usuario
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.usuario.nombres,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Cédula: ${widget.usuario.dniCedula}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ← NUEVA: Mostrar lectura anterior
            if (_lecturaAnterior != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lectura Anterior:',
                          style: TextStyle(fontSize: 12),
                        ),
                        Text(
                          '${_lecturaAnterior!.consumo}m³ - ${_lecturaAnterior!.mes}/${_lecturaAnterior!.anio}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange),
                ),
                child: const Text(
                  'Primera lectura registrada',
                  style: TextStyle(color: Colors.orange, fontSize: 12),
                ),
              ),

            const SizedBox(height: 20),

            // ← NUEVA: Indicar si es actualización
            if (esActualizacion)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber[100],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.edit, size: 16, color: Colors.orange),
                    const SizedBox(width: 8),
                    const Text(
                      'Modo actualización: Se reemplazará la lectura existente',
                      style: TextStyle(fontSize: 11, color: Colors.orange),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),

            // Selector de dígitos
            const Text(
              'Ajusta los dígitos:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) => buildSelector(i)),
            ),
            const SizedBox(height: 20),

            // Resultado
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green),
              ),
              child: Column(
                children: [
                  const Text('Lectura Final:', style: TextStyle(fontSize: 12)),
                  Text(
                    consumoFinal,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const Text('m³', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Selector mes/año
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mes:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      DropdownButton<int>(
                        value: _mes,
                        isExpanded: true,
                        items: List.generate(
                          12,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text('${i + 1}'),
                          ),
                        ),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _mes = value);
                            _loadLecturaPrevia();
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Año:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      DropdownButton<int>(
                        value: _anio,
                        isExpanded: true,
                        items: List.generate(
                          5,
                          (i) => DropdownMenuItem(
                            value: DateTime.now().year - 2 + i,
                            child: Text('${DateTime.now().year - 2 + i}'),
                          ),
                        ),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _anio = value);
                            _loadLecturaPrevia();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Botón guardar
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _guardar,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor:
                      esActualizacion ? Colors.orange : Colors.green,
                ),
                child:
                    _isLoading
                        ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                        : Text(
                          esActualizacion
                              ? 'Actualizar Lectura'
                              : 'Guardar Lectura',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
