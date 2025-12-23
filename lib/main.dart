import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'screens/camera_view.dart';

/// Punto de entrada de la aplicación
void main() async {
  // Asegurar que los bindings de Flutter estén inicializados
  WidgetsFlutterBinding.ensureInitialized();

  // Obtener la lista de cámaras disponibles en el dispositivo
  final cameras = await availableCameras();
  
  // Verificar que hay al menos una cámara disponible
  if (cameras.isEmpty) {
    runApp(const ErrorApp(message: 'No se encontraron cámaras en el dispositivo'));
    return;
  }

  // Obtener la primera cámara trasera (o la primera disponible)
  final camera = cameras.firstWhere(
    (camera) => camera.lensDirection == CameraLensDirection.back,
    orElse: () => cameras.first,
  );

  runApp(RealEstateDetectorApp(camera: camera));
}

/// Widget principal de la aplicación
class RealEstateDetectorApp extends StatelessWidget {
  final CameraDescription camera;

  const RealEstateDetectorApp({
    Key? key,
    required this.camera,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Real Estate Detector',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: CameraView(camera: camera),
    );
  }
}

/// Widget de error cuando no hay cámaras disponibles
class ErrorApp extends StatelessWidget {
  final String message;

  const ErrorApp({
    Key? key,
    required this.message,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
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
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
