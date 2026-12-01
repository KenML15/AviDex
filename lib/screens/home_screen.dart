import 'package:flutter/material.dart';
import '../data/database/database_helper.dart';
import '../models/especie.dart';
import '../widgets/especie_card.dart';
import '../core/theme/app_theme.dart';
import '../core/services/backup_service.dart';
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
    setState(() => _exportando = true);

    try {
      await BackupService.exportarYCompartirRespaldo();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al exportar respaldo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
          // Interruptor Modo Nocturno / Día
          ValueListenableBuilder<ThemeMode>(
            valueListenable: AppTheme.themeModeNotifier,
            builder: (_, modo, __) {
              final esOscuro = modo == ThemeMode.dark;
              return IconButton(
                icon: Icon(
                  esOscuro
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_outlined,
                ),
                tooltip: esOscuro ? 'Modo día' : 'Modo nocturno de campo',
                onPressed: AppTheme.alternarTema,
              );
            },
          ),
          // Menú de Respaldo ZIP (Exportar / Restaurar)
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
              tooltip: 'Respaldo de colección',
              onSelected: (opcion) async {
                if (opcion == 'exportar') {
                  await _generarRespaldo();
                } else if (opcion == 'importar') {
                  setState(() => _exportando = true);
                  try {
                    final cantidad = await BackupService.importarRespaldoZip();
                    if (cantidad >= 0 && mounted) {
                      await _cargarDatos();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Respaldo restaurado ($cantidad avistamientos importados)',
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error al restaurar: $e')),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _exportando = false);
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'exportar',
                  child: ListTile(
                    leading: Icon(Icons.upload_file_rounded),
                    title: Text('Exportar respaldo ZIP'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'importar',
                  child: ListTile(
                    leading: Icon(Icons.restore_page_rounded),
                    title: Text('Restaurar desde ZIP'),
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
        backgroundColor: AppTheme.pokedexRed,
        foregroundColor: Colors.white,
        elevation: 6,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Nueva Especie',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppTheme.pokedexRed, AppTheme.pokedexDarkRed],
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'PROGRESO DE CAMPO',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                          Text(
                            '$capturadas de $total especies (${(porcentaje * 100).round()}%)',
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
                          backgroundColor: Colors.black26,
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
                        decoration: InputDecoration(
                          hintText: 'Buscar ave, nombre científico o #...',
                          hintStyle: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppTheme.pokedexRed,
                          ),
                          filled: true,
                          fillColor: Colors.white,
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
                      _buildFilterPill('Todas ($total)', 'TODAS'),
                      const SizedBox(width: 8),
                      _buildFilterPill('Capturadas ($capturadas)', 'CAPTURADAS'),
                      const SizedBox(width: 8),
                      _buildFilterPill(
                          'Pendientes (${total - capturadas})', 'PENDIENTES'),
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
                      _buildRarezaChip('Todas', 'TODAS', AppTheme.darkSlate),
                      const SizedBox(width: 6),
                      _buildRarezaChip('Legendaria', 'Legendaria',
                          Especie.colorPorRareza('Legendaria')),
                      const SizedBox(width: 6),
                      _buildRarezaChip(
                          'Rara', 'Rara', Especie.colorPorRareza('Rara')),
                      const SizedBox(width: 6),
                      _buildRarezaChip('Poco Común', 'Poco Común',
                          Especie.colorPorRareza('Poco Común')),
                      const SizedBox(width: 6),
                      _buildRarezaChip(
                          'Común', 'Común', Especie.colorPorRareza('Común')),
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
                                  size: 48, color: Colors.grey.shade400),
                              const SizedBox(height: 8),
                              Text(
                                'No hay especies que coincidan',
                                style: TextStyle(color: Colors.grey.shade600),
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
            color: seleccionado ? AppTheme.darkSlate : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: seleccionado ? AppTheme.darkSlate : Colors.grey.shade300,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: seleccionado ? Colors.white : AppTheme.darkSlate,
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
    return GestureDetector(
      onTap: () {
        _filtroRareza = valor;
        _aplicarFiltros();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: seleccionado ? color : Colors.white,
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
                color: seleccionado ? Colors.white : color,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: seleccionado ? Colors.white : color,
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