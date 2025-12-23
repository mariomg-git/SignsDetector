import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/detected_text_model.dart';

/// Servicio de base de datos SQLite para gestionar textos detectados
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal();

  /// Obtiene la instancia de la base de datos
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Inicializa la base de datos
  Future<Database> _initDatabase() async {
    // Obtener la ruta de la base de datos
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'real_estate_detector.db');

    // Abrir/crear la base de datos
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  /// Crea las tablas cuando se crea la base de datos por primera vez
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE detected_texts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        text TEXT NOT NULL,
        keyword TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        timestamp TEXT NOT NULL
      )
    ''');
  }

  /// Inserta un nuevo texto detectado en la base de datos
  Future<int> insertDetectedText(DetectedTextModel model) async {
    final db = await database;
    return await db.insert(
      'detected_texts',
      model.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Obtiene todos los textos detectados
  Future<List<DetectedTextModel>> getAllDetectedTexts() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'detected_texts',
      orderBy: 'timestamp DESC',
    );

    return List.generate(maps.length, (i) {
      return DetectedTextModel.fromMap(maps[i]);
    });
  }

  /// Obtiene textos detectados por palabra clave
  Future<List<DetectedTextModel>> getDetectedTextsByKeyword(String keyword) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'detected_texts',
      where: 'keyword = ?',
      whereArgs: [keyword],
      orderBy: 'timestamp DESC',
    );

    return List.generate(maps.length, (i) {
      return DetectedTextModel.fromMap(maps[i]);
    });
  }

  /// Obtiene textos detectados en un rango de fechas
  Future<List<DetectedTextModel>> getDetectedTextsByDateRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'detected_texts',
      where: 'timestamp BETWEEN ? AND ?',
      whereArgs: [startDate.toIso8601String(), endDate.toIso8601String()],
      orderBy: 'timestamp DESC',
    );

    return List.generate(maps.length, (i) {
      return DetectedTextModel.fromMap(maps[i]);
    });
  }

  /// Obtiene un texto detectado por ID
  Future<DetectedTextModel?> getDetectedTextById(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'detected_texts',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return DetectedTextModel.fromMap(maps.first);
  }

  /// Actualiza un texto detectado
  Future<int> updateDetectedText(DetectedTextModel model) async {
    final db = await database;
    return await db.update(
      'detected_texts',
      model.toMap(),
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  /// Elimina un texto detectado por ID
  Future<int> deleteDetectedText(int id) async {
    final db = await database;
    return await db.delete(
      'detected_texts',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Elimina todos los textos detectados
  Future<int> deleteAllDetectedTexts() async {
    final db = await database;
    return await db.delete('detected_texts');
  }

  /// Cuenta el total de textos detectados
  Future<int> getDetectedTextsCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM detected_texts');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Cierra la base de datos
  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}
