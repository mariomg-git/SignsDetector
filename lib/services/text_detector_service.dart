import 'dart:typed_data';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Servicio que encapsula la lógica de detección de texto usando ML Kit.
/// Maneja la conversión de frames de cámara a imágenes procesables y
/// la extracción de texto reconocido.
class TextDetectorService {
  // Instancia del reconocedor de texto de ML Kit
  late final TextRecognizer _textRecognizer;
  
  // Flag para rastrear si el servicio está inicializado
  bool _isInitialized = false;

  /// Constructor: inicializa el reconocedor de texto
  TextDetectorService() {
    _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    _isInitialized = true;
  }

  /// Getter para verificar el estado de inicialización
  bool get isInitialized => _isInitialized;

  /// Procesa una imagen de cámara y extrae el texto reconocido.
  /// 
  /// [image] - La imagen capturada desde la cámara
  /// 
  /// Retorna un objeto [RecognizedText] con todos los elementos de texto
  /// detectados, incluyendo bloques, líneas y elementos individuales.
  Future<RecognizedText> detectText(CameraImage image) async {
    if (!_isInitialized) {
      throw Exception('TextDetectorService no está inicializado');
    }

    // Convertir CameraImage a InputImage para ML Kit
    final inputImage = _convertCameraImage(image);
    
    // Procesar la imagen con ML Kit
    final recognizedText = await _textRecognizer.processImage(inputImage);
    
    return recognizedText;
  }

  /// Convierte una CameraImage (del plugin camera) a InputImage (para ML Kit).
  /// 
  /// Esta conversión es necesaria porque ML Kit requiere su propio formato
  /// de imagen con metadatos específicos sobre orientación y formato.
  InputImage _convertCameraImage(CameraImage image) {
    // Obtener el plano de bytes de la imagen (usualmente el primer plano en YUV)
    final bytes = Uint8List.fromList(
      image.planes.fold<List<int>>(
        [],
        (List<int> previousValue, element) => previousValue..addAll(element.bytes),
      ),
    );

    // Determinar el formato de imagen
    final InputImageFormat imageFormat = 
        InputImageFormatValue.fromRawValue(image.format.raw) ?? 
        InputImageFormat.nv21;

    // Crear metadatos de la imagen
    final inputImageMetadata = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: InputImageRotation.rotation0deg, // Ajustar según orientación
      format: imageFormat,
      bytesPerRow: image.planes.isNotEmpty ? image.planes[0].bytesPerRow : image.width,
    );

    // Retornar InputImage completo
    return InputImage.fromBytes(
      bytes: bytes,
      metadata: inputImageMetadata,
    );
  }

  /// Libera los recursos del reconocedor de texto.
  /// Debe llamarse cuando la vista se destruya para evitar memory leaks.
  void dispose() {
    if (_isInitialized) {
      _textRecognizer.close();
      _isInitialized = false;
    }
  }
}
