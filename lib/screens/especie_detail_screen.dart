import 'dart:io';
import 'package:flutter/material.dart';
import '../models/especie.dart';
import '../models/avistamiento.dart';
import '../data/database/database_helper.dart';
import '../core/theme/app_theme.dart';
import 'add_foto_screen.dart';
import 'foto_viewer_screen.dart';
import '../widgets/desbloqueo_dialog.dart';

class EspecieDetailScreen extends StatefulWidget {
  final Especie especie;

  const EspecieDetailScreen({super.key, required this.especie});

  @override
  State<EspecieDetailScreen> createState() => _EspecieDetailScreenState();
}

class _EspecieDetailScreenState extends State<EspecieDetailScreen> {
  late String _rarezaActual;
  var _avistamientos = <Avistamiento>[];
  bool _cargando = true;
  bool _huboCambios = false;

  @override
  void initState() {
    super.initState();
    _rarezaActual = widget.especie.rareza;
    _cargarAvistamientos();
  }

  Future<void> _cargarAvistamientos() async {
    setState(() => _cargando = true);
    final lista = await DatabaseHelper.instance
        .getAvistamientosPorEspecie(widget.especie.id!);
    setState(() {
      _avistamientos = lista;
      _cargando = false;
    });
  }

  void _mostrarSelectorRareza() {
    const niveles = ['Común', 'Poco Común', 'Rara', 'Legendaria'];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Calificar Rareza de la Especie',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            ...niveles.map((nivel) {
              final color = Especie.colorPorRareza(nivel);
              final estrellas = Especie.estrellasPorRareza(nivel);
              final seleccionada = _rarezaActual == nivel;

              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                tileColor:
                    seleccionada ? color.withValues(alpha: 0.12) : null,
                leading: CircleAvatar(
                  backgroundColor: color,
                  child: const Icon(Icons.star_rounded, color: Colors.white),
                ),
                title: Text(
                  nivel,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    estrellas,
                    (_) => Icon(Icons.star_rounded, color: color, size: 20),
                  ),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (widget.especie.id != null) {
                    await DatabaseHelper.instance
                        .actualizarRarezaEspecie(widget.especie.id!, nivel);
                    setState(() {
                      _rarezaActual = nivel;
                      _huboCambios = true;
                    });
                  }
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _irAAgregarFoto() async {
  final estabaBloqueada = _avistamientos.isEmpty;

  final resultado = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => AddFotoScreen(especie: widget.especie),
    ),
  );

