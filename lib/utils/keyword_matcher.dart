import 'dart:ui' as ui;

/// Servicio para normalizar y comparar texto detectado con palabras clave objetivo.
/// Maneja comparaciones case-insensitive y tolerantes a acentos.
class KeywordMatcher {
  // Lista de palabras clave a detectar
  final List<String> keywords = [
    'se vende',
    'for sale',
    'vendo',
    'en venta',
    'sale',
  ];

  /// Normaliza el texto removiendo acentos y convirtiendo a minúsculas
  String _normalizeText(String text) {
    // Mapa de caracteres con acentos a sin acentos
    const Map<String, String> accentMap = {
      'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u',
      'Á': 'a', 'É': 'e', 'Í': 'i', 'Ó': 'o', 'Ú': 'u',
      'ñ': 'n', 'Ñ': 'n',
      'ü': 'u', 'Ü': 'u',
    };

    String normalized = text.toLowerCase();
    
    accentMap.forEach((accented, plain) {
      normalized = normalized.replaceAll(accented, plain);
    });

    return normalized;
  }

  /// Verifica si el texto contiene alguna de las palabras clave
  /// Retorna la palabra clave encontrada o null si no hay coincidencia
  String? findKeyword(String text) {
    final normalizedText = _normalizeText(text);
    
    for (final keyword in keywords) {
      final normalizedKeyword = _normalizeText(keyword);
      if (normalizedText.contains(normalizedKeyword)) {
        return keyword; // Retorna la palabra clave original (sin normalizar)
      }
    }
    
    return null;
  }

  /// Verifica múltiples textos y retorna todas las coincidencias encontradas
  List<String> findAllKeywords(List<String> texts) {
    final Set<String> foundKeywords = {};
    
    for (final text in texts) {
      final keyword = findKeyword(text);
      if (keyword != null) {
        foundKeywords.add(keyword);
      }
    }
    
    return foundKeywords.toList();
  }

  /// Calcula el centro del rectángulo delimitador
  ui.Offset calculateCenter(ui.Rect boundingBox) {
    return ui.Offset(
      boundingBox.left + (boundingBox.width / 2),
      boundingBox.top + (boundingBox.height / 2),
    );
  }
}
