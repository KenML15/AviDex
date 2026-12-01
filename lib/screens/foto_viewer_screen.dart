import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/avistamiento.dart';
import '../models/especie.dart';
import '../core/theme/app_theme.dart';

class FotoViewerScreen extends StatefulWidget {
  final Avistamiento avistamiento;
  final Especie especie;

  const FotoViewerScreen({
    super.key,
    required this.avistamiento,
    required this.especie,
  });

  @override
  State<FotoViewerScreen> createState() => _FotoViewerScreenState();
}

class _FotoViewerScreenState extends State<FotoViewerScreen> {
  final GlobalKey _postalKey = GlobalKey();
  bool _generandoPostal = false;

  Future<void> _compartirPostalExif() async {
    if (_generandoPostal) return;
    setState(() => _generandoPostal = true);

    try {
      await Future.delayed(const Duration(milliseconds: 100));
      final boundary = _postalKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData != null) {
        final Uint8List pngBytes = byteData.buffer.asUint8List();
        final tempDir = await getTemporaryDirectory();
        final nombreLimpio = widget.especie.nombreComun
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]'), '_');
        final filePath = p.join(tempDir.path, 'avidex_postal_$nombreLimpio.png');
        final file = File(filePath);
        await file.writeAsBytes(pngBytes);

        await Share.shareXFiles(
          [XFile(filePath)],
          text:
              '${widget.especie.nombreComun} (${widget.especie.nombreCientifico}) - Capturado con Avidex 📸🦜',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo generar la postal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generandoPostal = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.especie.nombreComun),
        actions: [
          TextButton.icon(
            onPressed: _generandoPostal ? null : _compartirPostalExif,
            icon: _generandoPostal
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.ios_share_rounded, color: Color(0xFF69F0AE)),
            label: const Text(
              'Postal EXIF',
              style: TextStyle(
                color: Color(0xFF69F0AE),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // Visor interactivo principal con zoom
          Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.5,
              child: Image.file(
                File(widget.avistamiento.rutaFotoLocal),
                fit: BoxFit.contain,
              ),
            ),
          ),

          // Lienzo oculto fuera de pantalla para renderizar la postal en alta calidad
          Transform.translate(
            offset: const Offset(-10000, -10000),
            child: RepaintBoundary(
              key: _postalKey,
              child: _buildPlantillaPostal(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlantillaPostal() {
    final av = widget.avistamiento;
    final esp = widget.especie;
    final colorRareza = Especie.colorPorRareza(esp.rareza);
    final estrellas = Especie.estrellasPorRareza(esp.rareza);

    final datosCamara = <String>[
      if (av.camaraModelo != null && av.camaraModelo!.isNotEmpty)
        av.camaraModelo!,
      if (av.distanciaFocal != null && av.distanciaFocal!.isNotEmpty)
        av.distanciaFocal!,
      if (av.apertura != null && av.apertura!.isNotEmpty) av.apertura!,
      if (av.velocidad != null && av.velocidad!.isNotEmpty) av.velocidad!,
      if (av.iso != null && av.iso!.isNotEmpty) av.iso!,
    ];

    return Container(
      width: 600,
      color: AppTheme.darkSlate,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Fotografía principal
          Image.file(
            File(av.rutaFotoLocal),
            width: 600,
            fit: BoxFit.fitWidth,
          ),

          // Pie de foto editorial estilo revista / Pokédex
          Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF14191F), Color(0xFF1E272E)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Etiqueta Avidex + Número
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: Color(0xFF29B6F6),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'AVIDEX • #${esp.numeroCatalogo}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    // Insignia de Rareza
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: colorRareza.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colorRareza),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            esp.rareza.toUpperCase(),
                            style: TextStyle(
                              color: colorRareza,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 4),
                          ...List.generate(
                            estrellas,
                            (_) => Icon(Icons.star_rounded,
                                size: 13, color: colorRareza),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  esp.nombreComun,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '${esp.nombreCientifico}  •  ${esp.familia}',
                  style: const TextStyle(
                    color: Color(0xFF69F0AE),
                    fontStyle: FontStyle.italic,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                const Divider(color: Colors.white12, height: 1),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.location_on_rounded,
                              color: AppTheme.pokedexRed, size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              av.lugar,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      av.fechaCaptura,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                if (datosCamara.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Text(
                      datosCamara.join('   •   '),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}