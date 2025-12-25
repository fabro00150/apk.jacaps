import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:jappbe/models/asistencia_model.dart';
import 'package:jappbe/models/evento_model.dart';
import 'package:jappbe/repositories/asistencia_repository.dart';
import 'package:jappbe/repositories/usuario_repository.dart';

class BarcodeAsistenciaScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  final EventoModel evento;

  const BarcodeAsistenciaScreen({
    Key? key,
    required this.cameras,
    required this.evento,
  }) : super(key: key);

  @override
  _BarcodeAsistenciaScreenState createState() =>
      _BarcodeAsistenciaScreenState();
}

class _BarcodeAsistenciaScreenState extends State<BarcodeAsistenciaScreen> {
  final BarcodeScanner _barcodeScanner = BarcodeScanner();

  CameraController? _cameraController;
  late int _cameraIndex;
  bool _isScanning = false;
  bool _isTorchOn = false;
  bool _isProcessing = false;

  String? _lastScannedCode;
  DateTime _lastScanTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      for (var i = 0; i < widget.cameras.length; i++) {
        if (widget.cameras[i].lensDirection == CameraLensDirection.back) {
          _cameraIndex = i;
          break;
        }
      }

      final camera = widget.cameras[_cameraIndex];
      _cameraController = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (!mounted) return;

      _startScanning();
      setState(() {});
    } catch (e) {
      debugPrint('Error inicializando cámara: $e');
    }
  }

  void _startScanning() {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    _isScanning = true;
    _scanLoop();
  }

  Future<void> _scanLoop() async {
    while (_isScanning && mounted && _cameraController != null) {
      try {
        final picture = await _cameraController!.takePicture();
        final inputImage = InputImage.fromFilePath(picture.path);
        final barcodes = await _barcodeScanner.processImage(inputImage);

        for (final barcode in barcodes) {
          final rawValue = barcode.displayValue ?? barcode.rawValue ?? '';
          if (rawValue.isEmpty) continue;

          final now = DateTime.now();
          if (rawValue == _lastScannedCode &&
              now.difference(_lastScanTime).inMilliseconds < 1200) {
            continue;
          }

          _lastScannedCode = rawValue;
          _lastScanTime = now;          

          if (!_isProcessing) {
            await _procesarCodigoBarras(rawValue);
          }
          break;
        }
      } catch (e) {
        debugPrint('Error escaneando: $e');
      }

      await Future.delayed(const Duration(milliseconds: 500));
    }
  }

  Future<void> _procesarCodigoBarras(String cedula) async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      debugPrint('Buscando usuario con cédula: $cedula');

      final usuarios = await UsuarioRepository.getUsuarios();
      final usuario = usuarios.firstWhere(
        (u) => u.dniCedula == cedula,
        orElse: () => throw Exception('Usuario no encontrado para $cedula'),
      );

      debugPrint('Usuario encontrado: ${usuario.nombres}');

      final asistencia = AsistenciaModel(
        id: null,
        usuario: usuario.id ?? 0,
        evento: widget.evento.id!,
        asistio: true,
        fechaHora: widget.evento.fecha,
        createdAt: null,
        updatedAt: null,
      );

      await AsistenciaRepository.create(asistencia);
      await AsistenciaRepository.syncWithServer();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${usuario.nombres} - Asistencia marcada'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error procesando código: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _toggleTorch() async {
    if (_cameraController == null) return;
    try {
      if (_isTorchOn) {
        await _cameraController!.setFlashMode(FlashMode.off);
        setState(() => _isTorchOn = false);
      } else {
        await _cameraController!.setFlashMode(FlashMode.torch);
        setState(() => _isTorchOn = true);
      }
    } catch (e) {
      debugPrint('Error toggle torch: $e');
    }
  }

  @override
  void dispose() {
    _isScanning = false;
    _cameraController?.dispose();
    _barcodeScanner.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lector de Códigos')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Lector - ${widget.evento.nombre}'),
        actions: [
          IconButton(
            icon: Icon(_isTorchOn ? Icons.flash_on : Icons.flash_off),
            color: _isTorchOn ? Colors.amber : Colors.white,
            onPressed: _toggleTorch,
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(_cameraController!),

          Center(
            child: Container(
              width: 280,
              height: 180,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red, width: 3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Text(
                  'Apunte el código de barras / QR aquí',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),

          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  const Text(
                    'Escaneando...',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  if (_lastScannedCode != null)
                    Text(
                      'Último: $_lastScannedCode',
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ),

          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Procesando asistencia...',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
