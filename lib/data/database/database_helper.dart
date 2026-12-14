import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../../models/especie.dart';
import '../../models/avistamiento.dart';

class ItemAvistamientoRestaurar {
  final Especie? especieNueva;
  final int? especieExistenteId;
  final String? rarezaActualizada;
  final Avistamiento avistamiento;

  const ItemAvistamientoRestaurar({
    this.especieNueva,
    this.especieExistenteId,
    this.rarezaActualizada,
    required this.avistamiento,
  });
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) return _database!;
    _database = await _initDB('avidex.db');
    return _database!;
  }

  /// Cierra y limpia la referencia singleton de base de datos (útil en pruebas)
  static Future<void> resetDatabaseForTest() async {
    if (_database != null) {
      if (_database!.isOpen) {
        await _database!.close();
      }
      _database = null;
    }
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE avistamientos ADD COLUMN latitud REAL');
      await db.execute('ALTER TABLE avistamientos ADD COLUMN longitud REAL');
    }
    if (oldVersion < 3) {
      await db.execute(
        "ALTER TABLE especies ADD COLUMN rareza TEXT NOT NULL DEFAULT 'Común'",
      );
    }
    if (oldVersion < 4) {
      await _sincronizarCatalogoJson(db);
    }
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE especies (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        numero_catalogo TEXT NOT NULL,
        nombre_comun TEXT NOT NULL,
        nombre_cientifico TEXT NOT NULL,
        familia TEXT NOT NULL,
        habitat TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        imagen_guia_asset TEXT NOT NULL,
        desbloqueada INTEGER NOT NULL DEFAULT 0,
        rareza TEXT NOT NULL DEFAULT 'Común'
      )
    ''');

    await db.execute('''
      CREATE TABLE avistamientos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        especie_id INTEGER NOT NULL,
        ruta_foto_local TEXT NOT NULL,
        fecha_captura TEXT NOT NULL,
        lugar TEXT NOT NULL,
        latitud REAL,
        longitud REAL,
        camara_modelo TEXT,
        apertura TEXT,
        velocidad TEXT,
        iso TEXT,
        distancia_focal TEXT,
        notas TEXT,
        FOREIGN KEY (especie_id) REFERENCES especies (id) ON DELETE CASCADE
      )
    ''');

    await _sincronizarCatalogoJson(db);
  }

  Future<void> _sincronizarCatalogoJson(Database db) async {
    final jsonString =
        await rootBundle.loadString('assets/data/aves_costa_rica.json');
    final List<dynamic> listaJson = json.decode(jsonString);

    final existentes = await db.query('especies', columns: ['nombre_cientifico']);
    final nombresExistentes = existentes
        .map((e) => (e['nombre_cientifico'] as String).toLowerCase())
        .toSet();

    final batch = db.batch();

    for (final item in listaJson) {
      final cientifico = (item['nombre_cientifico'] as String).trim();
      if (!nombresExistentes.contains(cientifico.toLowerCase())) {
        batch.insert('especies', {
          'numero_catalogo': item['numero_catalogo'] ?? '000',
          'nombre_comun': item['nombre_comun'] ?? '',
          'nombre_cientifico': cientifico,
          'familia': item['familia'] ?? 'Sin familia',
          'habitat': item['habitat'] ?? '',
          'descripcion': item['descripcion'] ?? '',
          'imagen_guia_asset': 'assets/images/default_bird.png',
          'desbloqueada': 0,
          'rareza': item['rareza'] ?? 'Común',
        });
      }
    }

    await batch.commit(noResult: true);
  }

  Future<List<Especie>> getAllEspecies() async {
    final db = await instance.database;
    final result = await db.query('especies', orderBy: 'numero_catalogo ASC');
    return result.map((json) => Especie.fromMap(json)).toList();
  }

  Future<int> insertEspecie(Especie especie) async {
    final db = await instance.database;
    return await db.insert('especies', especie.toMap());
  }

  Future<int> actualizarRarezaEspecie(int especieId, String nuevaRareza) async {
    final db = await instance.database;
    return await db.update(
      'especies',
      {'rareza': nuevaRareza},
      where: 'id = ?',
      whereArgs: [especieId],
    );
  }

  Future<int> registrarAvistamiento(Avistamiento avistamiento) async {
    final db = await instance.database;

    return await db.transaction((txn) async {
      final id = await txn.insert('avistamientos', avistamiento.toMap());

      await txn.update(
        'especies',
        {'desbloqueada': 1},
        where: 'id = ?',
        whereArgs: [avistamiento.especieId],
      );

      return id;
    });
  }

  Future<void> restaurarLoteAtomico({
    required Map<String, Especie> nuevasEspeciesPorCientifico,
    required Map<int, String> rarezasPorEspecieId,
    required List<ItemAvistamientoRestaurar> items,
  }) async {
    final db = await instance.database;

    await db.transaction((txn) async {
      final idsCreadosPorCientifico = <String, int>{};

      for (final entry in nuevasEspeciesPorCientifico.entries) {
        final nuevoId = await txn.insert('especies', entry.value.toMap());
        idsCreadosPorCientifico[entry.key] = nuevoId;
      }

      for (final entry in rarezasPorEspecieId.entries) {
        await txn.update(
          'especies',
          {'rareza': entry.value},
          where: 'id = ?',
          whereArgs: [entry.key],
        );
      }

      final especiesADesbloquear = <int>{};

      for (final item in items) {
        int? especieIdDestino = item.especieExistenteId;
        if (especieIdDestino == null && item.especieNueva != null) {
          especieIdDestino = idsCreadosPorCientifico[
              item.especieNueva!.nombreCientifico.toLowerCase()];
        }
        if (especieIdDestino == null) {
          throw StateError('No se pudo resolver el ID de especie al restaurar.');
        }

        final mapaAv = item.avistamiento.toMap();
        mapaAv['especie_id'] = especieIdDestino;
        await txn.insert('avistamientos', mapaAv);
        especiesADesbloquear.add(especieIdDestino);
      }

      for (final idDesbloquear in especiesADesbloquear) {
        await txn.update(
          'especies',
          {'desbloqueada': 1},
          where: 'id = ?',
          whereArgs: [idDesbloquear],
        );
      }
    });
  }

  Future<List<Avistamiento>> getAvistamientosPorEspecie(int especieId) async {
    final db = await instance.database;
    final result = await db.query(
      'avistamientos',
      where: 'especie_id = ?',
      whereArgs: [especieId],
      orderBy: 'id DESC',
    );
    return result.map((json) => Avistamiento.fromMap(json)).toList();
  }

  Future<Avistamiento?> getFotoPrincipalEspecie(int especieId) async {
    final db = await instance.database;
    final result = await db.query(
      'avistamientos',
      where: 'especie_id = ?',
      whereArgs: [especieId],
      orderBy: 'id DESC',
      limit: 1,
    );
    if (result.isNotEmpty) {
      return Avistamiento.fromMap(result.first);
    }
    return null;
  }

  Future<void> establecerFotoPrincipal(
      int avistamientoId, int especieId) async {
    final db = await instance.database;
    final rows = await db.query(
      'avistamientos',
      where: 'id = ?',
      whereArgs: [avistamientoId],
    );
    if (rows.isEmpty) return;

    final data = Map<String, dynamic>.from(rows.first);
    data.remove('id');

    await db.transaction((txn) async {
      await txn.delete(
        'avistamientos',
        where: 'id = ?',
        whereArgs: [avistamientoId],
      );
      await txn.insert('avistamientos', data);
    });
  }

  Future<List<AvistamientoMapa>> getAvistamientosConGps() async {
    final db = await instance.database;
    final rows = await db.rawQuery('''
      SELECT a.*, e.nombre_comun, e.nombre_cientifico, e.numero_catalogo
      FROM avistamientos a
      INNER JOIN especies e ON a.especie_id = e.id
      WHERE a.latitud IS NOT NULL AND a.longitud IS NOT NULL
      ORDER BY a.id DESC
    ''');

    return rows.map((row) {
      return AvistamientoMapa(
        rutaFotoLocal: row['ruta_foto_local'] as String,
        fechaCaptura: row['fecha_captura'] as String,
        lugar: row['lugar'] as String,
        latitud: (row['latitud'] as num).toDouble(),
        longitud: (row['longitud'] as num).toDouble(),
        nombreComun: row['nombre_comun'] as String,
        nombreCientifico: row['nombre_cientifico'] as String,
        numeroCatalogo: row['numero_catalogo'] as String,
      );
    }).toList();
  }

  Future<void> eliminarAvistamiento(int avistamientoId, int especieId) async {
    final db = await instance.database;

    await db.transaction((txn) async {
      await txn.delete(
        'avistamientos',
        where: 'id = ?',
        whereArgs: [avistamientoId],
      );

      final restantes = await txn.query(
        'avistamientos',
        where: 'especie_id = ?',
        whereArgs: [especieId],
      );

      if (restantes.isEmpty) {
        await txn.update(
          'especies',
          {'desbloqueada': 0},
          where: 'id = ?',
          whereArgs: [especieId],
        );
      }
    });
  }
}