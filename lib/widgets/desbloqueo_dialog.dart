import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/especie.dart';
import '../core/theme/app_theme.dart';

class DesbloqueoDialog extends StatefulWidget {
  final Especie especie;
  final String rutaFoto;

  const DesbloqueoDialog({
    super.key,
    required this.especie,
    required this.rutaFoto,
  });

  static Future<void> mostrar(
    BuildContext context, {
    required Especie especie,
    required String rutaFoto,
  }) async {
    HapticFeedback.heavyImpact();
    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Especie desbloqueada',
      barrierColor: Colors.black.withValues(alpha: 0.78),
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, __, ___) => DesbloqueoDialog(
        especie: especie,
        rutaFoto: rutaFoto,
      ),
      transitionBuilder: (_, animation, __, child) {
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.elasticOut,
        );
        return ScaleTransition(
          scale: Tween<double>(begin: 0.75, end: 1.0).animate(curve),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
    );
  }

  @override
  State<DesbloqueoDialog> createState() => _DesbloqueoDialogState();
}

class _DesbloqueoDialogState extends State<DesbloqueoDialog> {
  @override
  Widget build(BuildContext context) {
    final colorRareza = Especie.colorPorRareza(widget.especie.rareza);
    final estrellas = Especie.estrellasPorRareza(widget.especie.rareza);

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.85,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A2226), Color(0xFF263238)],
            ),
            border: Border.all(color: colorRareza, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: colorRareza.withValues(alpha: 0.45),
                blurRadius: 28,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  color: colorRareza.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colorRareza),
                ),
                child: const Text(
                  '¡NUEVA ESPECIE REGISTRADA!',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  height: 210,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Image.file(
                    File(widget.rutaFoto),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '#${widget.especie.numeroCatalogo}',
                    style: TextStyle(
                      color: colorRareza,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ...List.generate(
                    estrellas,
                    (_) => Icon(
                      Icons.star_rounded,
                      color: colorRareza,
                      size: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.especie.nombreComun,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                widget.especie.nombreCientifico,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF69F0AE),
                  fontStyle: FontStyle.italic,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.pokedexRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    '¡Genial!',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}