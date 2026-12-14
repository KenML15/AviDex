import 'package:flutter/material.dart';
import '../core/services/bird_classifier_service.dart';
import '../core/services/locale_service.dart';
import '../core/theme/app_theme.dart';
import '../models/especie.dart';

class SugerenciasIaCard extends StatelessWidget {
  final bool analizando;
  final bool fotoSeleccionada;
  final ResultadoClasificacion? resultado;
  final Especie especieSeleccionada;
  final ValueChanged<Especie> onSeleccionarEspecie;

  const SugerenciasIaCard({
    super.key,
    required this.analizando,
    required this.fotoSeleccionada,
    required this.resultado,
    required this.especieSeleccionada,
    required this.onSeleccionarEspecie,
  });

  @override
  Widget build(BuildContext context) {
    if (!analizando && !fotoSeleccionada) {
      return const SizedBox.shrink();
    }

    final esOscuro = AppTheme.isDark(context);
    final esIngles = LocaleService.esIngles;
    final accentColor =
        esOscuro ? AppTheme.emeraldAccent : AppTheme.pokedexRed;
    final sugerencias = resultado?.predicciones ?? const [];
    final bajaConfianzaGeneral =
        sugerencias.isNotEmpty && sugerencias.first.esBajaConfianza;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.45),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 18, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  esIngles
                      ? 'AI Visual Suggestions (Top 3)'
                      : 'Sugerencias visuales IA (Top 3)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: AppTheme.primaryText(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (analizando)
            Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  esIngles
                      ? 'Analyzing plumage and silhouette...'
                      : 'Analizando plumaje y silueta...',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.secondaryText(context),
                  ),
                ),
              ],
            )
          else if (sugerencias.isEmpty)
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppTheme.elevatedColor(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: Colors.amber.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      (resultado?.imagenSinDetalle == true)
                          ? (esIngles
                              ? 'Image contrast or visual detail is too low for automatic analysis. Please select the species manually.'
                              : 'La imagen tiene muy bajo contraste o detalle visual para el análisis automático. Selecciona la especie manualmente.')
                          : (resultado != null &&
                                  !resultado!.especieBaseEnModelo)
                              ? (esIngles
                                  ? 'This species is outside the 364-species AI vision model. Your manual selection (${especieSeleccionada.nombreComun}) will be kept.'
                                  : 'Esta especie aún no está cubierta por el modelo visual (364 especies). Se mantendrá tu selección manual (${especieSeleccionada.nombreComun}).')
                              : (esIngles
                                  ? 'No conclusive AI match found for this photo. Verify manually before saving.'
                                  : 'No se encontró una coincidencia concluyente en esta foto. Verifica manualmente antes de guardar.'),
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: AppTheme.secondaryText(context),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (bajaConfianzaGeneral)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  esIngles
                      ? 'Moderate/low visual confidence — confirm the species manually:'
                      : 'Confianza visual moderada/baja — confirma la especie manualmente:',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.amber.shade700,
                  ),
                ),
              ),
            ...sugerencias.asMap().entries.map((entry) {
              final rank = entry.key + 1;
              final item = entry.value;
              final esActual = item.especie.id == especieSeleccionada.id;
              final colorRareza = Especie.colorPorRareza(item.especie.rareza);
              final badgeColor = item.esBajaConfianza
                  ? Colors.amber.shade800
                  : accentColor;

              return GestureDetector(
                onTap: () => onSeleccionarEspecie(item.especie),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: esActual
                        ? accentColor.withValues(alpha: 0.14)
                        : AppTheme.elevatedColor(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: esActual ? accentColor : Colors.transparent,
                      width: 1.3,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: colorRareza,
                        child: Text(
                          '#$rank',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.especie.nombreComun,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: AppTheme.primaryText(context),
                              ),
                            ),
                            Text(
                              item.especie.nombreCientifico,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                fontSize: 11,
                                color: AppTheme.secondaryText(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${item.porcentaje}%',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            color: badgeColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        esActual
                            ? Icons.check_circle_rounded
                            : Icons.swap_horiz_rounded,
                        size: 18,
                        color: esActual
                            ? accentColor
                            : AppTheme.secondaryText(context),
                      ),
                    ],
                  ),
                ),
              );
            }),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                esIngles
                    ? 'Guidance only (364-species model). Backgrounds or non-bird images may trigger false matches.'
                    : 'Orientativo (modelo de 364 especies). Fondos o imágenes sin aves pueden generar coincidencias erróneas.',
                style: TextStyle(
                  fontSize: 10.5,
                  color: AppTheme.secondaryText(context),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}