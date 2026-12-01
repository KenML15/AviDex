import 'dart:io';
import 'package:exif/exif.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class DatosExifExtraidos {
  final String? camaraModelo;
  final String? apertura;
  final String? velocidad;
  final String? iso;
  final String? distanciaFocal;
  final String? fechaOriginal;
  final double? latitud;
  final double? longitud;

  DatosExifExtraidos({
    this.camaraModelo,
    this.apertura,
    this.velocidad,
    this.iso,
    this.distanciaFocal,
    this.fechaOriginal,
    this.latitud,
    this.longitud,
  });
}

class FotoService {
  static Future<String> guardarFotoPermanente(File imagenTemporal) async {
    final directorioApp = await getApplicationDocumentsDirectory();
    final carpetaFotos = Directory('${directorioApp.path}/avidex_fotos');

    if (!await carpetaFotos.exists()) {
      await carpetaFotos.create(recursive: true);
    }

    final extension = p.extension(imagenTemporal.path);
    final nombreArchivo =
        'ave_${DateTime.now().millisecondsSinceEpoch}$extension';
    final rutaDestino = p.join(carpetaFotos.path, nombreArchivo);

    final archivoGuardado = await imagenTemporal.copy(rutaDestino);
    return archivoGuardado.path;
  }

  static Future<DatosExifExtraidos> extraerExif(File archivoImagen) async {
    try {
      final bytes = await archivoImagen.readAsBytes();
      final tags = await readExifFromBytes(bytes);

      if (tags.isEmpty) {
        return DatosExifExtraidos();
      }

      final modelo = tags['Image Model']?.printable.trim();

      String? aperturaFormateada;
      final fNumber = tags['EXIF FNumber'];
      if (fNumber != null && fNumber.values.toList().isNotEmpty) {
        final valor = fNumber.values.toList().first;
        if (valor is Ratio && valor.denominator != 0) {
          final num decimal = valor.numerator / valor.denominator;
          aperturaFormateada = 'f/${decimal.toStringAsFixed(1)}';
        } else {
          aperturaFormateada = 'f/${fNumber.printable}';
        }
      }

      String? velocidadFormateada;
      final exposureTime = tags['EXIF ExposureTime'];
      if (exposureTime != null) {
        velocidadFormateada = '${exposureTime.printable}s';
      }

      String? isoFormateado;
      final isoTag = tags['EXIF ISOSpeedRatings'];
      if (isoTag != null) {
        isoFormateado = 'ISO ${isoTag.printable}';
      }

      String? focalFormateada;
      final focalTag = tags['EXIF FocalLength'];
      if (focalTag != null && focalTag.values.toList().isNotEmpty) {
        final valor = focalTag.values.toList().first;
        if (valor is Ratio && valor.denominator != 0) {
          final int mm = (valor.numerator / valor.denominator).round();
          focalFormateada = '${mm}mm';
        } else {
          focalFormateada = '${focalTag.printable}mm';
        }
      }

      String? fechaFormateada;
      final fechaTag = tags['EXIF DateTimeOriginal'] ?? tags['Image DateTime'];
      if (fechaTag != null) {
        final partes = fechaTag.printable.split(' ');
        if (partes.isNotEmpty) {
          fechaFormateada = partes[0].replaceAll(':', '-');
        }
      }

      double? latitud;
      double? longitud;

      final gpsLat = tags['GPS GPSLatitude'];
      final gpsLatRef = tags['GPS GPSLatitudeRef']?.printable;
      final gpsLon = tags['GPS GPSLongitude'];
      final gpsLonRef = tags['GPS GPSLongitudeRef']?.printable;

      if (gpsLat != null && gpsLon != null) {
        latitud = _convertirDmsADecimal(gpsLat.values.toList(), gpsLatRef);
        longitud = _convertirDmsADecimal(gpsLon.values.toList(), gpsLonRef);
      }

      return DatosExifExtraidos(
        camaraModelo: modelo,
        apertura: aperturaFormateada,
        velocidad: velocidadFormateada,
        iso: isoFormateado,
        distanciaFocal: focalFormateada,
        fechaOriginal: fechaFormateada,
        latitud: latitud,
        longitud: longitud,
      );
    } catch (_) {
      return DatosExifExtraidos();
    }
  }

  static double? _convertirDmsADecimal(List<dynamic> dms, String? ref) {
    if (dms.length < 3) return null;

    double aDouble(dynamic val) {
      if (val is Ratio && val.denominator != 0) {
        return val.numerator / val.denominator;
      }
      return double.tryParse(val.toString()) ?? 0.0;
    }

    final grados = aDouble(dms[0]);
    final minutos = aDouble(dms[1]);
    final segundos = aDouble(dms[2]);

    double decimal = grados + (minutos / 60.0) + (segundos / 3600.0);
    if (ref == 'S' || ref == 'W') {
      decimal = -decimal;
    }
    return double.parse(decimal.toStringAsFixed(6));
  }
}