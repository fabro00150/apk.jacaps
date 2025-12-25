import 'dart:io';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:jappbe/models/usuario_model.dart';
import 'package:jappbe/services/api_service.dart';
import 'correction_lectura_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class OCRLecturaScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  final UsuarioModel usuario;

  const OCRLecturaScreen({
    Key? key,
    required this.cameras,
    required this.usuario,
  }) : super(key: key);

  @override
  _OCRLecturaScreenState createState() => _OCRLecturaScreenState();
}

class _OCRLecturaScreenState extends State<OCRLecturaScreen> {
  final _textRecognizer = TextRecognizer();
  CameraController? _cameraController;

  bool _isCapturing = false; // solo mientras toma la foto
  bool _isProcessing = false; // mientras corre el OCR
  bool _flashOn = false;

  late int _cameraIndex;
  double _currentZoomLevel = 1.0;
  double _maxZoom = 1.0;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    // Elegir cámara trasera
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
    _maxZoom = await _cameraController!.getMaxZoomLevel();
    _currentZoomLevel = await _cameraController!.getMinZoomLevel();

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null) return;
    try {
      if (_flashOn) {
        await _cameraController!.setFlashMode(FlashMode.off);
        setState(() => _flashOn = false);
      } else {
        await _cameraController!.setFlashMode(FlashMode.torch);
        setState(() => _flashOn = true);
      }
    } catch (e) {
      debugPrint('Error toggle flash: $e');
    }
  }

  Future<void> _setZoom(double zoom) async {
    if (_cameraController == null) return;
    if (zoom > _maxZoom) zoom = _maxZoom;
    if (zoom < 1.0) zoom = 1.0;

    await _cameraController!.setZoomLevel(zoom);
    setState(() => _currentZoomLevel = zoom);
  }

  Future<void> _takePicture() async {
    if (_cameraController == null || _isCapturing || _isProcessing) return;

    setState(() => _isCapturing = true);

    try {
      final picture = await _cameraController!.takePicture();

      // Apagar flash después de capturar
      if (_flashOn) {
        await _cameraController!.setFlashMode(FlashMode.off);
        setState(() => _flashOn = false);
      }

      await _procesarImagen(picture.path);
    } catch (e) {
      debugPrint('Error taking picture: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al capturar: $e')));
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _procesarImagen(String imagePath) async {
    setState(() => _isProcessing = true);

    try {
      final original = File(imagePath);

      // 1) directorio de documentos de la app (persistente)
      final appDir = await getApplicationDocumentsDirectory();
      final usuarioId = widget.usuario.id ?? 0;
      final now = DateTime.now();
      final anio = now.year;
      final mes = now.month.toString().padLeft(2, '0');
      final userDir = Directory(
        p.join(appDir.path, 'lecturas', '$usuarioId', '$anio', mes),
      );
      if (!await userDir.exists()) {
        await userDir.create(recursive: true);
      }

      final safeTimestamp = now.toIso8601String().replaceAll(
        RegExp(r'[^0-9]'),
        '',
      );
      final filename = 'lectura_${usuarioId}_${anio}${mes}_$safeTimestamp.jpg';
      final savedPath = p.join(userDir.path, filename);
      final savedFile = await original.copy(savedPath);

      debugPrint('Foto guardada como: $savedPath');

      // 4) cargar imagen para OCR (puedes usar savedFile o file, da igual)
      final bytes = await savedFile.readAsBytes();
      final fullImage = img.decodeImage(bytes)!;

      final width = fullImage.width;
      final height = (fullImage.height * 0.20).toInt();
      final x = ((fullImage.width - width) / 2).toInt();
      final y = ((fullImage.height - height) / 2).toInt();
      final segmentWidth = (width / 5).toInt();

      final List<int> valores = [];
      final List<Uint8List> segmentos = [];

      for (int i = 0; i < 5; i++) {
        final cropped = img.copyCrop(
          fullImage,
          x: x + i * segmentWidth,
          y: y,
          width: segmentWidth,
          height: height,
        );

        final segmentBytes = Uint8List.fromList(img.encodeJpg(cropped));
        segmentos.add(segmentBytes);

        final tempFile = File("${savedFile.parent.path}/segment_$i.jpg")
          ..writeAsBytesSync(segmentBytes);

        final inputImage = InputImage.fromFile(tempFile);
        final text = await _textRecognizer.processImage(inputImage);
        final digits = text.text.replaceAll(RegExp(r'[^0-9]'), '');

        final valor = digits.isEmpty ? 0 : int.parse(digits[0]);
        valores.add(valor);
        
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      }

      if (!mounted) return;

      // 5) pasar la foto renombrada a la pantalla de corrección
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder:
              (_) => CorrectionLecturaScreen(
                imageFile: savedFile, // usar savedFile
                initialValues: valores,
                usuario: widget.usuario,
                imagenSegmentos: segmentos,
              ),
        ),
      );
      if (result == true && mounted) {
        Navigator.pop(context, true); // indicar que se guardó una lectura
      }
    } catch (e) {      
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error procesando imagen: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lectura de Medidor')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final size = MediaQuery.of(context).size;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Lectura de Medidor'),
            Text(
              widget.usuario.nombres,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(_cameraController!),

          // Guías
          Positioned(
            top: size.height * 0.35,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (i) => Container(
                  width: size.width * 0.16,
                  height: size.height * 0.12,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.red, width: 2),
                  ),
                ),
              ),
            ),
          ),

          // Flash + zoom
          Positioned(
            top: 16,
            right: 16,
            child: Column(
              children: [
                FloatingActionButton(
                  mini: true,
                  onPressed: _toggleFlash,
                  backgroundColor: _flashOn ? Colors.amber : Colors.grey,
                  child: Icon(
                    _flashOn ? Icons.flash_on : Icons.flash_off,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Zoom\n${_currentZoomLevel.toStringAsFixed(1)}x',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),

          // Slider de zoom
          Positioned(
            bottom: 100,
            left: 0,
            right: 0,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 260,
                child: Row(
                  children: [
                    Expanded(
                      child: Slider(
                        value: _currentZoomLevel,
                        min: 1.0,
                        max: _maxZoom,
                        activeColor: Colors.white,
                        inactiveColor: Colors.white30,
                        onChanged: (value) => _setZoom(value),
                      ),
                    ),
                    Container(
                      width: 48,
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.all(6),
                      child: Center(
                        child: Text(
                          '${_currentZoomLevel.toStringAsFixed(1)}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Botón capturar
          Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: Center(
              child: ElevatedButton.icon(
                onPressed:
                    (_isCapturing || _isProcessing) ? null : _takePicture,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Capturar y escanear'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(50),
                  ),
                ),
              ),
            ),
          ),

          // Overlay de estado
          if (_isCapturing || _isProcessing)
            Container(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _isProcessing
                          ? 'Analizando números...'
                          : 'Capturando foto...',
                      style: const TextStyle(color: Colors.white, fontSize: 14),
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
