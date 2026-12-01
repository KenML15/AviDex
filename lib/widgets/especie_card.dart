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
    final bool desbloqueada = especie.desbloqueada;
    final bool esOscuro = AppTheme.isDark(context);
    final Color colorRareza = Especie.colorPorRareza(especie.rareza);
    final int estrellas = Especie.estrellasPorRareza(especie.rareza);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: desbloqueada
                ? colorRareza.withValues(alpha: esOscuro ? 0.65 : 0.75)
                : (esOscuro ? Colors.white10 : Colors.grey.shade300),
            width: desbloqueada ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: desbloqueada
                  ? colorRareza.withValues(alpha: esOscuro ? 0.14 : 0.16)
                  : Colors.black.withValues(alpha: esOscuro ? 0.25 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(18)),
                    child: _buildImagen(context, desbloqueada),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: desbloqueada
                            ? colorRareza
                            : Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '#${especie.numeroCatalogo}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(
                          estrellas,
                          (_) => Icon(
                            Icons.star_rounded,
                            size: 12,
                            color: desbloqueada ? colorRareza : Colors.white54,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      especie.nombreComun,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: desbloqueada
                            ? AppTheme.primaryText(context)
                            : AppTheme.secondaryText(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      especie.nombreCientifico,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: AppTheme.secondaryText(context),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: colorRareza.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            especie.rareza,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: colorRareza,
                            ),
                          ),
                        ),
                        Icon(
                          desbloqueada
                              ? Icons.check_circle_rounded
                              : Icons.lock_outline_rounded,
                          size: 15,
                          color: desbloqueada
                              ? (esOscuro
                                  ? AppTheme.emeraldAccent
                                  : AppTheme.forestGreen)
                              : AppTheme.secondaryText(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagen(BuildContext context, bool desbloqueada) {
    final esOscuro = AppTheme.isDark(context);

    if (desbloqueada &&
        rutaFotoUsuario != null &&
        File(rutaFotoUsuario!).existsSync()) {
      return Hero(
        tag: 'especie_foto_${especie.id ?? especie.numeroCatalogo}',
        child: Image.file(
          File(rutaFotoUsuario!),
          fit: BoxFit.cover,
        ),
      );
    }

    return Container(
      color: esOscuro ? AppTheme.surfaceElevatedDark : Colors.grey.shade200,
      child: Center(
        child: Icon(
          Icons.flutter_dash_rounded,
          size: 46,
          color: esOscuro ? Colors.white24 : Colors.grey.shade400,
        ),
      ),
    );
  }
}