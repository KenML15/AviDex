import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/especie.dart';
import '../models/avistamiento.dart';
import '../data/database/database_helper.dart';
import '../core/services/foto_service.dart';
import '../core/theme/app_theme.dart';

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

  File? _imagenSeleccionada;
  DatosExifExtraidos? _datosExif;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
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
      if (exif.fechaOriginal != null && exif.fechaOriginal!.isNotEmpty) {
        _fechaController.text = exif.fechaOriginal!;
      }
    });
  }

  Future<void> _guardarAvistamiento() async {
    if (_imagenSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona o toma una fotografía primero.')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);

    try {
      final rutaPermanente =
          await FotoService.guardarFotoPermanente(_imagenSeleccionada!);

      final nuevoAvistamiento = Avistamiento(
        especieId: widget.especie.id!,
        rutaFotoLocal: rutaPermanente,
        fechaCaptura: _fechaController.text.trim(),
        lugar: _lugarController.text.trim(),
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
        Navigator.pop(context, true); // Retorna true para refrescar pantallas
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Registrar ${widget.especie.nombreComun}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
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
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade400),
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
                            Icon(Icons.add_a_photo,
                                size: 48, color: Colors.grey.shade600),
                            const SizedBox(height: 8),
                            Text(
                              'Toca para elegir una foto de la galería',
                              style: TextStyle(color: Colors.grey.shade700),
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
                      onPressed: () => _seleccionarImagen(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Galería'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _seleccionarImagen(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Cámara'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Tarjeta de metadatos EXIF detectados automáticamente
              if (_datosExif != null && _tieneAlgunDatoExif(_datosExif!))
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.forestGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppTheme.forestGreen.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.camera,
                              size: 18, color: AppTheme.forestGreen),
                          SizedBox(width: 6),
                          Text(
                            'Datos EXIF detectados',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.forestGreen,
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
                            _buildExifChip(_datosExif!.camaraModelo!),
                          if (_datosExif!.distanciaFocal != null)
                            _buildExifChip(_datosExif!.distanciaFocal!),
                          if (_datosExif!.apertura != null)
                            _buildExifChip(_datosExif!.apertura!),
                          if (_datosExif!.velocidad != null)
                            _buildExifChip(_datosExif!.velocidad!),
                          if (_datosExif!.iso != null)
                            _buildExifChip(_datosExif!.iso!),
                        ],
                      ),
                    ],
                  ),
                ),

              // Campos del avistamiento
              TextFormField(
                controller: _lugarController,
                decoration: const InputDecoration(
                  labelText: 'Lugar del avistamiento *',
                  hintText: 'Ej: Parque Nacional Tapantí, Cartago',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Ingresa el lugar del avistamiento'
                    : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _fechaController,
                decoration: const InputDecoration(
                  labelText: 'Fecha de captura *',
                  prefixIcon: Icon(Icons.calendar_today),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Ingresa la fecha'
                    : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _notasController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notas de campo (opcional)',
                  hintText: 'Comportamiento, altitud, clima, lente utilizado...',
                  prefixIcon: Icon(Icons.notes),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: _guardando ? null : _guardarAvistamiento,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.forestGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.check_circle),
                label: Text(
                  _guardando
                      ? 'Guardando...'
                      : 'Guardar y Desbloquear en Avidex',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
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

  Widget _buildExifChip(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texto,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}