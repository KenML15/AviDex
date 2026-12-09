import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../models/especie.dart';
import '../models/avistamiento.dart';
import '../data/database/database_helper.dart';
import '../core/services/foto_service.dart';
import '../core/services/locale_service.dart';
import '../core/services/bird_classifier_service.dart';
import '../core/theme/app_theme.dart';
import '../widgets/map_picker_dialog.dart';
import '../widgets/sugerencias_ia_card.dart';

class AddFotoScreen extends StatefulWidget {
  final Especie especie;

  const AddFotoScreen({super.key, required this.especie});

  @override
  State<AddFotoScreen> createState() => _AddFotoScreenState();
}

class _AddFotoScreenState extends State<AddFotoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _lugarController = TextEditingController();
  final _fechaController = TextEditingController();
  final _notasController = TextEditingController();

  late Especie _especieActual;
  File? _imagenSeleccionada;
  DatosExifExtraidos? _datosExif;
  ResultadoClasificacion? _resultadoIa;
  bool _analizandoIa = false;
  double? _latitud;
  double? _longitud;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _especieActual = widget.especie;
    final hoy = DateTime.now();
    _fechaController.text =
        '${hoy.year}-${hoy.month.toString().padLeft(2, '0')}-${hoy.day.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _lugarController.dispose();
    _fechaController.dispose();
    _notasController.dispose();
    super.dispose();
  }

  Future<void> _seleccionarImagen(ImageSource origen) async {
    final picker = ImagePicker();
    final XFile? archivo = await picker.pickImage(
      source: origen,
      imageQuality: 90,
    );

    if (archivo == null) return;

    final file = File(archivo.path);
    final exif = await FotoService.extraerExif(file);

    setState(() {
      _imagenSeleccionada = file;
      _datosExif = exif;
      _analizandoIa = true;
      _resultadoIa = null;
      if (exif.fechaOriginal != null && exif.fechaOriginal!.isNotEmpty) {
        _fechaController.text = exif.fechaOriginal!;
      }
    });

    try {
      final resultado = await BirdClassifierService.clasificarTop3(
        file,
        especieBase: _especieActual,
      );
      if (mounted) {
        setState(() {
          _resultadoIa = resultado;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _analizandoIa = false;
        });
      }
    }
  }

  Future<void> _abrirSelectorMapa() async {
    final res = await MapPickerDialog.seleccionarUbicacion(
      context,
      ubicacionInicial: (_latitud != null && _longitud != null)
          ? LatLng(_latitud!, _longitud!)
          : null,
      nombreInicial: _lugarController.text,
    );

    if (res != null) {
      setState(() {
        _lugarController.text = res.nombre;
        _latitud = res.latitud;
        _longitud = res.longitud;
      });
    }
  }

  Future<void> _guardarAvistamiento() async {
    if (_imagenSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            LocaleService.esIngles
                ? 'Select or take a photo first.'
                : 'Selecciona o toma una fotografía primero.',
          ),
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);

    try {
      final rutaPermanente =
          await FotoService.guardarFotoPermanente(_imagenSeleccionada!);

      final nuevoAvistamiento = Avistamiento(
        especieId: _especieActual.id!,
        rutaFotoLocal: rutaPermanente,
        fechaCaptura: _fechaController.text.trim(),
        lugar: _lugarController.text.trim(),
        latitud: _latitud,
        longitud: _longitud,
        camaraModelo: _datosExif?.camaraModelo,
        apertura: _datosExif?.apertura,
        velocidad: _datosExif?.velocidad,
        iso: _datosExif?.iso,
        distanciaFocal: _datosExif?.distanciaFocal,
        notas: _notasController.text.trim().isEmpty
            ? null
            : _notasController.text.trim(),
      );

      await DatabaseHelper.instance.registrarAvistamiento(nuevoAvistamiento);

      if (mounted) {
        Navigator.pop(context, true);
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esOscuro = AppTheme.isDark(context);
    final esIngles = LocaleService.esIngles;
    final accentColor =
        esOscuro ? AppTheme.emeraldAccent : AppTheme.forestGreen;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          esIngles
              ? 'Log ${_especieActual.nombreComun}'
              : 'Registrar ${_especieActual.nombreComun}',
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Vista previa de la foto
                GestureDetector(
                  onTap: () => _seleccionarImagen(ImageSource.gallery),
                  child: Container(
                    height: 230,
                    decoration: BoxDecoration(
                      color: AppTheme.elevatedColor(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: esOscuro ? Colors.white12 : Colors.grey.shade400,
                      ),
                    ),
                    child: _imagenSeleccionada != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.file(
                              _imagenSeleccionada!,
                              fit: BoxFit.cover,
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_a_photo,
                                size: 48,
                                color: AppTheme.secondaryText(context),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                esIngles
                                    ? 'Tap to pick a photo from gallery'
                                    : 'Toca para elegir una foto de la galería',
                                style: TextStyle(
                                  color: AppTheme.secondaryText(context),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 12),

                // Botones Galería / Cámara
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _seleccionarImagen(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: Text(esIngles ? 'Gallery' : 'Galería'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _seleccionarImagen(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt),
                        label: Text(esIngles ? 'Camera' : 'Cámara'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Sugerencias de Identificación IA (Top 3)
                SugerenciasIaCard(
                  analizando: _analizandoIa,
                  fotoSeleccionada: _imagenSeleccionada != null,
                  resultado: _resultadoIa,
                  especieSeleccionada: _especieActual,
                  onSeleccionarEspecie: (nuevaEspecie) {
                    setState(() => _especieActual = nuevaEspecie);
                  },
                ),

                // Tarjeta de metadatos EXIF detectados automáticamente
                if (_datosExif != null && _tieneAlgunDatoExif(_datosExif!))
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.camera, size: 18, color: accentColor),
                            const SizedBox(width: 6),
                            Text(
                              esIngles
                                  ? 'EXIF metadata detected'
                                  : 'Datos EXIF detectados',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: accentColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (_datosExif!.camaraModelo != null)
                              _buildExifChip(
                                  context, _datosExif!.camaraModelo!),
                            if (_datosExif!.distanciaFocal != null)
                              _buildExifChip(
                                  context, _datosExif!.distanciaFocal!),
                            if (_datosExif!.apertura != null)
                              _buildExifChip(context, _datosExif!.apertura!),
                            if (_datosExif!.velocidad != null)
                              _buildExifChip(context, _datosExif!.velocidad!),
                            if (_datosExif!.iso != null)
                              _buildExifChip(context, _datosExif!.iso!),
                          ],
                        ),
                      ],
                    ),
                  ),

                // Lugar del avistamiento
                TextFormField(
                  controller: _lugarController,
                  style: TextStyle(color: AppTheme.primaryText(context)),
                  decoration: InputDecoration(
                    labelText: esIngles
                        ? 'Sighting location *'
                        : 'Lugar del avistamiento *',
                    hintText: 'Ej: Parque Nacional Tapantí, Cartago',
                    prefixIcon: const Icon(Icons.location_on),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? (esIngles
                          ? 'Enter the sighting location'
                          : 'Ingresa el lugar del avistamiento')
                      : null,
                ),
                const SizedBox(height: 8),

                // Botón para fijar pin exacto en el mapa
                OutlinedButton.icon(
                  onPressed: _abrirSelectorMapa,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    side: BorderSide(
                      color: _latitud != null
                          ? accentColor
                          : (esOscuro ? Colors.white24 : Colors.grey.shade400),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: Icon(
                    _latitud != null
                        ? Icons.check_circle_rounded
                        : Icons.pin_drop_rounded,
                    color: _latitud != null ? accentColor : AppTheme.pokedexRed,
                  ),
                  label: Text(
                    _latitud != null
                        ? (esIngles
                            ? 'Map pin set (${_latitud!.toStringAsFixed(4)}, ${_longitud!.toStringAsFixed(4)})'
                            : 'Pin fijado en mapa (${_latitud!.toStringAsFixed(4)}, ${_longitud!.toStringAsFixed(4)})')
                        : (esIngles
                            ? 'Drop exact pin on map'
                            : 'Marcar punto exacto en el mapa'),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _latitud != null
                          ? accentColor
                          : AppTheme.primaryText(context),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Fecha
                TextFormField(
                  controller: _fechaController,
                  style: TextStyle(color: AppTheme.primaryText(context)),
                  decoration: InputDecoration(
                    labelText:
                        esIngles ? 'Capture date *' : 'Fecha de captura *',
                    prefixIcon: const Icon(Icons.calendar_today),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? (esIngles ? 'Enter the date' : 'Ingresa la fecha')
                      : null,
                ),
                const SizedBox(height: 12),

                // Notas de campo
                TextFormField(
                  controller: _notasController,
                  maxLines: 3,
                  style: TextStyle(color: AppTheme.primaryText(context)),
                  decoration: InputDecoration(
                    labelText: esIngles
                        ? 'Field notes (optional)'
                        : 'Notas de campo (opcional)',
                    hintText: esIngles
                        ? 'Behavior, elevation, weather, lens used...'
                        : 'Comportamiento, altitud, clima, lente utilizado...',
                    prefixIcon: const Icon(Icons.notes),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            border: Border(
              top: BorderSide(
                color: esOscuro ? Colors.white10 : Colors.black12,
                width: 0.8,
              ),
            ),
          ),
          child: ElevatedButton.icon(
            onPressed: _guardando ? null : _guardarAvistamiento,
            style: ElevatedButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor:
                  esOscuro ? const Color(0xFF0B0F12) : Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.check_circle),
            label: Text(
              _guardando
                  ? (esIngles ? 'Saving...' : 'Guardando...')
                  : (esIngles
                      ? 'Save & Unlock in Avidex'
                      : 'Guardar y Desbloquear en Avidex'),
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }

  bool _tieneAlgunDatoExif(DatosExifExtraidos exif) {
    return exif.camaraModelo != null ||
        exif.apertura != null ||
        exif.velocidad != null ||
        exif.iso != null ||
        exif.distanciaFocal != null;
  }

  Widget _buildExifChip(BuildContext context, String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppTheme.primaryText(context),
        ),
      ),
    );
  }
}