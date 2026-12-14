import 'dart:io';
import 'package:flutter/material.dart';
import '../models/especie.dart';
import '../models/avistamiento.dart';
import '../data/database/database_helper.dart';
import '../core/services/bird_classifier_service.dart';
import '../core/theme/app_theme.dart';
import '../widgets/desbloqueo_dialog.dart';
import 'add_foto_screen.dart';
import 'foto_viewer_screen.dart';

class EspecieDetailScreen extends StatefulWidget {
  final Especie especie;

  const EspecieDetailScreen({super.key, required this.especie});

  @override
  State<EspecieDetailScreen> createState() => _EspecieDetailScreenState();
}

class _EspecieDetailScreenState extends State<EspecieDetailScreen> {
  List<Avistamiento> _avistamientos = [];
  bool _cargando = true;
  bool _huboCambios = false;
  bool? _soportaIa;
  late String _rarezaActual;

  @override
  void initState() {
    super.initState();
    _rarezaActual = widget.especie.rareza;
    _cargarAvistamientos();
    _verificarSoporteIa();
  }

  Future<void> _verificarSoporteIa() async {
    final soporta = await BirdClassifierService.soportaEspecie(
      widget.especie.nombreCientifico,
    );
    if (mounted) {
      setState(() => _soportaIa = soporta);
    }
  }

  Future<void> _cargarAvistamientos() async {
    if (widget.especie.id == null) return;
    final lista = await DatabaseHelper.instance
        .getAvistamientosPorEspecie(widget.especie.id!);
    if (!mounted) return;
    setState(() {
      _avistamientos = lista;
      _cargando = false;
    });
  }