  if (resultado == true) {
    _huboCambios = true;
    await _cargarAvistamientos();

    if (estabaBloqueada && _avistamientos.isNotEmpty && mounted) {
      await DesbloqueoDialog.mostrar(
        context,
        especie: widget.especie.copyWith(rareza: _rarezaActual),
        rutaFoto: _avistamientos.first.rutaFotoLocal,
      );
    }
  }
}

  void _abrirVisor(Avistamiento item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FotoViewerScreen(
          avistamiento: item,
          especie: widget.especie,
        ),
      ),
    );
  }

  Future<void> _confirmarEliminar(Avistamiento item) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar fotografía'),
        content: const Text(
          '¿Seguro que deseas eliminar este avistamiento? Si es la única foto, la especie volverá a bloquearse.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true && item.id != null) {
      await DatabaseHelper.instance
          .eliminarAvistamiento(item.id!, widget.especie.id!);

      final archivo = File(item.rutaFotoLocal);
      if (await archivo.exists()) {
        await archivo.delete();
      }

      _huboCambios = true;
      await _cargarAvistamientos();
    }
  }

  @override
  Widget build(BuildContext context) {
    final fotoPrincipal =
        _avistamientos.isNotEmpty ? _avistamientos.first : null;
    final colorRareza = Especie.colorPorRareza(_rarezaActual);
    final estrellas = Especie.estrellasPorRareza(_rarezaActual);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _huboCambios);
        }
      },
      child: Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _irAAgregarFoto,
          backgroundColor: AppTheme.forestGreen,
          foregroundColor: Colors.white,
          elevation: 6,
          icon: const Icon(Icons.add_a_photo_rounded),
          label: const Text(
            'Registrar Captura',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: _cargando
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                slivers: [
                  SliverAppBar(
                    expandedHeight: 310,
                    pinned: true,
                    backgroundColor: AppTheme.darkSlate,
                    flexibleSpace: FlexibleSpaceBar(
                      title: Text(
                        widget.especie.nombreComun,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          shadows: [
                            Shadow(color: Colors.black87, blurRadius: 8),
                          ],
                        ),
                      ),
                      background: GestureDetector(
                        onTap: fotoPrincipal != null
                            ? () => _abrirVisor(fotoPrincipal)
                            : null,
                        child: Hero(
                          tag: 'ave_${widget.especie.id}',
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (fotoPrincipal != null &&
                                  File(fotoPrincipal.rutaFotoLocal)
                                      .existsSync())
                                Image.file(
                                  File(fotoPrincipal.rutaFotoLocal),
                                  fit: BoxFit.cover,
                                )
                              else
                                Container(
                                  color: AppTheme.darkSlate,
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.flutter_dash,
                                          size: 90, color: Colors.white24),
                                      SizedBox(height: 8),
                                      Text(
                                        'ESPECIE SIN FOTOGRAFIAR',
                                        style: TextStyle(
                                          color: Colors.white54,
                                          letterSpacing: 1.2,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black38,
                                      Colors.transparent,
                                      Colors.black87,
                                    ],
                                  ),
                                ),
                              ),
                              // Insignia de Rareza interactiva arriba a la derecha
                              Positioned(
                                top: 48,
                                right: 16,
                                child: GestureDetector(
                                  onTap: _mostrarSelectorRareza,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: colorRareza,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: Colors.white, width: 1.5),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black45,
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _rarezaActual.toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 11,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        ...List.generate(
                                          estrellas,
                                          (_) => const Icon(
                                            Icons.star_rounded,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        const Icon(
                                          Icons.edit,
                                          color: Colors.white70,
                                          size: 12,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        widget.especie.nombreCientifico,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontStyle: FontStyle.italic,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.forestGreen,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppTheme.forestGreen
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        widget.especie.familia,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.forestGreen,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(Icons.terrain_rounded,
                                        size: 18, color: Colors.grey),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        widget.especie.habitat,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey.shade700,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),
                                Text(
                                  widget.especie.descripcion,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.55,
                                    color: AppTheme.darkSlate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Bitácora Fotográfica',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.darkSlate,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.darkSlate,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_avistamientos.length} fotos',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (_avistamientos.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: const Center(
                                child: Text(
                                  'Toca "Registrar Captura" para añadir tu primera fotografía de esta especie.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ),
                            )
                          else
                            ..._avistamientos.map(_buildTarjetaAvistamiento),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

Widget _buildTarjetaAvistamiento(Avistamiento item) {
    final tieneExif = item.camaraModelo != null ||
        item.distanciaFocal != null ||
        item.apertura != null ||
        item.velocidad != null ||
        item.iso != null;

    final bool esPortada =
        _avistamientos.isNotEmpty && _avistamientos.first.id == item.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _abrirVisor(item),
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              child: Stack(
                children: [
                  Image.file(
                    File(item.rutaFotoLocal),
                    height: 210,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  if (esPortada)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade700.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.star_rounded,
                                color: Colors.white, size: 14),
                            SizedBox(width: 4),
                            Text(
                              'PORTADA',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.zoom_in_rounded,
                              color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text(
                            'Ampliar',
                            style: TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (tieneExif)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: AppTheme.darkSlate,
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (item.camaraModelo != null)
                    _buildExifHud(Icons.camera_alt, item.camaraModelo!),
                  if (item.distanciaFocal != null)
                    _buildExifHud(Icons.straighten, item.distanciaFocal!),
                  if (item.apertura != null)
                    _buildExifHud(Icons.camera, item.apertura!),
                  if (item.velocidad != null)
                    _buildExifHud(Icons.shutter_speed, item.velocidad!),
                  if (item.iso != null) _buildExifHud(Icons.iso, item.iso!),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded,
                        size: 18, color: AppTheme.pokedexRed),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.lugar,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                    if (!esPortada)
                      IconButton(
                        tooltip: 'Usar como foto de portada',
                        icon: const Icon(Icons.star_border_rounded,
                            color: Colors.amber),
                        onPressed: () async {
                          if (item.id != null && widget.especie.id != null) {
                            await DatabaseHelper.instance
                                .establecerFotoPrincipal(
                                    item.id!, widget.especie.id!);
                            _huboCambios = true;
                            await _cargarAvistamientos();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Foto de portada actualizada'),
                                ),
                              );
                            }
                          }
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Colors.redAccent),
                      onPressed: () => _confirmarEliminar(item),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: Text(
                    'Capturada el ${item.fechaCaptura}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ),
                if (item.notas != null && item.notas!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      item.notas!,
                      style:
                          TextStyle(fontSize: 13, color: Colors.grey.shade800),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExifHud(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: const Color(0xFF69F0AE)),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}