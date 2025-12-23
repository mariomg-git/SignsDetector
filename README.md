# Real Estate Detector 🏠📱

Aplicación Flutter multiplataforma que usa Google ML Kit para detectar texto en tiempo real desde la cámara, funcionando 100% offline. Diseñada para identificar anuncios de propiedades ("se vende", "for sale", etc.) mediante OCR en tiempo real.

## 🎯 Características

- ✅ Detección de texto en tiempo real con la cámara
- ✅ 100% Offline (Google ML Kit On-Device)
- ✅ Detección de palabras clave: "se vende", "for sale", "en venta", "vendo", "sale"
- ✅ Comparación case-insensitive y tolerante a acentos
- ✅ Resaltado visual del texto detectado
- ✅ Badge de alerta cuando se detecta texto objetivo
- ✅ Optimizado: procesa 5-10 frames por segundo
- ✅ Soporte para Android e iOS

## 🛠️ Tecnologías

- **Flutter** (SDK 3.0+)
- **Google ML Kit Text Recognition** (on-device)
- **Camera Plugin** (oficial)
- **Permission Handler**

## 📦 Estructura del Proyecto

```
lib/
├── main.dart                    # Punto de entrada
├── screens/
│   └── camera_view.dart         # Vista principal con cámara y overlay
├── services/
│   └── text_detector_service.dart  # Servicio de detección OCR
└── utils/
    └── keyword_matcher.dart     # Lógica de comparación de palabras clave

android/
├── app/
│   ├── build.gradle            # Configuración de build Android
│   └── src/main/
│       ├── AndroidManifest.xml # Permisos de cámara
│       └── kotlin/
│           └── MainActivity.kt

ios/
└── Runner/
    └── Info.plist              # Permisos de cámara iOS

pubspec.yaml                    # Dependencias
```

## 🚀 Instrucciones de Instalación

### Prerrequisitos

1. **Flutter SDK** instalado (versión 3.0 o superior)
   ```bash
   flutter --version
   ```

2. Para **Android**:
   - Android Studio con SDK instalado
   - Emulador Android o dispositivo físico con USB debugging habilitado

3. Para **iOS** (solo macOS):
   - Xcode 14 o superior
   - CocoaPods instalado
   - Simulador iOS o dispositivo físico

### Paso 1: Instalar Dependencias

Navega a la carpeta del proyecto y ejecuta:

```bash
cd RealEstateDetector
flutter pub get
```

### Paso 2: Ejecutar en Android

1. **Conectar un dispositivo Android** o iniciar un emulador:
   ```bash
   flutter devices
   ```

2. **Compilar y ejecutar**:
   ```bash
   flutter run
   ```

   O para una build release optimizada:
   ```bash
   flutter run --release
   ```

3. **Nota importante**: La primera ejecución puede tardar varios minutos mientras se descargan las dependencias de Gradle y se compila.

### Paso 3: Ejecutar en iOS (solo macOS)

1. **Instalar pods**:
   ```bash
   cd ios
   pod install
   cd ..
   ```

2. **Abrir Xcode** (opcional, para verificar configuración):
   ```bash
   open ios/Runner.xcworkspace
   ```

3. **Conectar un dispositivo iOS** o iniciar un simulador:
   ```bash
   flutter devices
   ```

4. **Compilar y ejecutar**:
   ```bash
   flutter run
   ```

   O para release:
   ```bash
   flutter run --release
   ```

### Solución de Problemas Comunes

#### Android

**Error: "SDK location not found"**
```bash
# Crear local.properties en android/ con:
sdk.dir=/ruta/a/tu/Android/sdk
```

**Error de permisos de cámara**
- Asegúrate de que `AndroidManifest.xml` contenga los permisos de cámara
- En el dispositivo: Settings > Apps > Real Estate Detector > Permissions > Camera > Allow

#### iOS

**Error: "CocoaPods not installed"**
```bash
sudo gem install cocoapods
```

**Error de firma de código**
- En Xcode: Runner > Signing & Capabilities > Team > Selecciona tu equipo de desarrollo

