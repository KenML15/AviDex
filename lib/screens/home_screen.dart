import 'package:flutter/material.dart';
import '../data/database/database_helper.dart';
import '../models/especie.dart';
import '../widgets/especie_card.dart';
import '../core/theme/app_theme.dart';
import '../core/services/backup_service.dart';
import '../core/services/locale_service.dart';
import 'especie_detail_screen.dart';
import 'add_especie_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _todasLasEspecies = <Especie>[];
  var _especiesFiltradas = <Especie>[];
  final Map<int, String> _fotosPrincipales = {};
  bool _cargando = true;
  bool _exportando = false;
  String _textoBusqueda = '';
  String _filtroEstado = 'TODAS';
  String _filtroRareza = 'TODAS';

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    final especies = await DatabaseHelper.instance.getAllEspecies();
    _fotosPrincipales.clear();

    for (final esp in especies) {
      if (esp.desbloqueada && esp.id != null) {
        final avistamiento =
            await DatabaseHelper.instance.getFotoPrincipalEspecie(esp.id!);
        if (avistamiento != null) {
          _fotosPrincipales[esp.id!] = avistamiento.rutaFotoLocal;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _todasLasEspecies = especies;
      _cargando = false;
    });
    _aplicarFiltros();
  }

  void _aplicarFiltros() {
    setState(() {
      _especiesFiltradas = _todasLasEspecies.where((esp) {
        final coincideTexto = esp.nombreComun
                .toLowerCase()
                .contains(_textoBusqueda.toLowerCase()) ||
            esp.nombreCientifico
                .toLowerCase()
                .contains(_textoBusqueda.toLowerCase()) ||
            esp.numeroCatalogo.contains(_textoBusqueda);

        bool coincideEstado = true;
        if (_filtroEstado == 'CAPTURADAS') {
          coincideEstado = esp.desbloqueada;
        } else if (_filtroEstado == 'PENDIENTES') {
          coincideEstado = !esp.desbloqueada;
        }

        bool coincideRareza = true;
        if (_filtroRareza != 'TODAS') {
          coincideRareza = esp.rareza == _filtroRareza;
        }

        return coincideTexto && coincideEstado && coincideRareza;
      }).toList();
    });
  }

  Future<void> _irAAgregarEspecie() async {
    final creada = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddEspecieScreen(totalActual: _todasLasEspecies.length),
      ),
    );
    if (creada == true) {
      _cargarDatos();
    }
  }

  Future<void> _generarRespaldo() async {
    if (_exportando) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exportando = true);

    try {
      await BackupService.exportarYCompartirRespaldo();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esOscuro = AppTheme.isDark(context);
    final esIngles = LocaleService.esIngles;
    final int capturadas =
        _todasLasEspecies.where((e) => e.desbloqueada).length;
    final int total = _todasLasEspecies.length;
    final double porcentaje = total > 0 ? capturadas / total : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  center: Alignment(-0.3, -0.3),
                  colors: [Colors.white, Color(0xFF29B6F6), Color(0xFF0277BD)],
                ),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildLed(const Color(0xFFFF5252)),
            const SizedBox(width: 4),
            _buildLed(const Color(0xFFFFD740)),
            const SizedBox(width: 4),
            _buildLed(const Color(0xFF69F0AE)),
            const SizedBox(width: 12),
            const Text('Avidex'),
          ],
        ),
        actions: [
          // Selector bilingüe ES / EN
          TextButton(
            onPressed: LocaleService.alternarIdioma,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: const Size(38, 34),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white54),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                esIngles ? 'EN' : 'ES',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          // Interruptor Modo Nocturno / Día
          ValueListenableBuilder<ThemeMode>(
            valueListenable: AppTheme.themeModeNotifier,
            builder: (_, modo, __) {
              final dark = modo == ThemeMode.dark;
              return IconButton(
                icon: Icon(
                  dark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
                ),
                tooltip: dark
                    ? LocaleService.t('modo_dia')
                    : LocaleService.t('modo_nocturno'),
                onPressed: AppTheme.alternarTema,
              );
            },
          ),
          // Menú de Respaldo ZIP
          if (_exportando)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
              ),
            )
          else
            PopupMenuButton<String>(
              icon: const Icon(Icons.cloud_sync_outlined),
              tooltip: esIngles ? 'Collection backup' : 'Respaldo de colección',
              onSelected: (opcion) async {
                if (opcion == 'exportar') {
                  await _generarRespaldo();
                } else if (opcion == 'importar') {
                  final messenger = ScaffoldMessenger.of(context);
                  setState(() => _exportando = true);
                  try {
                    final res = await BackupService.importarRespaldoZip();
                    if (!res.cancelado && mounted) {
                      await _cargarDatos();
                      if (!mounted) return;
                      final partes = <String>[
                        esIngles
                            ? '${res.restaurados} imported'
                            : '${res.restaurados} importados',
                        if (res.omitidosDuplicados > 0)
                          esIngles
                              ? '${res.omitidosDuplicados} duplicates skipped'
                              : '${res.omitidosDuplicados} duplicados omitidos',
                        if (res.sinFoto > 0)
                          esIngles
                              ? '${res.sinFoto} without photo'
                              : '${res.sinFoto} sin foto',
                      ];
                      messenger.showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 4),
                          content: Text(
                            esIngles
                                ? 'Backup restored: ${partes.join(' · ')}'
                                : 'Respaldo restaurado: ${partes.join(' · ')}',
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          backgroundColor: Colors.red.shade700,
                          content: Text(
                            esIngles
                                ? 'Restore failed: $e'
                                : 'Error al restaurar: $e',
                          ),
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _exportando = false);
                  }
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'exportar',
                  child: ListTile(
                    leading: const Icon(Icons.upload_file_rounded),
                    title: Text(LocaleService.t('exportar_zip')),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'importar',
                  child: ListTile(
                    leading: const Icon(Icons.restore_page_rounded),
                    title: Text(LocaleService.t('restaurar_zip')),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _irAAgregarEspecie,
        backgroundColor:
            esOscuro ? AppTheme.emeraldAccent : AppTheme.pokedexRed,
        foregroundColor: esOscuro ? const Color(0xFF0B0F12) : Colors.white,
        elevation: 6,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          LocaleService.t('nueva_especie'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: esOscuro
                          ? [const Color(0xFF151C21), const Color(0xFF0F1418)]
                          : [AppTheme.pokedexRed, AppTheme.pokedexDarkRed],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                    border: esOscuro
                        ? const Border(
                            bottom: BorderSide(color: Colors.white10),
                          )
                        : null,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            LocaleService.t('progreso_campo'),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                          Text(
                            esIngles
                                ? '$capturadas of $total ${LocaleService.t('especies_de')} (${(porcentaje * 100).round()}%)'
                                : '$capturadas de $total ${LocaleService.t('especies_de')} (${(porcentaje * 100).round()}%)',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: porcentaje,
                          minHeight: 8,
                          backgroundColor:
                              esOscuro ? Colors.white12 : Colors.black26,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF69F0AE),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        onChanged: (valor) {
                          _textoBusqueda = valor;
                          _aplicarFiltros();
                        },
                        style: TextStyle(
                          color: AppTheme.primaryText(context),
                        ),
                        decoration: InputDecoration(
                          hintText: LocaleService.t('buscar_hint'),
                          hintStyle: TextStyle(
                            color: AppTheme.secondaryText(context),
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: esOscuro
                                ? AppTheme.emeraldAccent
                                : AppTheme.pokedexRed,
                          ),
                          filled: true,
                          fillColor: esOscuro
                              ? AppTheme.elevatedColor(context)
                              : Colors.white,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 0),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Filtros de Estado
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Row(
                    children: [
                      _buildFilterPill(
                          '${LocaleService.t('todas')} ($total)', 'TODAS'),
                      const SizedBox(width: 8),
                      _buildFilterPill(
                          '${LocaleService.t('capturadas')} ($capturadas)',
                          'CAPTURADAS'),
                      const SizedBox(width: 8),
                      _buildFilterPill(
                          '${LocaleService.t('pendientes')} (${total - capturadas})',
                          'PENDIENTES'),
                    ],
                  ),
                ),

                // Filtros de Rareza horizontales
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _buildRarezaChip(
                        LocaleService.t('todas'),
                        'TODAS',
                        esOscuro ? AppTheme.emeraldAccent : AppTheme.darkSlate,
                      ),
                      const SizedBox(width: 6),
                      _buildRarezaChip(
                          LocaleService.traducirRareza('Legendaria'),
                          'Legendaria',
                          Especie.colorPorRareza('Legendaria')),
                      const SizedBox(width: 6),
                      _buildRarezaChip(LocaleService.traducirRareza('Rara'),
                          'Rara', Especie.colorPorRareza('Rara')),
                      const SizedBox(width: 6),
                      _buildRarezaChip(
                          LocaleService.traducirRareza('Poco Común'),
                          'Poco Común',
                          Especie.colorPorRareza('Poco Común')),
                      const SizedBox(width: 6),
                      _buildRarezaChip(LocaleService.traducirRareza('Común'),
                          'Común', Especie.colorPorRareza('Común')),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                Expanded(
                  child: _especiesFiltradas.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off_rounded,
                                  size: 48,
                                  color: AppTheme.secondaryText(context)),
                              const SizedBox(height: 8),
                              Text(
                                LocaleService.t('sin_coincidencias'),
                                style: TextStyle(
                                  color: AppTheme.secondaryText(context),
                                ),
                              ),
                            ],
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.75,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                          ),
                          itemCount: _especiesFiltradas.length,
                          itemBuilder: (context, index) {
                            final especie = _especiesFiltradas[index];
                            return EspecieCard(
                              especie: especie,
                              rutaFotoUsuario: _fotosPrincipales[especie.id],
                              onTap: () async {
                                final actualizado = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        EspecieDetailScreen(especie: especie),
                                  ),
                                );
                                if (actualizado == true) {
                                  _cargarDatos();
                                }
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildLed(Color color) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black26, width: 1),
      ),
    );
  }

  Widget _buildFilterPill(String label, String valor) {
    final bool seleccionado = _filtroEstado == valor;
    final esOscuro = AppTheme.isDark(context);
    final activeBg = esOscuro ? AppTheme.emeraldAccent : AppTheme.darkSlate;
    final activeText = esOscuro ? const Color(0xFF0B0F12) : Colors.white;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          _filtroEstado = valor;
          _aplicarFiltros();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: seleccionado ? activeBg : AppTheme.cardColor(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: seleccionado
                  ? activeBg
                  : (esOscuro ? Colors.white12 : Colors.grey.shade300),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: seleccionado ? activeText : AppTheme.primaryText(context),
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRarezaChip(String label, String valor, Color color) {
    final bool seleccionado = _filtroRareza == valor;
    final esOscuro = AppTheme.isDark(context);

    return GestureDetector(
      onTap: () {
        _filtroRareza = valor;
        _aplicarFiltros();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: seleccionado ? color : AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (valor != 'TODAS') ...[
              Icon(
                Icons.star_rounded,
                size: 14,
                color: seleccionado
                    ? (esOscuro ? const Color(0xFF0B0F12) : Colors.white)
                    : color,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: seleccionado
                    ? (esOscuro ? const Color(0xFF0B0F12) : Colors.white)
                    : (valor == 'TODAS'
                        ? AppTheme.primaryText(context)
                        : color),
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}