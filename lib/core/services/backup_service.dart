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

class ResultadoImportacion {
  final bool cancelado;
  final int restaurados;
  final int omitidosDuplicados;
  final int sinFoto;

  const ResultadoImportacion({
    this.cancelado = false,
    this.restaurados = 0,
    this.omitidosDuplicados = 0,
    this.sinFoto = 0,
  });
}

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
    final zipPath = p.join(tempDir.path, 'Avidex_Respaldo_$timestamp.zip');

    try {
      if (await carpetaRespaldo.exists()) {
        await carpetaRespaldo.delete(recursive: true);
      }
      await carpetaFotos.create(recursive: true);

      var resumenJson = [];
      final csvBuffer = StringBuffer();
      csvBuffer.writeln(
        'NumeroCatalogo,NombreComun,NombreCientifico,Familia,Rareza,Desbloqueada,FechaCaptura,Lugar,Latitud,Longitud,Camara,DistanciaFocal,Apertura,Velocidad,ISO,Notas,ArchivoFoto',
      );

      for (final esp in especies) {
        final avistamientos = esp.id != null
            ? await DatabaseHelper.instance.getAvistamientosPorEspecie(esp.id!)
            : <Avistamiento>[];

        var avistamientosJson = [];

        for (final av in avistamientos) {
          String nombreArchivoFoto = '';
          final archivoOriginal = File(av.rutaFotoLocal);

          if (av.rutaFotoLocal.isNotEmpty && await archivoOriginal.exists()) {
            final ext = p.extension(av.rutaFotoLocal);
            nombreArchivoFoto =
                '${esp.numeroCatalogo}_${av.id ?? DateTime.now().microsecondsSinceEpoch}$ext';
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

      final jsonFile =
          File(p.join(carpetaRespaldo.path, 'avidex_coleccion.json'));
      await jsonFile.writeAsString(
        const JsonEncoder.withIndent('  ').convert(resumenJson),
      );

      final csvFile = File(p.join(carpetaRespaldo.path, 'avidex_coleccion.csv'));
      await csvFile.writeAsString(csvBuffer.toString());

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
    } finally {
      if (await carpetaRespaldo.exists()) {
        await carpetaRespaldo.delete(recursive: true);
      }
    }
  }

  static Future<ResultadoImportacion> importarRespaldoZip() async {
    final resultado = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );

    if (resultado == null || resultado.files.single.path == null) {
      return const ResultadoImportacion(cancelado: true);
    }

    final zipFile = File(resultado.files.single.path!);
    if (!await zipFile.exists()) {
      throw const FormatException('El archivo ZIP seleccionado no existe.');
    }

    final tempDir = await getTemporaryDirectory();
    final extractDir = Directory(
      p.join(tempDir.path, 'restore_${DateTime.now().millisecondsSinceEpoch}'),
    );

    final fotosCopiadasEnEstaSesion = <File>[];

    try {
      final bytes = await zipFile.readAsBytes();
      final Archive archive;
      try {
        archive = ZipDecoder().decodeBytes(bytes);
      } catch (_) {
        throw const FormatException(
          'El archivo seleccionado no es un ZIP válido.',
        );
      }

      await extractDir.create(recursive: true);

      File? jsonEncontrado;
      final fotosExtraidas = <String, File>{};

      for (final file in archive) {
        if (!file.isFile) continue;
        final sanitizedRelative = p.normalize(file.name);
        if (p.isAbsolute(sanitizedRelative) ||
            sanitizedRelative.startsWith('..')) {
          continue;
        }

        final outPath = p.join(extractDir.path, sanitizedRelative);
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

      if (jsonEncontrado == null) {
        throw const FormatException(
          'El archivo ZIP no contiene avidex_coleccion.json.',
        );
      }

      final dynamic decoded = json.decode(await jsonEncontrado.readAsString());
      if (decoded is! List) {
        throw const FormatException(
          'La estructura de avidex_coleccion.json no es válida.',
        );
      }

      final appDocsDir = await getApplicationDocumentsDirectory();
      final fotosLocalesDir =
          Directory(p.join(appDocsDir.path, 'avidex_fotos'));
      if (!await fotosLocalesDir.exists()) {
        await fotosLocalesDir.create(recursive: true);
      }

      final especiesActuales = await DatabaseHelper.instance.getAllEspecies();
      final mapaPorCientifico = {
        for (final e in especiesActuales) e.nombreCientifico.toLowerCase(): e
      };

      final huellasExistentes = <String>{};
      for (final esp in especiesActuales) {
        if (esp.id == null) continue;
        final existentes =
            await DatabaseHelper.instance.getAvistamientosPorEspecie(esp.id!);
        for (final av in existentes) {
          huellasExistentes.add(
            _huellaAvistamiento(
              especieId: esp.id!,
              fecha: av.fechaCaptura,
              lugar: av.lugar,
              lat: av.latitud,
              lng: av.longitud,
              notas: av.notas,
            ),
          );
        }
      }

      int restaurados = 0;
      int omitidosDuplicados = 0;
      int sinFoto = 0;

      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final cientificoRaw = item['nombre_cientifico'];
        if (cientificoRaw is! String || cientificoRaw.trim().isEmpty) continue;

        final cientifico = cientificoRaw.trim();
        final rareza = (item['rareza'] as String?) ?? 'Común';
        Especie? especieDb = mapaPorCientifico[cientifico.toLowerCase()];

        if (especieDb == null) {
          final nueva = Especie(
            numeroCatalogo: item['numero_catalogo']?.toString() ?? '000',
            nombreComun: item['nombre_comun']?.toString() ?? cientifico,
            nombreCientifico: cientifico,
            familia: item['familia']?.toString() ?? 'Sin familia',
            habitat: item['habitat']?.toString() ?? 'Costa Rica',
            descripcion: item['descripcion']?.toString() ?? '',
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

        if (especieDb.id == null) continue;

        final List<dynamic> listaAv =
            item['avistamientos'] is List ? item['avistamientos'] : const [];

        for (final avItem in listaAv) {
          if (avItem is! Map<String, dynamic>) continue;

          final fechaCaptura = avItem['fecha_captura']?.toString() ?? '';
          final lugar = avItem['lugar']?.toString() ?? 'Sin ubicación';
          final latitud = (avItem['latitud'] as num?)?.toDouble();
          final longitud = (avItem['longitud'] as num?)?.toDouble();
          final notas = avItem['notas']?.toString();

          final huella = _huellaAvistamiento(
            especieId: especieDb.id!,
            fecha: fechaCaptura,
            lugar: lugar,
            lat: latitud,
            lng: longitud,
            notas: notas,
          );

          if (huellasExistentes.contains(huella)) {
            omitidosDuplicados++;
            continue;
          }

          final nombreFoto = avItem['archivo_foto']?.toString() ?? '';
          final fotoTemp =
              nombreFoto.isNotEmpty ? fotosExtraidas[nombreFoto] : null;

          String rutaDestinoFinal = '';
          if (fotoTemp != null && await fotoTemp.exists()) {
            final nuevoNombre =
                'restored_${DateTime.now().microsecondsSinceEpoch}_$nombreFoto';
            rutaDestinoFinal = p.join(fotosLocalesDir.path, nuevoNombre);
            final copiada = await fotoTemp.copy(rutaDestinoFinal);
            fotosCopiadasEnEstaSesion.add(copiada);
          } else {
            sinFoto++;
          }

          final avistamiento = Avistamiento(
            especieId: especieDb.id!,
            rutaFotoLocal: rutaDestinoFinal,
            fechaCaptura: fechaCaptura,
            lugar: lugar,
            latitud: latitud,
            longitud: longitud,
            camaraModelo: avItem['camara_modelo']?.toString(),
            apertura: avItem['apertura']?.toString(),
            velocidad: avItem['velocidad']?.toString(),
            iso: avItem['iso']?.toString(),
            distanciaFocal: avItem['distancia_focal']?.toString(),
            notas: notas,
          );

          await DatabaseHelper.instance.registrarAvistamiento(avistamiento);
          huellasExistentes.add(huella);
          restaurados++;
        }
      }

      return ResultadoImportacion(
        restaurados: restaurados,
        omitidosDuplicados: omitidosDuplicados,
        sinFoto: sinFoto,
      );
    } catch (e) {
      for (final f in fotosCopiadasEnEstaSesion) {
        if (await f.exists()) {
          await f.delete();
        }
      }
      rethrow;
    } finally {
      if (await extractDir.exists()) {
        await extractDir.delete(recursive: true);
      }
    }
  }

  static String _huellaAvistamiento({
    required int especieId,
    required String fecha,
    required String lugar,
    double? lat,
    double? lng,
    String? notas,
  }) {
    final latKey = lat != null ? lat.toStringAsFixed(5) : '';
    final lngKey = lng != null ? lng.toStringAsFixed(5) : '';
    return '$especieId|${fecha.trim()}|${lugar.trim().toLowerCase()}|$latKey|$lngKey|${(notas ?? '').trim()}';
  }

  static String _csvEscape(String value) {
    final clean = value.replaceAll('"', '""').replaceAll('\n', ' ');
    return '"$clean"';
  }
}