import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/text_detector_service.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import '../models/detected_text_model.dart';
import '../utils/keyword_matcher.dart';
import 'history_screen.dart';

/// Vista principal de la cámara con detección de texto en tiempo real
class CameraView extends StatefulWidget {
  final CameraDescription camera;

  const CameraView({
    Key? key,
    required this.camera,
  }) : super(key: key);

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> with WidgetsBindingObserver {
  // Controlador de la cámara
  CameraController? _cameraController;
  
  // Servicios
  late TextDetectorService _textDetectorService;
  late KeywordMatcher _keywordMatcher;
  late DatabaseService _databaseService;
  late LocationService _locationService;
  
  // Estado de la aplicación
  bool _isInitialized = false;
  bool _isProcessing = false;
  bool _permissionGranted = false;
  
  // Texto reconocido y palabras clave detectadas
  RecognizedText? _recognizedText;
  List<String> _detectedKeywords = [];
  Set<String> _savedKeywords = {}; // Para evitar guardar duplicados en la misma sesión
  
  // Timer para controlar la frecuencia de procesamiento
  Timer? _processingTimer;
  
  // Contador de frames procesados (para debugging)
  int _frameCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    // Inicializar servicios
    _textDetectorService = TextDetectorService();
    _keywordMatcher = KeywordMatcher();
    _databaseService = DatabaseService();
    _locationService = LocationService();
    
    // Solicitar permisos e inicializar cámara
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _processingTimer?.cancel();
    _cameraController?.dispose();
    _textDetectorService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    
    // Manejar el ciclo de vida de la app
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  /// Solicita permisos de cámara e inicializa el controlador
  Future<void> _initializeCamera() async {
    // Solicitar permiso de cámara
    final status = await Permission.camera.request();
    
    if (!status.isGranted) {
      setState(() {
        _permissionGranted = false;
      });
      return;
    }
    
    setState(() {
      _permissionGranted = true;
    });

    // Inicializar el controlador de la cámara
    _cameraController = CameraController(
      widget.camera,
      ResolutionPreset.medium, // Resolución media para balance entre calidad y rendimiento
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420, // Formato YUV para mejor compatibilidad con ML Kit
    );

    try {
      await _cameraController!.initialize();
      
      // Iniciar el stream de imágenes
      await _cameraController!.startImageStream(_processCameraImage);
      
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      debugPrint('Error inicializando cámara: $e');
    }
  }

  /// Procesa cada frame de la cámara
  /// Usa un flag para evitar procesamiento concurrente
  Future<void> _processCameraImage(CameraImage image) async {
    // Evitar procesamiento concurrente
    if (_isProcessing) return;
    
    // Limitar el procesamiento a ~5-10 FPS (cada 200ms)
    _frameCount++;
    if (_frameCount % 6 != 0) return; // Procesar 1 de cada 6 frames
    
    _isProcessing = true;

    try {
      // Detectar texto en la imagen
      final recognizedText = await _textDetectorService.detectText(image);
      
      // Extraer todos los textos detectados
      final List<String> detectedTexts = [];
      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          detectedTexts.add(line.text);
        }
      }
      
      // Buscar palabras clave en los textos detectados
      final keywords = _keywordMatcher.findAllKeywords(detectedTexts);
      
      // Guardar en base de datos si se detectaron nuevas palabras clave
      if (keywords.isNotEmpty) {
        await _saveDetectedTexts(keywords, detectedTexts);
      }
      
      // Actualizar UI si hay cambios
      if (mounted) {
        setState(() {
          _recognizedText = recognizedText;
          _detectedKeywords = keywords;
        });
      }
    } catch (e) {
      debugPrint('Error procesando imagen: $e');
    } finally {
      _isProcessing = false;
    }
  }

  /// Guarda los textos detectados en la base de datos con ubicación
  Future<void> _saveDetectedTexts(List<String> keywords, List<String> allTexts) async {
    for (final keyword in keywords) {
      // Evitar duplicados en la misma sesión
      if (_savedKeywords.contains(keyword)) continue;
      
      try {
        // Obtener ubicación actual
        final coordinates = await _locationService.getCurrentCoordinates();
        
        // Buscar el texto completo que contiene la palabra clave
        String fullText = '';
        for (final text in allTexts) {
          if (_keywordMatcher.findKeyword(text) == keyword) {
            fullText = text;
            break;
          }
        }
        
        // Crear modelo y guardar en base de datos
        final model = DetectedTextModel(
          text: fullText.isNotEmpty ? fullText : keyword,
          keyword: keyword,
          latitude: coordinates?['latitude'],
          longitude: coordinates?['longitude'],
          timestamp: DateTime.now(),
        );
        
        await _databaseService.insertDetectedText(model);
        _savedKeywords.add(keyword);
        
        debugPrint('✅ Guardado en BD: $keyword (${coordinates?['latitude']}, ${coordinates?['longitude']})');
      } catch (e) {
        debugPrint('❌ Error guardando en BD: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_permissionGranted) {
      return _buildPermissionDeniedView();
    }

    if (!_isInitialized || _cameraController == null) {
      return _buildLoadingView();
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Vista de la cámara
          _buildCameraPreview(),
          
          // Overlay con rectángulos de texto detectado
          if (_recognizedText != null)
            _buildTextOverlay(),
          
          // Badge de alerta cuando se detectan palabras clave
          if (_detectedKeywords.isNotEmpty)
            _buildDetectionBadge(),
          
          // Panel de información superior
          _buildInfoPanel(),
          
          // Botón flotante para abrir historial
          _buildHistoryButton(),
        ],
      ),
    );
  }

  /// Construye la vista previa de la cámara
  Widget _buildCameraPreview() {
    final controller = _cameraController!;
    final size = MediaQuery.of(context).size;
    
    // Calcular el scale para llenar la pantalla
    var scale = size.aspectRatio * controller.value.aspectRatio;
    
    if (scale < 1) scale = 1 / scale;

    return Center(
      child: Transform.scale(
        scale: scale,
        child: CameraPreview(controller),
      ),
    );
  }

  /// Construye el overlay con los rectángulos de texto detectado
  Widget _buildTextOverlay() {
    return CustomPaint(
      painter: TextDetectionPainter(
        recognizedText: _recognizedText!,
        keywordMatcher: _keywordMatcher,
      ),
    );
  }

  /// Construye el badge de alerta cuando se detectan palabras clave
  Widget _buildDetectionBadge() {
    return Positioned(
      top: 100,
      left: 0,
      right: 0,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.9),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withOpacity(0.5),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '¡DETECTADO!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _detectedKeywords.join(', ').toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Construye el panel de información superior
  Widget _buildInfoPanel() {
    return Positioned(
      top: 40,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Real Estate Detector',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _isProcessing 
                  ? 'Procesando...' 
                  : 'Buscando: ${_keywordMatcher.keywords.join(", ")}',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 12,
              ),
            ),
            if (_recognizedText != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.text_fields,
                    size: 14,
                    color: Colors.blue.withOpacity(0.8),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Texto detectado: ${_recognizedText!.blocks.length} bloques',
                    style: TextStyle(
                      color: Colors.blue.withOpacity(0.8),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
            if (_detectedKeywords.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.save_alt,
                    size: 14,
                    color: Colors.green.withOpacity(0.9),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '¡Anuncio guardado!',
                    style: TextStyle(
                      color: Colors.green.withOpacity(0.9),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Botón flotante para abrir el historial
  Widget _buildHistoryButton() {
    return Positioned(
      bottom: 30,
      right: 20,
      child: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const HistoryScreen(),
            ),
          );
        },
        backgroundColor: Colors.blue,
        icon: const Icon(Icons.history),
        label: const Text('Historial'),
      ),
    );
  }

  /// Vista de carga
  Widget _buildLoadingView() {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.blue),
            SizedBox(height: 20),
            Text(
              'Inicializando cámara...',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  /// Vista cuando se niegan los permisos
  Widget _buildPermissionDeniedView() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.camera_alt_outlined,
                size: 80,
                color: Colors.red,
              ),
              const SizedBox(height: 20),
              const Text(
                'Permiso de cámara requerido',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Esta aplicación necesita acceso a la cámara para detectar texto en tiempo real.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () async {
                  await openAppSettings();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 15,
                  ),
                ),
                child: const Text(
                  'Abrir Configuración',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// CustomPainter para dibujar rectángulos alrededor del texto detectado
class TextDetectionPainter extends CustomPainter {
  final RecognizedText recognizedText;
  final KeywordMatcher keywordMatcher;

  TextDetectionPainter({
    required this.recognizedText,
    required this.keywordMatcher,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Paint para rectángulos normales (texto detectado general)
    final Paint normalPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.blue.withOpacity(0.4);

    // Paint para fondo de texto general
    final Paint normalBackgroundPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.blue.withOpacity(0.05);

    // Paint para rectángulos de palabras clave (ANUNCIOS)
    final Paint highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..color = Colors.green;

    // Paint para fondo de palabras clave (ANUNCIOS)
    final Paint backgroundPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.green.withOpacity(0.3);

    // Procesar cada bloque de texto
    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        final boundingBox = line.boundingBox;
        final rect = Rect.fromLTRB(
          boundingBox.left,
          boundingBox.top,
          boundingBox.right,
          boundingBox.bottom,
        );

        // Verificar si esta línea contiene una palabra clave (ANUNCIO)
        final keyword = keywordMatcher.findKeyword(line.text);
        
        if (keyword != null) {
          // ES UN ANUNCIO - Resaltar con verde brillante
          canvas.drawRect(rect, backgroundPaint);
          canvas.drawRect(rect, highlightPaint);
        } else {
          // ES TEXTO GENERAL - Resaltar levemente en azul
          canvas.drawRect(rect, normalBackgroundPaint);
          canvas.drawRect(rect, normalPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant TextDetectionPainter oldDelegate) {
    return oldDelegate.recognizedText != recognizedText;
  }
}
