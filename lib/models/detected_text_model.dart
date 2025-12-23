/// Modelo de datos para texto detectado con ubicación geográfica
class DetectedTextModel {
  final int? id;
  final String text;
  final String keyword;
  final double? latitude;
  final double? longitude;
  final DateTime timestamp;

  DetectedTextModel({
    this.id,
    required this.text,
    required this.keyword,
    this.latitude,
    this.longitude,
    required this.timestamp,
  });

  /// Convierte el modelo a un Map para insertar en la base de datos
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'keyword': keyword,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// Crea un modelo desde un Map de la base de datos
  factory DetectedTextModel.fromMap(Map<String, dynamic> map) {
    return DetectedTextModel(
      id: map['id'] as int?,
      text: map['text'] as String,
      keyword: map['keyword'] as String,
      latitude: map['latitude'] as double?,
      longitude: map['longitude'] as double?,
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }

  /// Copia el modelo con valores opcionales actualizados
  DetectedTextModel copyWith({
    int? id,
    String? text,
    String? keyword,
    double? latitude,
    double? longitude,
    DateTime? timestamp,
  }) {
    return DetectedTextModel(
      id: id ?? this.id,
      text: text ?? this.text,
      keyword: keyword ?? this.keyword,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  String toString() {
    return 'DetectedTextModel{id: $id, text: $text, keyword: $keyword, lat: $latitude, lng: $longitude, timestamp: $timestamp}';
  }
}
