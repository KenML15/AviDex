import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/database/database_helper.dart';

class BackupService {
  static Future<void> exportarYCompartirRespaldo() async {
    final especies = await DatabaseHelper.instance.getAllEspecies();
    final tempDir = await getTemporaryDirectory();
    final fechaHoy = DateTime.now().toIso8601String().split('T').first;
    final zipPath = p.join(tempDir.path, 'avidex_respaldo_$fechaHoy.zip');

    final archivoZip = File(zipPath);
    if (await archivoZip.exists()) {
      await archivoZip.delete();
    }

    final encoder = ZipFileEncoder();
    encoder.create(zipPath);

    final listaJson = [];
    final csvBuffer = StringBuffer();
    csvBuffer.writeln(
      'Numero,NombreComun,NombreCientifico,Familia,Desbloqueada,Fecha,Lugar,Latitud,Longitud,Camara,Focal,Apertura,Velocidad,ISO,ArchivoFoto',
    );

    for (final esp in especies) {
      final avistamientos = esp.id != null
          ? await DatabaseHelper.instance.getAvistamientosPorEspecie(esp.id!)
          : [];

      final listaFotosJson = [];

      for (final av in avistamientos) {
        final archivoFoto = File(av.rutaFotoLocal);
        String nombreFotoEnZip = '';

        if (await archivoFoto.exists()) {
          nombreFotoEnZip = p.basename(av.rutaFotoLocal);
          await encoder.addFile(archivoFoto, 'fotos/$nombreFotoEnZip');
        }

        listaFotosJson.add({
          'fecha': av.fechaCaptura,
          'lugar': av.lugar,
          'latitud': av.latitud,
          'longitud': av.longitud,
          'camara': av.camaraModelo,
          'distancia_focal': av.distanciaFocal,
          'apertura': av.apertura,
          'velocidad': av.velocidad,
          'iso': av.iso,
          'notas': av.notas,
          'archivo_foto': nombreFotoEnZip,
        });

        csvBuffer.writeln(
          '"${esp.numeroCatalogo}","${esp.nombreComun}","${esp.nombreCientifico}","${esp.familia}",${esp.desbloqueada ? "Si" : "No"},"${av.fechaCaptura}","${av.lugar}",${av.latitud ?? ""},${av.longitud ?? ""},"${av.camaraModelo ?? ""}","${av.distanciaFocal ?? ""}","${av.apertura ?? ""}","${av.velocidad ?? ""}","${av.iso ?? ""}","$nombreFotoEnZip"',
        );
      }

      if (avistamientos.isEmpty) {
        csvBuffer.writeln(
          '"${esp.numeroCatalogo}","${esp.nombreComun}","${esp.nombreCientifico}","${esp.familia}",No,,,,,,,,,,',
        );
      }

      listaJson.add({
        'numero_catalogo': esp.numeroCatalogo,
        'nombre_comun': esp.nombreComun,
        'nombre_cientifico': esp.nombreCientifico,
        'familia': esp.familia,
        'habitat': esp.habitat,
        'descripcion': esp.descripcion,
        'desbloqueada': esp.desbloqueada,
        'avistamientos': listaFotosJson,
      });
    }

    // Guardar JSON temporal y añadirlo al ZIP
    final jsonFile = File(p.join(tempDir.path, 'catalogo_avidex.json'));
    const jsonEncoder = JsonEncoder.withIndent('  ');
    await jsonFile.writeAsString(jsonEncoder.convert(listaJson));
    await encoder.addFile(jsonFile, 'catalogo_avidex.json');

    // Guardar CSV temporal y añadirlo al ZIP
    final csvFile = File(p.join(tempDir.path, 'avistamientos.csv'));
    await csvFile.writeAsString(csvBuffer.toString());
    await encoder.addFile(csvFile, 'avistamientos.csv');

    encoder.close();

    // Abrir hoja nativa para guardar en Drive, WhatsApp, Correo o Archivos
    await Share.shareXFiles(
      [XFile(zipPath)],
      subject: 'Respaldo Avidex ($fechaHoy)',
      text: 'Copia de seguridad de mi catálogo fotográfico de aves Avidex.',
    );
  }
}