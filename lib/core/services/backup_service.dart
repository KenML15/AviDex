import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/database/database_helper.dart';
import '../../models/avistamiento.dart';
import '../../models/especie.dart';

class BackupService {
  static Future<void> exportarYCompartirRespaldo() async {
    final especies = await DatabaseHelper.instance.getAllEspecies();
    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;

    final carpetaRespaldo =
        Directory(p.join(tempDir.path, 'avidex_respaldo_$timestamp'));
    final carpetaFotos = Directory(p.join(carpetaRespaldo.path, 'fotos'));

    if (await carpetaRespaldo.exists()) {
      await carpetaRespaldo.delete(recursive: true);
    }
    await carpetaFotos.create(recursive: true);

    final List resumenJson = [];
    final csvBuffer = StringBuffer();
    csvBuffer.writeln(
      'NumeroCatalogo,NombreComun,NombreCientifico,Familia,Rareza,Desbloqueada,FechaCaptura,Lugar,Latitud,Longitud,Camara,DistanciaFocal,Apertura,Velocidad,ISO,Notas,ArchivoFoto',
    );

    for (final esp in especies) {
      final avistamientos = esp.id != null
          ? await DatabaseHelper.instance.getAvistamientosPorEspecie(esp.id!)
          : <Avistamiento>[];

      final List avistamientosJson = [];

      for (final av in avistamientos) {
        String nombreArchivoFoto = '';
        final archivoOriginal = File(av.rutaFotoLocal);

        if (await archivoOriginal.exists()) {
          final ext = p.extension(av.rutaFotoLocal);
          nombreArchivoFoto =
              '${esp.numeroCatalogo}_${av.id ?? DateTime.now().millisecondsSinceEpoch}$ext';
          await archivoOriginal.copy(
            p.join(carpetaFotos.path, nombreArchivoFoto),
          );
        }

        avistamientosJson.add({
          'fecha_captura': av.fechaCaptura,
          'lugar': av.lugar,
          'latitud': av.latitud,
          'longitud': av.longitud,
          'camara_modelo': av.camaraModelo,
          'distancia_focal': av.distanciaFocal,
          'apertura': av.apertura,
          'velocidad': av.velocidad,
          'iso': av.iso,
          'notas': av.notas,
          'archivo_foto': nombreArchivoFoto,
        });

        csvBuffer.writeln([
          _csvEscape(esp.numeroCatalogo),
          _csvEscape(esp.nombreComun),
          _csvEscape(esp.nombreCientifico),
          _csvEscape(esp.familia),
          _csvEscape(esp.rareza),
          esp.desbloqueada ? 'Si' : 'No',
          _csvEscape(av.fechaCaptura),
          _csvEscape(av.lugar),
          av.latitud?.toString() ?? '',
          av.longitud?.toString() ?? '',
          _csvEscape(av.camaraModelo ?? ''),
          _csvEscape(av.distanciaFocal ?? ''),
          _csvEscape(av.apertura ?? ''),
          _csvEscape(av.velocidad ?? ''),
          _csvEscape(av.iso ?? ''),
          _csvEscape(av.notas ?? ''),
          _csvEscape(nombreArchivoFoto),
        ].join(','));
      }

      if (!esp.desbloqueada) {
        csvBuffer.writeln([
          _csvEscape(esp.numeroCatalogo),
          _csvEscape(esp.nombreComun),
          _csvEscape(esp.nombreCientifico),
          _csvEscape(esp.familia),
          _csvEscape(esp.rareza),
          'No',
          '',
          '',
          '',
          '',
          '',
          '',
          '',
          '',
          '',
          '',
          '',
        ].join(','));
      }

      resumenJson.add({
        'numero_catalogo': esp.numeroCatalogo,
        'nombre_comun': esp.nombreComun,
        'nombre_cientifico': esp.nombreCientifico,
        'familia': esp.familia,
        'habitat': esp.habitat,
        'descripcion': esp.descripcion,
        'rareza': esp.rareza,
        'desbloqueada': esp.desbloqueada,
        'avistamientos': avistamientosJson,
      });
    }

    final jsonFile = File(p.join(carpetaRespaldo.path, 'avidex_coleccion.json'));
    await jsonFile
        .writeAsString(const JsonEncoder.withIndent('  ').convert(resumenJson));

    final csvFile = File(p.join(carpetaRespaldo.path, 'avidex_coleccion.csv'));
    await csvFile.writeAsString(csvBuffer.toString());

    final zipPath = p.join(tempDir.path, 'Avidex_Respaldo_$timestamp.zip');
    final encoder = ZipFileEncoder();
    encoder.create(zipPath);
    await encoder.addDirectory(carpetaRespaldo);
    await encoder.close();

    await Share.shareXFiles(
      [XFile(zipPath)],
      subject: 'Respaldo Avidex ($timestamp)',
      text:
          'Respaldo completo de catálogo, metadatos EXIF y fotografías de Avidex.',
    );
  }

