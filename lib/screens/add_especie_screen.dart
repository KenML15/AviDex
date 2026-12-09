import 'package:flutter/material.dart';
import '../models/especie.dart';
import '../data/database/database_helper.dart';
import '../core/theme/app_theme.dart';
import '../core/services/locale_service.dart';

class AddEspecieScreen extends StatefulWidget {
  final int totalActual;

  const AddEspecieScreen({super.key, required this.totalActual});

  @override
  State<AddEspecieScreen> createState() => _AddEspecieScreenState();
}

class _AddEspecieScreenState extends State<AddEspecieScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _numeroController;
  final _nombreComunController = TextEditingController();
  final _nombreCientificoController = TextEditingController();
  final _familiaController = TextEditingController();
  final _habitatController = TextEditingController();
  final _descripcionController = TextEditingController();

  String _rarezaSeleccionada = 'Común';
  final List<String> _nivelesRareza = [
    'Común',
    'Poco Común',
    'Rara',
    'Legendaria',
  ];

  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final siguienteNumero = (widget.totalActual + 1).toString().padLeft(3, '0');
    _numeroController = TextEditingController(text: siguienteNumero);
  }

  @override
  void dispose() {
    _numeroController.dispose();
    _nombreComunController.dispose();
    _nombreCientificoController.dispose();
    _familiaController.dispose();
    _habitatController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _guardarEspecie() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);

    try {
      final nuevaEspecie = Especie(
        numeroCatalogo: _numeroController.text.trim(),
        nombreComun: _nombreComunController.text.trim(),
        nombreCientifico: _nombreCientificoController.text.trim(),
        familia: _familiaController.text.trim(),
        habitat: _habitatController.text.trim(),
        descripcion: _descripcionController.text.trim(),
        imagenGuiaAsset: 'assets/images/default_bird.png',
        desbloqueada: false,
        rareza: _rarezaSeleccionada,
      );

      await DatabaseHelper.instance.insertEspecie(nuevaEspecie);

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
    final accentColor = esOscuro ? AppTheme.emeraldAccent : AppTheme.pokedexRed;

    return Scaffold(
      appBar: AppBar(
        title: Text(esIngles ? 'New Species' : 'Nueva Especie'),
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
                Text(
                  esIngles ? 'Rarity Tier' : 'Nivel de Rareza',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppTheme.primaryText(context),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _nivelesRareza.map((nivel) {
                    final seleccionado = _rarezaSeleccionada == nivel;
                    final color = Especie.colorPorRareza(nivel);
                    final estrellas = Especie.estrellasPorRareza(nivel);

                    return ChoiceChip(
                      selected: seleccionado,
                      selectedColor: color,
                      backgroundColor: AppTheme.cardColor(context),
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            nivel,
                            style: TextStyle(
                              color: seleccionado ? Colors.white : color,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 4),
                          ...List.generate(
                            estrellas,
                            (_) => Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: seleccionado ? Colors.white : color,
                            ),
                          ),
                        ],
                      ),
                      onSelected: (_) {
                        setState(() => _rarezaSeleccionada = nivel);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _numeroController,
                  style: TextStyle(color: AppTheme.primaryText(context)),
                  decoration: InputDecoration(
                    labelText: esIngles
                        ? 'Catalog Number *'
                        : 'Número de Catálogo *',
                    hintText: 'Ej: 007',
                    prefixIcon: const Icon(Icons.tag),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? (esIngles
                          ? 'Enter a catalog number'
                          : 'Ingresa un número de catálogo')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nombreComunController,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(color: AppTheme.primaryText(context)),
                  decoration: InputDecoration(
                    labelText: esIngles ? 'Common Name *' : 'Nombre Común *',
                    hintText: 'Ej: Yigüirro',
                    prefixIcon: const Icon(Icons.flutter_dash),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? (esIngles
                          ? 'Enter the common name'
                          : 'Ingresa el nombre común')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nombreCientificoController,
                  style: TextStyle(color: AppTheme.primaryText(context)),
                  decoration: InputDecoration(
                    labelText:
                        esIngles ? 'Scientific Name *' : 'Nombre Científico *',
                    hintText: 'Ej: Turdus grayi',
                    prefixIcon: const Icon(Icons.science),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? (esIngles
                          ? 'Enter the scientific name'
                          : 'Ingresa el nombre científico')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _familiaController,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(color: AppTheme.primaryText(context)),
                  decoration: InputDecoration(
                    labelText: esIngles ? 'Family *' : 'Familia *',
                    hintText: 'Ej: Turdidae',
                    prefixIcon: const Icon(Icons.category),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? (esIngles
                          ? 'Enter the taxonomic family'
                          : 'Ingresa la familia taxonómica')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _habitatController,
                  style: TextStyle(color: AppTheme.primaryText(context)),
                  decoration: InputDecoration(
                    labelText: esIngles ? 'Habitat *' : 'Hábitat *',
                    hintText: 'Ej: Jardines, cafetales y bordes de bosque',
                    prefixIcon: const Icon(Icons.forest),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? (esIngles
                          ? 'Enter the habitat'
                          : 'Ingresa el hábitat')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descripcionController,
                  maxLines: 3,
                  style: TextStyle(color: AppTheme.primaryText(context)),
                  decoration: InputDecoration(
                    labelText: esIngles
                        ? 'Description / Key traits *'
                        : 'Descripción / Rasgos clave *',
                    hintText:
                        'Color de plumaje, tamaño, canto característico...',
                    prefixIcon: const Icon(Icons.description),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? (esIngles
                          ? 'Enter a brief description'
                          : 'Ingresa una breve descripción')
                      : null,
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
            onPressed: _guardando ? null : _guardarEspecie,
            style: ElevatedButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor:
                  esOscuro ? const Color(0xFF0B0F12) : Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.save),
            label: Text(
              _guardando
                  ? (esIngles ? 'Saving...' : 'Guardando...')
                  : (esIngles ? 'Add to Catalog' : 'Agregar al Catálogo'),
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}