import 'package:flutter/material.dart';
import '../models/especie.dart';
import '../data/database/database_helper.dart';
import '../core/theme/app_theme.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva Especie'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Selector visual de Rareza
              const Text(
                'Nivel de Rareza',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppTheme.darkSlate,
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
                    backgroundColor: Colors.white,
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
                decoration: const InputDecoration(
                  labelText: 'Número de Catálogo *',
                  hintText: 'Ej: 007',
                  prefixIcon: Icon(Icons.tag),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Ingresa un número de catálogo'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nombreComunController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nombre Común *',
                  hintText: 'Ej: Yigüirro',
                  prefixIcon: Icon(Icons.flutter_dash),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Ingresa el nombre común'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nombreCientificoController,
                decoration: const InputDecoration(
                  labelText: 'Nombre Científico *',
                  hintText: 'Ej: Turdus grayi',
                  prefixIcon: Icon(Icons.science),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Ingresa el nombre científico'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _familiaController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Familia *',
                  hintText: 'Ej: Turdidae',
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Ingresa la familia taxonómica'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _habitatController,
                decoration: const InputDecoration(
                  labelText: 'Hábitat *',
                  hintText: 'Ej: Jardines, cafetales y bordes de bosque',
                  prefixIcon: Icon(Icons.forest),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Ingresa el hábitat'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descripcionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Descripción / Rasgos clave *',
                  hintText: 'Color de plumaje, tamaño, canto característico...',
                  prefixIcon: Icon(Icons.description),
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Ingresa una breve descripción'
                    : null,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _guardando ? null : _guardarEspecie,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.pokedexRed,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.save),
                label: Text(
                  _guardando ? 'Guardando...' : 'Agregar al Catálogo',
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
}