  static Future<int> importarRespaldoZip() async {
   final resultado = await FilePicker.platform.pickFiles(
  type: FileType.custom,
  allowedExtensions: ['zip'],
);

    if (resultado == null || resultado.files.single.path == null) {
      return -1;
    }

    final zipFile = File(resultado.files.single.path!);
    final bytes = await zipFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    final tempDir = await getTemporaryDirectory();
    final extractDir = Directory(
      p.join(tempDir.path, 'restore_${DateTime.now().millisecondsSinceEpoch}'),
    );
    await extractDir.create(recursive: true);

    File? jsonEncontrado;
    final fotosExtraidas = <String, File>{};

    for (final file in archive) {
      if (file.isFile) {
        final outPath = p.join(extractDir.path, file.name);
        final outFile = File(outPath);
        await outFile.create(recursive: true);
        await outFile.writeAsBytes(file.content as List<int>);

        final baseName = p.basename(file.name);
        if (baseName == 'avidex_coleccion.json') {
          jsonEncontrado = outFile;
        } else if (file.name.contains('fotos')) {
          fotosExtraidas[baseName] = outFile;
        }
      }
    }

    if (jsonEncontrado == null) {
      throw Exception('El archivo ZIP no contiene avidex_coleccion.json');
    }

    final List<dynamic> datosJson =
        json.decode(await jsonEncontrado.readAsString());

    final appDocsDir = await getApplicationDocumentsDirectory();
    final fotosLocalesDir = Directory(p.join(appDocsDir.path, 'avidex_fotos'));
    if (!await fotosLocalesDir.exists()) {
      await fotosLocalesDir.create(recursive: true);
    }

    final especiesActuales = await DatabaseHelper.instance.getAllEspecies();
    final mapaPorCientifico = {
      for (final e in especiesActuales) e.nombreCientifico.toLowerCase(): e
    };

    int restaurados = 0;

    for (final item in datosJson) {
      final cientifico = (item['nombre_cientifico'] as String).trim();
      final rareza = (item['rareza'] as String?) ?? 'Común';
      Especie? especieDb = mapaPorCientifico[cientifico.toLowerCase()];

      if (especieDb == null) {
        final nueva = Especie(
          numeroCatalogo: item['numero_catalogo'] ?? '000',
          nombreComun: item['nombre_comun'] ?? '',
          nombreCientifico: cientifico,
          familia: item['familia'] ?? 'Sin familia',
          habitat: item['habitat'] ?? 'Costa Rica',
          descripcion: item['descripcion'] ?? '',
          imagenGuiaAsset: 'assets/images/default_bird.png',
          rareza: rareza,
        );
        final nuevoId = await DatabaseHelper.instance.insertEspecie(nueva);
        especieDb = nueva.copyWith(id: nuevoId);
        mapaPorCientifico[cientifico.toLowerCase()] = especieDb;
      } else if (especieDb.id != null) {
        await DatabaseHelper.instance
            .actualizarRarezaEspecie(especieDb.id!, rareza);
      }

      final List<dynamic> listaAv = item['avistamientos'] ?? [];
      for (final avItem in listaAv) {
        final nombreFoto = avItem['archivo_foto'] as String? ?? '';
        final fotoTemp = fotosExtraidas[nombreFoto];

        if (fotoTemp != null &&
            await fotoTemp.exists() &&
            especieDb.id != null) {
          final nuevoNombre =
              'restored_${DateTime.now().microsecondsSinceEpoch}_$nombreFoto';
          final destinoFinal = p.join(fotosLocalesDir.path, nuevoNombre);
          await fotoTemp.copy(destinoFinal);

          final avistamiento = Avistamiento(
            especieId: especieDb.id!,
            rutaFotoLocal: destinoFinal,
            fechaCaptura: avItem['fecha_captura'] ?? '',
            lugar: avItem['lugar'] ?? 'Sin ubicación',
            latitud: (avItem['latitud'] as num?)?.toDouble(),
            longitud: (avItem['longitud'] as num?)?.toDouble(),
            camaraModelo: avItem['camara_modelo'],
            apertura: avItem['apertura'],
            velocidad: avItem['velocidad'],
            iso: avItem['iso'],
            distanciaFocal: avItem['distancia_focal'],
            notas: avItem['notas'],
          );

          await DatabaseHelper.instance.registrarAvistamiento(avistamiento);
          restaurados++;
        }
      }
    }

    return restaurados;
  }

  static String _csvEscape(String value) {
    final clean = value.replaceAll('"', '""').replaceAll('\n', ' ');
    return '"$clean"';
  }
}