**Permisos de cámara**
- Verifica que `Info.plist` tenga `NSCameraUsageDescription`
- En el dispositivo: Settings > Privacy > Camera > Real Estate Detector > Allow

## 📊 Flujo de Datos

```
┌─────────────────┐
│  CameraImage    │  ←── Stream de la cámara (YUV420)
└────────┬────────┘
         │
         ↓
┌─────────────────────────┐
│ TextDetectorService     │  ←── Convierte a InputImage
│ (ML Kit)                │  ←── Ejecuta OCR on-device
└────────┬────────────────┘
         │
         ↓ RecognizedText
┌─────────────────────────┐
│ KeywordMatcher          │  ←── Normaliza texto
│                         │  ←── Busca palabras clave
└────────┬────────────────┘
         │
         ↓ List<String>
┌─────────────────────────┐
│ UI (CameraView)         │  ←── Actualiza overlay
│                         │  ←── Muestra badge si detecta
└─────────────────────────┘
```

### Descripción del Flujo

1. **Captura**: La cámara captura frames continuamente en formato YUV420
2. **Limitación**: Se procesan solo 1 de cada 6 frames (~5-10 FPS) para optimizar rendimiento
3. **Conversión**: `TextDetectorService` convierte `CameraImage` → `InputImage`
4. **OCR**: ML Kit procesa la imagen y extrae todo el texto detectado
5. **Matching**: `KeywordMatcher` normaliza el texto (case-insensitive, sin acentos) y busca palabras clave
6. **UI**: Si encuentra coincidencias, resalta el texto y muestra un badge verde

## ⚙️ Optimizaciones Implementadas

- **Throttling de frames**: Procesa 1 de cada 6 frames (no todos)
- **Flag isProcessing**: Evita procesamiento concurrente
- **ResolutionPreset.medium**: Balance entre calidad y rendimiento
- **Formato YUV420**: Óptimo para ML Kit
- **Liberación de recursos**: `dispose()` adecuado en servicios

## 🎨 Personalización

### Agregar más palabras clave

Edita [lib/utils/keyword_matcher.dart](lib/utils/keyword_matcher.dart):

```dart
final List<String> keywords = [
  'se vende',
  'for sale',
  'vendo',
  'en venta',
  'sale',
  // Agrega tus palabras aquí
  'alquiler',
  'rent',
];
```

### Cambiar frecuencia de procesamiento

Edita [lib/screens/camera_view.dart](lib/screens/camera_view.dart#L116):

```dart
// Cambiar el % para procesar más o menos frames
if (_frameCount % 6 != 0) return; // 6 = ~10 FPS, 3 = ~20 FPS, 12 = ~5 FPS
```

### Ajustar resolución de cámara

Edita [lib/screens/camera_view.dart](lib/screens/camera_view.dart#L92):

```dart
_cameraController = CameraController(
  widget.camera,
  ResolutionPreset.high, // low, medium, high, veryHigh, ultraHigh
  // ...
);
```

## 📝 Notas Importantes

1. **Rendimiento**: La detección funciona mejor con texto claro y bien iluminado
2. **Idioma**: Configurado para script latino (español, inglés, etc.)
3. **Offline**: No requiere conexión a internet una vez instalada
4. **Permisos**: La app solicitará permiso de cámara en el primer uso
5. **Batería**: El procesamiento continuo puede consumir batería; úsalo conscientemente

## 🐛 Debugging

Para ver logs de debugging:

```bash
flutter run --verbose
```

Los logs incluyen:
- Errores de inicialización de cámara
- Errores de procesamiento de imagen
- Número de bloques de texto detectados

## 📄 Licencia

Este proyecto es de código abierto y está disponible bajo la licencia MIT.

## 🤝 Contribuciones

Las contribuciones son bienvenidas. Por favor:

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## 📧 Soporte

Si encuentras algún problema o tienes preguntas:
- Abre un issue en el repositorio
- Verifica los logs con `flutter run --verbose`
- Revisa la documentación de [ML Kit](https://developers.google.com/ml-kit/vision/text-recognition)

---

**¡Listo para detectar propiedades! 🏠🔍**
