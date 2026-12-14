import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:avidex/core/services/backup_service.dart';
import 'package:avidex/data/database/database_helper.dart';
import 'package:avidex/models/avistamiento.dart';
import 'package:avidex/models/especie.dart';

typedef JsonMap = Map<String, dynamic>;
typedef MapaFotos = Map<String, List<int>>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory sandboxDir;

  setUp(() async {
    sandboxDir = await Directory.systemTemp.createTemp('avidex_test_');

    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getTemporaryDirectory' ||
          call.method == 'getApplicationDocumentsDirectory') {
        return sandboxDir.path;
      }
      return null;
    });

    await DatabaseHelper.resetDatabaseForTest();
    final dbPath = p.join(await getDatabasesPath(), 'avidex.db');
    await deleteDatabase(dbPath);
  });

  tearDown(() async {
    await DatabaseHelper.resetDatabaseForTest();
    if (await sandboxDir.exists()) {
      await sandboxDir.delete(recursive: true);
    }
  });

  File crearZipRespaldo({
    required String nombreZip,
    required List<JsonMap> especiesJson,
    MapaFotos fotos = const {},
  }) {
    final archive = Archive();
    final jsonBytes = utf8.encode(json.encode(especiesJson));
    archive.addFile(
      ArchiveFile('respaldo/avidex_coleccion.json', jsonBytes.length, jsonBytes),
    );
    for (final entry in fotos.entries) {
      archive.addFile(
        ArchiveFile(
          'respaldo/fotos/${entry.key}',
          entry.value.length,
          entry.value,
        ),
      );
    }
    final zipBytes = ZipEncoder().encode(archive)!;
    final file = File(p.join(sandboxDir.path, nombreZip));
    file.writeAsBytesSync(zipBytes);
    return file;
  }

  test('1. ZIP repetido omite duplicados de forma idempotente', () async {
    final zip = crearZipRespaldo(
      nombreZip: 'idempotente.zip',
      fotos: {'ave1.jpg': [10, 20, 30, 40, 50]},
      especiesJson: [
        {
          'numero_catalogo': '001',
          'nombre_comun': 'Yigüirro',
          'nombre_cientifico': 'Turdus grayi',
          'familia': 'Turdidae',
          'rareza': 'Común',
          'avistamientos': [
            {
              'fecha_captura': '2026-12-10',
              'lugar': 'Paraíso, Cartago',
              'latitud': 9.838,
              'longitud': -83.865,
              'archivo_foto': 'ave1.jpg',
            }
          ],
        }
      ],
    );

    final primero = await BackupService.importarDesdeArchivoZip(zip);
    expect(primero.restaurados, 1);
    expect(primero.omitidosDuplicados, 0);

    final segundo = await BackupService.importarDesdeArchivoZip(zip);
    expect(segundo.restaurados, 0);
    expect(segundo.omitidosDuplicados, 1);
  });

  test('2. Misma foto en lugares distintos el mismo día se conserva', () async {
    final zip = crearZipRespaldo(
      nombreZip: 'misma_foto_distinto_sitio.zip',
      fotos: {'compartida.jpg': [99, 88, 77, 66]},
      especiesJson: [
        {
          'numero_catalogo': '001',
          'nombre_comun': 'Yigüirro',
          'nombre_cientifico': 'Turdus grayi',
          'familia': 'Turdidae',
          'rareza': 'Común',
          'avistamientos': [
            {
              'fecha_captura': '2026-12-10',
              'lugar': 'Parque Nacional Tapantí',
              'latitud': 9.758,
              'longitud': -83.784,
              'archivo_foto': 'compartida.jpg',
            },
            {
              'fecha_captura': '2026-12-10',
              'lugar': 'Jardín Botánico Lankester',
              'latitud': 9.839,
              'longitud': -83.890,
              'archivo_foto': 'compartida.jpg',
            }
          ],
        }
      ],
    );

    final res = await BackupService.importarDesdeArchivoZip(zip);
    expect(res.restaurados, 2);
    expect(res.omitidosDuplicados, 0);
  });

  test('3. ZIP corrupto lanza FormatException sin tocar la base de datos', () async {
    final corrupto = File(p.join(sandboxDir.path, 'corrupto.zip'))
      ..writeAsBytesSync([1, 2, 3, 4, 5]);

    await expectLater(
      BackupService.importarDesdeArchivoZip(corrupto),
      throwsA(isA<FormatException>()),
    );
  });

  test('4. Fallo a mitad de restaurarLoteAtomico revierte todo (ROLLBACK)', () async {
    final especiesAntes = await DatabaseHelper.instance.getAllEspecies();
    final totalAntes = especiesAntes.length;

    await expectLater(
      DatabaseHelper.instance.restaurarLoteAtomico(
        nuevasEspeciesPorCientifico: {
          'especie ficticia': Especie(
            numeroCatalogo: '999',
            nombreComun: 'Especie Ficticia',
            nombreCientifico: 'Especie ficticia',
            familia: 'Testidae',
            habitat: '',
            descripcion: '',
            imagenGuiaAsset: 'assets/images/default_bird.png',
          ),
        },
        rarezasPorEspecieId: const {},
        items: [
          ItemAvistamientoRestaurar(
            especieExistenteId: null,
            especieNueva: null,
            avistamiento: Avistamiento(
              especieId: 0,
              rutaFotoLocal: '',
              fechaCaptura: '2026-12-10',
              lugar: 'Test',
            ),
          ),
        ],
      ),
      throwsA(isA<StateError>()),
    );

    final especiesDespues = await DatabaseHelper.instance.getAllEspecies();
    expect(especiesDespues.length, totalAntes);
  });

  test('5. Firma real del archivo prevalece aunque el JSON declare la firma de la primera foto', () async {
    final bytesFoto1 = [1, 2, 3, 4];
    final bytesFoto2 = [9, 8, 7, 6, 5];

    final zip1 = crearZipRespaldo(
      nombreZip: 'foto_original.zip',
      fotos: {'foto.jpg': bytesFoto1},
      especiesJson: [
        {
          'numero_catalogo': '001',
          'nombre_comun': 'Yigüirro',
          'nombre_cientifico': 'Turdus grayi',
          'familia': 'Turdidae',
          'rareza': 'Común',
          'avistamientos': [
            {
              'fecha_captura': '2026-12-10',
              'lugar': 'Cachí, Cartago',
              'archivo_foto': 'foto.jpg',
            }
          ],
        }
      ],
    );

    final r1 = await BackupService.importarDesdeArchivoZip(zip1);
    expect(r1.restaurados, 1);

    // Obtenemos la huella real de la foto 1 guardada en disco
    final tempFoto1 = File(p.join(sandboxDir.path, 'ref_foto1.jpg'))
      ..writeAsBytesSync(bytesFoto1);
    final huellaRealFoto1 = await BackupService.firmaArchivo(tempFoto1);
    expect(huellaRealFoto1, isNotEmpty);

    // zip2 declara en el JSON exactamente huellaRealFoto1, pero contiene bytesFoto2
    final zip2 = crearZipRespaldo(
      nombreZip: 'foto_distinta_con_firma_de_foto1.zip',
      fotos: {'foto.jpg': bytesFoto2},
      especiesJson: [
        {
          'numero_catalogo': '001',
          'nombre_comun': 'Yigüirro',
          'nombre_cientifico': 'Turdus grayi',
          'familia': 'Turdidae',
          'rareza': 'Común',
          'avistamientos': [
            {
              'fecha_captura': '2026-12-10',
              'lugar': 'Cachí, Cartago',
              'archivo_foto': 'foto.jpg',
              'firma_foto': huellaRealFoto1,
            }
          ],
        }
      ],
    );

    final r2 = await BackupService.importarDesdeArchivoZip(zip2);
    expect(r2.restaurados, 1);
    expect(r2.omitidosDuplicados, 0);
  });
}