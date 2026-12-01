import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../../data/database/database_helper.dart';
import '../../models/especie.dart';

class PrediccionEspecie {
  final Especie especie;
  final double confianza; // Valor entre 0.0 y 1.0

  const PrediccionEspecie({
    required this.especie,
    required this.confianza,
  });

  int get porcentaje => (confianza * 100).round().clamp(1, 99);
}

class BirdClassifierService {
  static Interpreter? _interpreter;
  static List<String> _etiquetas = [];
  static bool _modeloDisponible = true;

  static const int _inputSize = 224;
  static const String _modelAsset = 'assets/ml/bird_classifier.tflite';
  static const String _labelsAsset = 'assets/ml/labels.txt';

  /// Inicializa el modelo TFLite y las etiquetas de forma perezosa y segura.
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

      return _etiquetas.isNotEmpty;
    } catch (_) {
      // Si aún no se han copiado los archivos .tflite / labels.txt, no rompe la app
      _modeloDisponible = false;
      return false;
    }
  }

  /// Analiza una foto local y devuelve hasta 3 especies del catálogo SQLite más similares.
  static Future<List<PrediccionEspecie>> clasificarTop3(File imagenFile) async {
    final listo = await inicializar();
    if (!listo || _interpreter == null) return [];

    final bytes = await imagenFile.readAsBytes();
    final imagenOriginal = img.decodeImage(bytes);
    if (imagenOriginal == null) return [];

    final imagenRedimensionada = img.copyResize(
      imagenOriginal,
      width: _inputSize,
      height: _inputSize,
      interpolation: img.Interpolation.linear,
    );

    // Determinar si el modelo espera entrada uint8 (cuantizado) o float32 normalizado
    final inputTensor = _interpreter!.getInputTensor(0);
    final esQuantized = inputTensor.type == TensorType.uint8;

    final Object inputBuffer = esQuantized
        ? _construirBufferUint8(imagenRedimensionada)
        : _construirBufferFloat32(imagenRedimensionada);

    final numClases = _etiquetas.length;
    final outputBuffer = esQuantized
        ? [Uint8List(numClases)]
        : [List<double>.filled(numClases, 0.0)];

    _interpreter!.run(inputBuffer, outputBuffer);

    // Normalizar puntajes a probabilidades [0.0 - 1.0]
    final List<double> probabilidades = esQuantized
        ? (outputBuffer[0] as Uint8List).map((v) => v / 255.0).toList()
        : List<double>.from(outputBuffer[0] as List<double>);

    // Mapear etiquetas del modelo con el catálogo real de Costa Rica en SQLite
    final especiesCatalogo = await DatabaseHelper.instance.getAllEspecies();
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
      if (score < 0.03) continue; // Descarta ruido menor al 3%

      final etiquetaCientifica = _limpiarEtiqueta(_etiquetas[i]);
      final especieMatch = indicePorCientifico[etiquetaCientifica];

      if (especieMatch != null) {
        coincidencias.add(
          PrediccionEspecie(especie: especieMatch, confianza: score),
        );
      }
    }

    coincidencias.sort((a, b) => b.confianza.compareTo(a.confianza));
    return coincidencias.take(3).toList();
  }

  /// Limpia prefijos numéricos comunes en datasets (ej. "00142 Pharomachrus mocinno" -> "pharomachrus mocinno")
  static String _limpiarEtiqueta(String raw) {
    final sinCodigo = raw.replaceFirst(RegExp(r'^\d+[\s_-]+'), '');
    return sinCodigo.toLowerCase().trim();
  }

  static List<List<List<List<int>>>> _construirBufferUint8(img.Image image) {
    return [
      List.generate(_inputSize, (y) {
        return List.generate(_inputSize, (x) {
          final pixel = image.getPixel(x, y);
          return [pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt()];
        });
      }),
    ];
  }

  static List<List<List<List<double>>>> _construirBufferFloat32(img.Image image) {
    return [
      List.generate(_inputSize, (y) {
        return List.generate(_inputSize, (x) {
          final pixel = image.getPixel(x, y);
          return [
            (pixel.r - 127.5) / 127.5,
            (pixel.g - 127.5) / 127.5,
            (pixel.b - 127.5) / 127.5,
          ];
        });
      }),
    ];
  }

  static void liberar() {
    _interpreter?.close();
    _interpreter = null;
  }
}