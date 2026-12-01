import 'dart:io';
import 'package:flutter/material.dart';
import '../models/especie.dart';
import '../core/theme/app_theme.dart';

class EspecieCard extends StatelessWidget {
  final Especie especie;
  final String? rutaFotoUsuario;
  final VoidCallback onTap;

  const EspecieCard({
    super.key,
    required this.especie,
    this.rutaFotoUsuario,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool estaDesbloqueada = especie.desbloqueada;
    final Color colorRareza = Especie.colorPorRareza(especie.rareza);
    final int estrellas = Especie.estrellasPorRareza(especie.rareza);
    final bool esLegendaria = especie.rareza == 'Legendaria';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: estaDesbloqueada
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: esLegendaria
                      ? [const Color(0xFFFFFDE7), const Color(0xFFFFECB3)]
                      : [Colors.white, colorRareza.withValues(alpha: 0.12)],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF263238), Color(0xFF1A2226)],
                ),
          border: Border.all(
            color: estaDesbloqueada
                ? colorRareza.withValues(alpha: esLegendaria ? 0.95 : 0.6)
                : colorRareza.withValues(alpha: 0.35),
            width: esLegendaria && estaDesbloqueada ? 2.2 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: estaDesbloqueada
                  ? colorRareza.withValues(alpha: esLegendaria ? 0.32 : 0.14)
                  : Colors.black.withValues(alpha: 0.18),
              blurRadius: esLegendaria && estaDesbloqueada ? 16 : 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              Positioned(
                right: -6,
                top: -8,
                child: Text(
                  especie.numeroCatalogo,
                  style: TextStyle(
                    fontSize: 54,
                    fontWeight: FontWeight.w900,
                    color: estaDesbloqueada
                        ? colorRareza.withValues(alpha: 0.1)
                        : Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: estaDesbloqueada
                                ? colorRareza.withValues(alpha: 0.15)
                                : Colors.white10,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '#${especie.numeroCatalogo}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              color: estaDesbloqueada
                                  ? colorRareza
                                  : Colors.white70,
                            ),
                          ),
                        ),
                        // Estrellas de rareza
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(
                            estrellas,
                            (_) => Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: estaDesbloqueada
                                  ? colorRareza
                                  : colorRareza.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Hero(
                        tag: 'ave_${especie.id}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: _buildImagen(),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          especie.nombreComun,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: estaDesbloqueada
                                ? AppTheme.darkSlate
                                : Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                especie.nombreCientifico,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  fontSize: 11,
                                  color: estaDesbloqueada
                                      ? Colors.grey.shade600
                                      : Colors.white54,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              especie.rareza.toUpperCase(),
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.4,
                                color: colorRareza,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagen() {
    if (especie.desbloqueada &&
        rutaFotoUsuario != null &&
        File(rutaFotoUsuario!).existsSync()) {
      return Image.file(
        File(rutaFotoUsuario!),
        fit: BoxFit.cover,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.flutter_dash,
              size: 46,
              color: Colors.white24,
            ),
            SizedBox(height: 4),
            Text(
              'POR DESCUBRIR',
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 1.2,
                color: Colors.white38,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}