  Future<void> _cambiarRareza(String nuevaRareza) async {
    if (widget.especie.id == null || nuevaRareza == _rarezaActual) return;
    await DatabaseHelper.instance
        .actualizarRarezaEspecie(widget.especie.id!, nuevaRareza);
    setState(() {
      _rarezaActual = nuevaRareza;
      _huboCambios = true;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Rareza actualizada a $nuevaRareza')),
      );
    }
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
    final archivo = File(item.rutaFotoLocal);
    if (item.rutaFotoLocal.isEmpty || !archivo.existsSync()) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FotoViewerScreen(
          avistamiento: item,
          especie: widget.especie.copyWith(rareza: _rarezaActual),
        ),
      ),
    );
  }

  Future<void> _confirmarEliminar(Avistamiento item) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar captura'),
        content: const Text(
            '¿Seguro que deseas borrar este registro de tu colección?'),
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

    if (confirmar == true && item.id != null && widget.especie.id != null) {
      await DatabaseHelper.instance
          .eliminarAvistamiento(item.id!, widget.especie.id!);
      if (item.rutaFotoLocal.isNotEmpty) {
        final archivo = File(item.rutaFotoLocal);
        if (await archivo.exists()) {
          await archivo.delete();
        }
      }
      _huboCambios = true;
      _cargarAvistamientos();
    }
  }

  @override
  Widget build(BuildContext context) {
    final esOscuro = AppTheme.isDark(context);
    final bool desbloqueada = _avistamientos.isNotEmpty;
    final Color colorRareza = Especie.colorPorRareza(_rarezaActual);
    final int estrellas = Especie.estrellasPorRareza(_rarezaActual);

    final habitatRaw = widget.especie.habitat.trim();
    final bool sinHabitat =
        habitatRaw.isEmpty || habitatRaw.toLowerCase() == 'costa rica';
    final habitatTexto = sinHabitat
        ? 'Hábitat no registrado en el catálogo v1.0'
        : habitatRaw;

    final descripcionRaw = widget.especie.descripcion.trim();
    final bool sinDescripcion = descripcionRaw.isEmpty;
    final descripcionTexto = sinDescripcion
        ? 'Descripción detallada no disponible para esta especie en el catálogo actual.'
        : descripcionRaw;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.pop(context, _huboCambios);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('#${widget.especie.numeroCatalogo}'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.pop(context, _huboCambios),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _irAAgregarFoto,
          backgroundColor:
              esOscuro ? AppTheme.emeraldAccent : AppTheme.pokedexRed,
          foregroundColor: esOscuro ? const Color(0xFF0B0F12) : Colors.white,
          icon: const Icon(Icons.add_a_photo_rounded),
          label: Text(
            desbloqueada ? 'Añadir otra foto' : 'Registrar Avistamiento',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: _cargando
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tarjeta Principal de Ficha Taxonómica
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor(context),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: colorRareza.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: esOscuro ? 0.25 : 0.05),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: colorRareza.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _rarezaActual.toUpperCase(),
                                      style: TextStyle(
                                        color: colorRareza,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    ...List.generate(
                                      estrellas,
                                      (_) => Icon(
                                        Icons.star_rounded,
                                        size: 14,
                                        color: colorRareza,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              DropdownButton<String>(
                                value: _rarezaActual,
                                underline: const SizedBox.shrink(),
                                dropdownColor: AppTheme.cardColor(context),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primaryText(context),
                                ),
                                items: const [
                                  'Común',
                                  'Poco Común',
                                  'Rara',
                                  'Legendaria',
                                ]
                                    .map(
                                      (r) => DropdownMenuItem(
                                        value: r,
                                        child: Text(r),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) _cambiarRareza(val);
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.especie.nombreComun,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primaryText(context),
                            ),
                          ),
                          Text(
                            widget.especie.nombreCientifico,
                            style: TextStyle(
                              fontSize: 15,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w600,
                              color: esOscuro
                                  ? AppTheme.emeraldAccent
                                  : AppTheme.forestGreen,
                            ),
                          ),
                          if (_soportaIa != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.elevatedColor(context),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _soportaIa!
                                        ? Icons.auto_awesome_rounded
                                        : Icons.edit_note_rounded,
                                    size: 14,
                                    color: _soportaIa!
                                        ? (esOscuro
                                            ? AppTheme.emeraldAccent
                                            : AppTheme.forestGreen)
                                        : AppTheme.secondaryText(context),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _soportaIa!
                                        ? 'Reconocimiento visual IA activo'
                                        : 'Registro manual (fuera del modelo visual)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.secondaryText(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Divider(
                            color: esOscuro
                                ? Colors.white10
                                : Colors.grey.shade200,
                          ),
                          const SizedBox(height: 10),
                          _buildInfoRow(
                            context,
                            Icons.category_rounded,
                            'Familia',
                            widget.especie.familia,
                          ),
                          const SizedBox(height: 8),
                          _buildInfoRow(
                            context,
                            Icons.forest_rounded,
                            'Hábitat',
                            habitatTexto,
                            esDatoFaltante: sinHabitat,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            descripcionTexto,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              fontStyle: sinDescripcion
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                              color: AppTheme.secondaryText(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    Text(
                      'Registro Fotográfico (${_avistamientos.length})',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryText(context),
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_avistamientos.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: AppTheme.cardColor(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: esOscuro
                                ? Colors.white10
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.photo_camera_back_rounded,
                              size: 46,
                              color: AppTheme.secondaryText(context),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Especie aún sin capturar',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: AppTheme.primaryText(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Toca el botón inferior para registrar tu primera fotografía y desbloquear esta ficha.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.secondaryText(context),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._avistamientos.map(_buildTarjetaAvistamiento),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value, {
    bool esDatoFaltante = false,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: AppTheme.isDark(context)
              ? AppTheme.emeraldAccent
              : AppTheme.forestGreen,
        ),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: AppTheme.primaryText(context),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontStyle: esDatoFaltante ? FontStyle.italic : FontStyle.normal,
              color: AppTheme.secondaryText(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExifHud(IconData icon, String texto) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: const Color(0xFF69F0AE)),
        const SizedBox(width: 4),
        Text(
          texto,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildTarjetaAvistamiento(Avistamiento item) {
    final esOscuro = AppTheme.isDark(context);
    final tieneExif = item.camaraModelo != null ||
        item.distanciaFocal != null ||
        item.apertura != null ||
        item.velocidad != null ||
        item.iso != null;

    final bool esPortada =
        _avistamientos.isNotEmpty && _avistamientos.first.id == item.id;

    final archivoFoto = File(item.rutaFotoLocal);
    final tieneFoto =
        item.rutaFotoLocal.isNotEmpty && archivoFoto.existsSync();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(20),
        border: esOscuro ? Border.all(color: Colors.white10) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: esOscuro ? 0.25 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: tieneFoto ? () => _abrirVisor(item) : null,
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              child: Stack(
                children: [
                  if (tieneFoto)
                    Image.file(
                      archivoFoto,
                      height: 210,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  else
                    Container(
                      height: 155,
                      width: double.infinity,
                      color: AppTheme.elevatedColor(context),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.image_not_supported_outlined,
                            size: 36,
                            color: AppTheme.secondaryText(context),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Registro restaurado sin fotografía',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.secondaryText(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (esPortada && tieneFoto)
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
                  if (tieneFoto)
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
                              style:
                                  TextStyle(color: Colors.white, fontSize: 11),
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
              color: esOscuro ? const Color(0xFF0F1418) : AppTheme.darkSlate,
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
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppTheme.primaryText(context),
                        ),
                      ),
                    ),
                    if (!esPortada && tieneFoto)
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
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.secondaryText(context),
                    ),
                  ),
                ),
                if (item.notas != null && item.notas!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.elevatedColor(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      item.notas!,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.primaryText(context),
                      ),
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
}