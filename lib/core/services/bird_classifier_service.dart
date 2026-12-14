import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../../data/database/database_helper.dart';
import '../../models/especie.dart';

class PrediccionEspecie {
  final Especie especie;
  final double confianza;

  const PrediccionEspecie({
    required this.especie,
    required this.confianza,
  });

  int get porcentaje => (confianza * 100).round().clamp(1, 99);
  bool get esBajaConfianza => confianza < 0.65;
}

class ResultadoClasificacion {
  final List<PrediccionEspecie> predicciones;
  final bool modeloDisponible;
  final bool especieBaseEnModelo;
  final bool imagenSinDetalle;

  const ResultadoClasificacion({
    required this.predicciones,
    required this.modeloDisponible,
    required this.especieBaseEnModelo,
    this.imagenSinDetalle = false,
  });

  bool get tieneResultados => predicciones.isNotEmpty;
}

/// Función aislada para decodificar, redimensionar y validar contraste/detalle visual
Uint8List? _preprocesarImagenIsolate(Uint8List bytes) {
  final original = img.decodeImage(bytes);
  if (original == null) return null;

  final resized = img.copyResize(
    original,
    width: 224,
    height: 224,
    interpolation: img.Interpolation.linear,
  );

  final buffer = Uint8List(224 * 224 * 3);
  int idx = 0;
  int sumaGradientes = 0;
  int muestras = 0;

  for (int y = 0; y < 224; y++) {
    for (int x = 0; x < 224; x++) {
      final p = resized.getPixel(x, y);
      final r = p.r.toInt();
      final g = p.g.toInt();
      final b = p.b.toInt();
      buffer[idx++] = r;
      buffer[idx++] = g;
      buffer[idx++] = b;

      if (x > 0 && y > 0) {
        final left = resized.getPixel(x - 1, y);
        final top = resized.getPixel(x, y - 1);
        final diff = (r - left.r.toInt()).abs() +
            (g - left.g.toInt()).abs() +
            (b - left.b.toInt()).abs() +
            (r - top.r.toInt()).abs() +
            (g - top.g.toInt()).abs() +
            (b - top.b.toInt()).abs();
        sumaGradientes += diff;
        muestras++;
      }
    }
  }

  // Umbral conservador (6.5) para filtrar bloques planos sin bloquear aves lejanas o con poca luz
  final promedioGradiente = muestras > 0 ? sumaGradientes / muestras : 0.0;
  if (promedioGradiente < 6.5) {
    return Uint8List(0);
  }

  return buffer;
}

class BirdClassifierService {
  static Interpreter? _interpreter;
  static List<String> _etiquetas = [];
  static Set<String> _etiquetasNormalizadas = {};
  static bool _modeloDisponible = true;

  static const String _modelAsset = 'assets/ml/bird_classifier.tflite';
  static const String _labelsAsset = 'assets/ml/labels.txt';
  static const double _umbralMinimoCandidato = 0.18;

  static Future<bool> inicializar() async {
    if (_interpreter != null && _etiquetas.isNotEmpty) return true;
    if (!_modeloDisponible) return false;

    try {
      final options = InterpreterOptions()..threads = 2;
      _interpreter = await Interpreter.fromAsset(_modelAsset, options: options);

      final rawLabels = await rootBundle.loadString(_labelsAsset);
      _etiquetas = rawLabels
          .split('\n')
          .map((linea) => linea.trim())
          .where((linea) => linea.isNotEmpty)
          .toList();

      _etiquetasNormalizadas = _etiquetas.map(_limpiarEtiqueta).toSet();

      return _etiquetas.isNotEmpty;
    } catch (e) {
      debugPrint('Error inicializando TFLite: $e');
      _modeloDisponible = false;
      return false;
    }
  }

