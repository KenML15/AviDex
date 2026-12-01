import 'dart:io';
import 'package:flutter/material.dart';
import '../models/avistamiento.dart';

class FotoViewerScreen extends StatelessWidget {
  final Avistamiento avistamiento;
  final String nombreEspecie;

  const FotoViewerScreen({
    super.key,
    required this.avistamiento,
    required this.nombreEspecie,
  });

  @override
  Widget build(BuildContext context) {
    final specs = [
      if (avistamiento.camaraModelo != null) avistamiento.camaraModelo!,
      if (avistamiento.distanciaFocal != null) avistamiento.distanciaFocal!,
      if (avistamiento.apertura != null) avistamiento.apertura!,
      if (avistamiento.velocidad != null) avistamiento.velocidad!,
      if (avistamiento.iso != null) avistamiento.iso!,
    ].join(' • ');

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: Text(
          nombreEspecie,
          style: const TextStyle(fontSize: 18),
        ),
      ),
      body: Stack(
        children: [
          // Visor interactivo con zoom hasta 4x
          Center(
            child: InteractiveViewer(
              panEnabled: true,
              minScale: 1.0,
              maxScale: 4.5,
              child: Image.file(
                File(avistamiento.rutaFotoLocal),
                fit: BoxFit.contain,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
          ),

          // Barra inferior translúcida con datos de la captura
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.85),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${avistamiento.lugar} • ${avistamiento.fechaCaptura}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  if (specs.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      specs,
                      style: const TextStyle(
                        color: Colors.lightGreenAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}