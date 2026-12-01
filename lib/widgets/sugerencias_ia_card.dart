import 'package:flutter/material.dart';
import '../core/services/bird_classifier_service.dart';
import '../core/services/locale_service.dart';
import '../core/theme/app_theme.dart';
import '../models/especie.dart';

class SugerenciasIaCard extends StatelessWidget {
  final bool analizando;
  final List<PrediccionEspecie> sugerencias;
  final Especie especieSeleccionada;
  final ValueChanged<Especie> onSeleccionarEspecie;

  const SugerenciasIaCard({
    super.key,
    required this.analizando,
    required this.sugerencias,
    required this.especieSeleccionada,
    required this.onSeleccionarEspecie,
  });

  @override
  Widget build(BuildContext context) {
    if (!analizando && sugerencias.isEmpty) {
      return const SizedBox.shrink();
    }

    final esOscuro = AppTheme.isDark(context);
    final esIngles = LocaleService.esIngles;
    final accentColor =
        esOscuro ? AppTheme.emeraldAccent : AppTheme.pokedexRed;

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
              Text(
                esIngles
                    ? 'Offline AI Identification (Top 3)'
                    : 'Identificación IA Offline (Top 3)',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: AppTheme.primaryText(context),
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
          else
            ...sugerencias.asMap().entries.map((entry) {
              final rank = entry.key + 1;
              final item = entry.value;
              final esActual = item.especie.id == especieSeleccionada.id;
              final colorRareza = Especie.colorPorRareza(item.especie.rareza);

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
                          color: accentColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${item.porcentaje}%',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            color: accentColor,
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
        ],
      ),
    );
  }
}