import 'package:flutter/material.dart';
import '../core/services/logros_service.dart';
import '../core/services/locale_service.dart';
import '../core/theme/app_theme.dart';

class MedalleroScreen extends StatefulWidget {
  const MedalleroScreen({super.key});

  @override
  State<MedalleroScreen> createState() => _MedalleroScreenState();
}

class _MedalleroScreenState extends State<MedalleroScreen> {
  ResultadoRangos? _datos;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarRangos();
  }

  Future<void> _cargarRangos() async {
    final resultado = await LogrosService.evaluarProgreso();
    if (mounted) {
      setState(() {
        _datos = resultado;
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final esOscuro = AppTheme.isDark(context);
    final esIngles = LocaleService.esIngles;

    return Scaffold(
      appBar: AppBar(
        title: Text(esIngles ? 'Field Rank & Badges' : 'Rango de Campo'),
      ),
      body: _cargando || _datos == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTarjetaRangoActual(context, _datos!),
                  const SizedBox(height: 22),
                  Text(
                    esIngles
                        ? 'Rank Progression Ladder'
                        : 'Escalera de Rangos',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._datos!.todosLosRangos.map((rango) {
                    final desbloqueado =
                        _datos!.capturadas >= rango.especiesRequeridas;
                    final esElActual = desbloqueado &&
                        _datos!.rangoActual.id == rango.id;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor(context),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: esElActual
                              ? rango.color
                              : (desbloqueado
                                  ? rango.color.withValues(alpha: 0.45)
                                  : (esOscuro
                                      ? Colors.white10
                                      : Colors.grey.shade300)),
                          width: esElActual ? 2.0 : 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: desbloqueado
                                  ? LinearGradient(
                                      colors: [
                                        rango.color,
                                        rango.colorSecundario
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    )
                                  : null,
                              color: desbloqueado
                                  ? null
                                  : AppTheme.elevatedColor(context),
                            ),
                            child: Icon(
                              rango.icono,
                              color: desbloqueado
                                  ? Colors.white
                                  : AppTheme.secondaryText(context),
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      rango.nombre,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                        color: desbloqueado
                                            ? AppTheme.primaryText(context)
                                            : AppTheme.secondaryText(context),
                                      ),
                                    ),
                                    if (esElActual) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: rango.color
                                              .withValues(alpha: 0.2),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          esIngles ? 'CURRENT' : 'ACTUAL',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w900,
                                            color: rango.color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  rango.descripcion,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.secondaryText(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            children: [
                              Icon(
                                desbloqueado
                                    ? Icons.check_circle_rounded
                                    : Icons.lock_outline_rounded,
                                color: desbloqueado
                                    ? rango.color
                                    : AppTheme.secondaryText(context),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${rango.especiesRequeridas}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                  color: AppTheme.secondaryText(context),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Widget _buildTarjetaRangoActual(
      BuildContext context, ResultadoRangos datos) {
    final esIngles = LocaleService.esIngles;
    final tieneAlMenosUno =
        datos.capturadas >= datos.todosLosRangos.first.especiesRequeridas;
    final rango = datos.rangoActual;
    final siguiente = datos.siguienteRango;

    double progresoSiguiente = 1.0;
    String textoMeta = esIngles
        ? 'Maximum rank achieved!'
        : '¡Rango máximo alcanzado!';

    if (siguiente != null) {
      final base = tieneAlMenosUno ? rango.especiesRequeridas : 0;
      final meta = siguiente.especiesRequeridas;
      progresoSiguiente =
          ((datos.capturadas - base) / (meta - base)).clamp(0.0, 1.0);
      final faltan = meta - datos.capturadas;
      textoMeta = esIngles
          ? '$faltan more species to reach ${siguiente.nombre}'
          : 'Faltan $faltan especies para ${siguiente.nombre}';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: tieneAlMenosUno
              ? [rango.color, rango.colorSecundario]
              : [const Color(0xFF37474F), const Color(0xFF263238)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: rango.color.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Icon(
              tieneAlMenosUno ? rango.icono : Icons.explore_outlined,
              size: 38,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            tieneAlMenosUno
                ? rango.nombre.toUpperCase()
                : (esIngles ? 'UNRANKED WATCHER' : 'SIN RANGO AÚN'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            esIngles
                ? '${datos.capturadas} species captured'
                : '${datos.capturadas} especies capturadas',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progresoSiguiente,
              minHeight: 9,
              backgroundColor: Colors.black26,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            textoMeta,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}