  /// Indica si el nombre científico está dentro de las clases entrenadas del modelo
  static Future<bool> soportaEspecie(String nombreCientifico) async {
    await inicializar();
    return _etiquetasNormalizadas.contains(
      nombreCientifico.toLowerCase().trim(),
    );
  }

  static Future<ResultadoClasificacion> clasificarTop3(
    File imagenFile, {
    Especie? especieBase,
  }) async {
    try {
      final especiesCatalogo = await DatabaseHelper.instance.getAllEspecies();
      final listo = await inicializar();
      final soportaBase = especieBase != null &&
          _etiquetasNormalizadas.contains(
            especieBase.nombreCientifico.toLowerCase().trim(),
          );

      if (!listo || _interpreter == null || especiesCatalogo.isEmpty) {
        return ResultadoClasificacion(
          predicciones: const [],
          modeloDisponible: listo,
          especieBaseEnModelo: soportaBase,
        );
      }

      final bytes = await imagenFile.readAsBytes();
      final rgbBytes = await compute(_preprocesarImagenIsolate, bytes);

      if (rgbBytes == null) {
        return ResultadoClasificacion(
          predicciones: const [],
          modeloDisponible: true,
          especieBaseEnModelo: soportaBase,
        );
      }

      if (rgbBytes.isEmpty) {
        return ResultadoClasificacion(
          predicciones: const [],
          modeloDisponible: true,
          especieBaseEnModelo: soportaBase,
          imagenSinDetalle: true,
        );
      }

      final inputTensor = _interpreter!.getInputTensor(0);
      final outputTensor = _interpreter!.getOutputTensor(0);
      final esQuantized = inputTensor.type == TensorType.uint8;
      final numClases = outputTensor.shape.last;

      final Object inputBuffer = esQuantized
          ? rgbBytes.reshape([1, 224, 224, 3])
          : Float32List.fromList(
              rgbBytes.map((v) => (v - 127.5) / 127.5).toList(),
            ).reshape([1, 224, 224, 3]);

      final Object outputBuffer = esQuantized
          ? Uint8List(numClases).reshape([1, numClases])
          : Float32List(numClases).reshape([1, numClases]);

      _interpreter!.run(inputBuffer, outputBuffer);

      final List<double> probabilidades = esQuantized
          ? (outputBuffer as List)[0]
              .map<double>((v) => (v as int) / 255.0)
              .toList()
          : List<double>.from((outputBuffer as List)[0]);

      final Map<String, Especie> indicePorCientifico = {
        for (final esp in especiesCatalogo)
          esp.nombreCientifico.toLowerCase().trim(): esp,
      };

      final List<PrediccionEspecie> coincidencias = [];
      final int limite = probabilidades.length < _etiquetas.length
          ? probabilidades.length
          : _etiquetas.length;

      for (int i = 0; i < limite; i++) {
        final score = probabilidades[i];
        if (score < _umbralMinimoCandidato) continue;

        final etiquetaCientifica = _limpiarEtiqueta(_etiquetas[i]);
        final especieMatch = indicePorCientifico[etiquetaCientifica];

        if (especieMatch != null) {
          coincidencias.add(
            PrediccionEspecie(especie: especieMatch, confianza: score),
          );
        }
      }

      coincidencias.sort((a, b) => b.confianza.compareTo(a.confianza));

      return ResultadoClasificacion(
        predicciones: coincidencias.take(3).toList(),
        modeloDisponible: true,
        especieBaseEnModelo: soportaBase,
      );
    } catch (e) {
      debugPrint('Error durante inferencia TFLite: $e');
      return const ResultadoClasificacion(
        predicciones: [],
        modeloDisponible: false,
        especieBaseEnModelo: false,
      );
    }
  }

  static String _limpiarEtiqueta(String raw) {
    final sinCodigo = raw.replaceFirst(RegExp(r'^\d+[\s_-]+'), '');
    return sinCodigo.toLowerCase().trim();
  }

  static void liberar() {
    _interpreter?.close();
    _interpreter = null;
  }
}