import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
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
          String firmaFoto = '';
          final archivoOriginal = File(av.rutaFotoLocal);

          if (av.rutaFotoLocal.isNotEmpty && await archivoOriginal.exists()) {
            final ext = p.extension(av.rutaFotoLocal);
            nombreArchivoFoto =
                '${esp.numeroCatalogo}_${av.id ?? DateTime.now().microsecondsSinceEpoch}$ext';
            await archivoOriginal.copy(
              p.join(carpetaFotos.path, nombreArchivoFoto),
            );
            firmaFoto = await _firmaArchivo(archivoOriginal);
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
            'firma_foto': firmaFoto,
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

    return importarDesdeArchivoZip(File(resultado.files.single.path!));
  }

  static Future<ResultadoImportacion> importarDesdeArchivoZip(
    File zipFile,
  ) async {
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
          final firmaLocal = av.rutaFotoLocal.isNotEmpty
              ? await _firmaArchivo(File(av.rutaFotoLocal))
              : '';
          huellasExistentes.add(
            _huellaAvistamiento(
              especieKey: esp.nombreCientifico.toLowerCase(),
              fecha: av.fechaCaptura,
              lugar: av.lugar,
              lat: av.latitud,
              lng: av.longitud,
              notas: av.notas,
              firmaFoto: firmaLocal,
              camara: av.camaraModelo,
              focal: av.distanciaFocal,
              apertura: av.apertura,
              velocidad: av.velocidad,
              iso: av.iso,
            ),
          );
        }
      }

      final nuevasEspecies = <String, Especie>{};
      final rarezasActualizar = <int, String>{};
      final itemsParaInsertar = <ItemAvistamientoRestaurar>[];

      int omitidosDuplicados = 0;
      int sinFoto = 0;

      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final cientificoRaw = item['nombre_cientifico'];
        if (cientificoRaw is! String || cientificoRaw.trim().isEmpty) continue;

        final cientifico = cientificoRaw.trim();
        final cientificoKey = cientifico.toLowerCase();
        final rareza = (item['rareza'] as String?) ?? 'Común';
        final especieDb = mapaPorCientifico[cientificoKey];

        Especie? especieNueva;
        if (especieDb == null) {
          especieNueva = nuevasEspecies.putIfAbsent(
            cientificoKey,
            () => Especie(
              numeroCatalogo: item['numero_catalogo']?.toString() ?? '000',
              nombreComun: item['nombre_comun']?.toString() ?? cientifico,
              nombreCientifico: cientifico,
              familia: item['familia']?.toString() ?? 'Sin familia',
              habitat: item['habitat']?.toString() ?? '',
              descripcion: item['descripcion']?.toString() ?? '',
              imagenGuiaAsset: 'assets/images/default_bird.png',
              rareza: rareza,
            ),
          );
        } else if (especieDb.id != null) {
          rarezasActualizar[especieDb.id!] = rareza;
        }

        final List<dynamic> listaAv =
            item['avistamientos'] is List ? item['avistamientos'] : const [];

        for (final avItem in listaAv) {
          if (avItem is! Map<String, dynamic>) continue;

          final fechaCaptura = avItem['fecha_captura']?.toString() ?? '';
          final lugar = avItem['lugar']?.toString() ?? 'Sin ubicación';
          final latitud = (avItem['latitud'] as num?)?.toDouble();
          final longitud = (avItem['longitud'] as num?)?.toDouble();
          final notas = avItem['notas']?.toString();
          final camara = avItem['camara_modelo']?.toString();
          final focal = avItem['distancia_focal']?.toString();
          final apertura = avItem['apertura']?.toString();
          final velocidad = avItem['velocidad']?.toString();
          final iso = avItem['iso']?.toString();

          final nombreFoto = avItem['archivo_foto']?.toString() ?? '';
          final fotoTemp =
              nombreFoto.isNotEmpty ? fotosExtraidas[nombreFoto] : null;

          // Siempre valida la firma real del archivo extraído si existe en el ZIP;
          // solo usa firma_foto del JSON como respaldo cuando no hay archivo físico.
          String firmaFoto = '';
          if (fotoTemp != null && await fotoTemp.exists()) {
            firmaFoto = await _firmaArchivo(fotoTemp);
          } else {
            firmaFoto = avItem['firma_foto']?.toString() ?? '';
          }

          final huella = _huellaAvistamiento(
            especieKey: cientificoKey,
            fecha: fechaCaptura,
            lugar: lugar,
            lat: latitud,
            lng: longitud,
            notas: notas,
            firmaFoto: firmaFoto,
            camara: camara,
            focal: focal,
            apertura: apertura,
            velocidad: velocidad,
            iso: iso,
          );

          if (huellasExistentes.contains(huella)) {
            omitidosDuplicados++;
            continue;
          }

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
            especieId: especieDb?.id ?? 0,
            rutaFotoLocal: rutaDestinoFinal,
            fechaCaptura: fechaCaptura,
            lugar: lugar,
            latitud: latitud,
            longitud: longitud,
            camaraModelo: camara,
            apertura: apertura,
            velocidad: velocidad,
            iso: iso,
            distanciaFocal: focal,
            notas: notas,
          );

          itemsParaInsertar.add(
            ItemAvistamientoRestaurar(
              especieNueva: especieNueva,
              especieExistenteId: especieDb?.id,
              avistamiento: avistamiento,
            ),
          );

          huellasExistentes.add(huella);
        }
      }

      if (nuevasEspecies.isNotEmpty ||
          rarezasActualizar.isNotEmpty ||
          itemsParaInsertar.isNotEmpty) {
        await DatabaseHelper.instance.restaurarLoteAtomico(
          nuevasEspeciesPorCientifico: nuevasEspecies,
          rarezasPorEspecieId: rarezasActualizar,
          items: itemsParaInsertar,
        );
      }

      return ResultadoImportacion(
        restaurados: itemsParaInsertar.length,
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

  /// Firma determinista sobre tamaño + contenido completo del archivo (FNV-1a 64-bit doble)
  static Future<String> _firmaArchivo(File file) async {
    if (!await file.exists()) return '';
    final Uint8List bytes = await file.readAsBytes();
    if (bytes.isEmpty) return '';

    int h1 = 0xcbf29ce484222325;
    int h2 = 0x100000001b3;
    const int prime1 = 0x100000001b3;
    const int prime2 = 0x9e3779b97f4a7c15;

    for (int i = 0; i < bytes.length; i++) {
      final b = bytes[i];
      h1 ^= b;
      h1 = (h1 * prime1) & 0x7fffffffffffffff;
      h2 ^= (b + (i & 0xff));
      h2 = (h2 * prime2) & 0x7fffffffffffffff;
    }

    return '${bytes.length}_${h1.toRadixString(16)}_${h2.toRadixString(16)}';
  }

  static String _huellaAvistamiento({
    required String especieKey,
    required String fecha,
    required String lugar,
    double? lat,
    double? lng,
    String? notas,
    required String firmaFoto,
    String? camara,
    String? focal,
    String? apertura,
    String? velocidad,
    String? iso,
  }) {
    final latKey = lat != null ? lat.toStringAsFixed(5) : '';
    final lngKey = lng != null ? lng.toStringAsFixed(5) : '';
    final baseContexto =
        '$especieKey|${fecha.trim()}|${lugar.trim().toLowerCase()}|$latKey|$lngKey|${(notas ?? '').trim()}';

    if (firmaFoto.isNotEmpty) {
      return '$baseContexto|foto:$firmaFoto';
    }

    final exifKey = [
      camara ?? '',
      focal ?? '',
      apertura ?? '',
      velocidad ?? '',
      iso ?? '',
    ].map((e) => e.trim().toLowerCase()).join(':');

    return '$baseContexto|exif:$exifKey';
  }

  static String _csvEscape(String value) {
    final clean = value.replaceAll('"', '""').replaceAll('\n', ' ');
    return '"$clean"';
  }
}