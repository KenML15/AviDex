import 'package:flutter/material.dart';
import '../data/database/database_helper.dart';
import '../models/especie.dart';
import '../core/theme/app_theme.dart';

class EstadisticasScreen extends StatefulWidget {
  const EstadisticasScreen({super.key});

  @override
  State<EstadisticasScreen> createState() => _EstadisticasScreenState();
}

class _EstadisticasScreenState extends State<EstadisticasScreen> {
  bool _cargando = true;
  int _totalEspecies = 0;
  int _capturadas = 0;
  int _totalFotos = 0;

  String _camaraFavorita = 'Sin datos';
  String _focalFavorita = 'Sin datos';
  String _isoFavorito = 'Sin datos';
  String _lugarTop = 'Sin datos';

  final Map<String, int> _conteoRarezas = {
    'Legendaria': 0,
    'Rara': 0,
    'Poco Común': 0,
    'Común': 0,
  };

  final Map<String, int> _totalPorFamilia = {};
  final Map<String, int> _capturadasPorFamilia = {};

  @override
  void initState() {
    super.initState();
    _calcularMetricas();
  }

  Future<void> _calcularMetricas() async {
    final especies = await DatabaseHelper.instance.getAllEspecies();
    final Map<String, int> freqCamaras = {};
    final Map<String, int> freqFocales = {};
    final Map<String, int> freqIsos = {};
    final Map<String, int> freqLugares = {};

    int fotosAcumuladas = 0;

    for (final esp in especies) {
      _totalPorFamilia[esp.familia] = (_totalPorFamilia[esp.familia] ?? 0) + 1;

      if (esp.desbloqueada) {
        _capturadasPorFamilia[esp.familia] =
            (_capturadasPorFamilia[esp.familia] ?? 0) + 1;
        _conteoRarezas[esp.rareza] = (_conteoRarezas[esp.rareza] ?? 0) + 1;

        if (esp.id != null) {
          final avistamientos =
              await DatabaseHelper.instance.getAvistamientosPorEspecie(esp.id!);
          fotosAcumuladas += avistamientos.length;

          for (final av in avistamientos) {
            if (av.camaraModelo != null && av.camaraModelo!.trim().isNotEmpty) {
              final cam = av.camaraModelo!.trim();
              freqCamaras[cam] = (freqCamaras[cam] ?? 0) + 1;
            }
            if (av.distanciaFocal != null &&
                av.distanciaFocal!.trim().isNotEmpty) {
              final foc = av.distanciaFocal!.trim();
              freqFocales[foc] = (freqFocales[foc] ?? 0) + 1;
            }
            if (av.iso != null && av.iso!.trim().isNotEmpty) {
              final isoVal = av.iso!.trim();
              freqIsos[isoVal] = (freqIsos[isoVal] ?? 0) + 1;
            }
            if (av.lugar.trim().isNotEmpty) {
              final lug = av.lugar.trim();
              freqLugares[lug] = (freqLugares[lug] ?? 0) + 1;
            }
          }
        }
      }
    }

    setState(() {
      _totalEspecies = especies.length;
      _capturadas = especies.where((e) => e.desbloqueada).length;
      _totalFotos = fotosAcumuladas;
      _camaraFavorita = _obtenerMasFrecuente(freqCamaras);
      _focalFavorita = _obtenerMasFrecuente(freqFocales);
      _isoFavorito = _obtenerMasFrecuente(freqIsos);
      _lugarTop = _obtenerMasFrecuente(freqLugares);
      _cargando = false;
    });
  }

  String _obtenerMasFrecuente(Map<String, int> mapa) {
    if (mapa.isEmpty) return 'Sin datos EXIF';
    String topKey = mapa.keys.first;
    int maxCount = mapa.values.first;
    mapa.forEach((key, count) {
      if (count > maxCount) {
        maxCount = count;
        topKey = key;
      }
    });
    return '$topKey ($maxCount)';
  }

  @override
  Widget build(BuildContext context) {
    final esOscuro = AppTheme.isDark(context);
    final familiasOrdenadas = _totalPorFamilia.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estadísticas de Campo'),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildKpiCard(
                        context,
                        'Especies',
                        '$_capturadas / $_totalEspecies',
                        Icons.flutter_dash,
                        esOscuro
                            ? AppTheme.emeraldAccent
                            : AppTheme.forestGreen,
                      ),
                      const SizedBox(width: 12),
                      _buildKpiCard(
                        context,
                        'Capturas',
                        '$_totalFotos fotos',
                        Icons.camera_alt_rounded,
                        AppTheme.pokedexRed,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  Text(
                    'Equipo y Óptica Más Usada',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: esOscuro
                          ? AppTheme.cardColor(context)
                          : AppTheme.darkSlate,
                      borderRadius: BorderRadius.circular(20),
                      border: esOscuro
                          ? Border.all(color: Colors.white10)
                          : null,
                    ),
                    child: Column(
                      children: [
                        _buildEquipoRow(Icons.photo_camera,
                            'Cámara principal', _camaraFavorita),
                        const Divider(color: Colors.white12, height: 20),
                        _buildEquipoRow(Icons.straighten,
                            'Distancia focal', _focalFavorita),
                        const Divider(color: Colors.white12, height: 20),
                        _buildEquipoRow(
                            Icons.iso, 'Sensibilidad ISO', _isoFavorito),
                        const Divider(color: Colors.white12, height: 20),
                        _buildEquipoRow(
                            Icons.location_on, 'Locación top', _lugarTop),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  Text(
                    'Colección por Rareza',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 2.3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    children: _conteoRarezas.entries.map((entry) {
                      final color = Especie.colorPorRareza(entry.key);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.cardColor(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: color.withValues(alpha: 0.5), width: 1.5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              entry.key,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: color,
                              ),
                            ),
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: color,
                              child: Text(
                                '${entry.value}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),

                  Text(
                    'Avance por Familia Taxonómica',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor(context),
                      borderRadius: BorderRadius.circular(20),
                      border: esOscuro
                          ? Border.all(color: Colors.white10)
                          : null,
                    ),
                    child: Column(
                      children: familiasOrdenadas.map((familia) {
                        final totalFam = _totalPorFamilia[familia] ?? 1;
                        final capFam = _capturadasPorFamilia[familia] ?? 0;
                        final progreso = capFam / totalFam;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    familia,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: AppTheme.primaryText(context),
                                    ),
                                  ),
                                  Text(
                                    '$capFam / $totalFam',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      color: capFam > 0
                                          ? AppTheme.emeraldAccent
                                          : AppTheme.secondaryText(context),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: progreso,
                                  minHeight: 7,
                                  backgroundColor: esOscuro
                                      ? Colors.white10
                                      : Colors.grey.shade200,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    AppTheme.emeraldAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildKpiCard(BuildContext context, String titulo, String valor,
      IconData icono, Color color) {
    final esOscuro = AppTheme.isDark(context);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(18),
          border: esOscuro ? Border.all(color: Colors.white10) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: esOscuro ? 0.25 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.16),
              child: Icon(icono, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.secondaryText(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    valor,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEquipoRow(IconData icono, String etiqueta, String valor) {
    return Row(
      children: [
        Icon(icono, color: const Color(0xFF69F0AE), size: 18),
        const SizedBox(width: 10),
        Text(
          etiqueta,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            valor,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}