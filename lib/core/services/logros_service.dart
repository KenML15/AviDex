import 'package:flutter/material.dart';
import '../../data/database/database_helper.dart';

class MedallaLogro {
  final String id;
  final String titulo;
  final String descripcion;
  final IconData icono;
  final Color color;
  final int progresoActual;
  final int meta;

  const MedallaLogro({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.color,
    required this.progresoActual,
    required this.meta,
  });

  bool get desbloqueada => progresoActual >= meta;

  double get porcentaje =>
      meta > 0 ? (progresoActual / meta).clamp(0.0, 1.0) : 0.0;
}

class LogrosService {
  static Future<List<MedallaLogro>> evaluarMedallas() async {
    final especies = await DatabaseHelper.instance.getAllEspecies();
    final desbloqueadas = especies.where((e) => e.desbloqueada).toList();

    final todosLosAvistamientos = [];
    for (final esp in desbloqueadas) {
      if (esp.id != null) {
        final lista =
            await DatabaseHelper.instance.getAvistamientosPorEspecie(esp.id!);
        todosLosAvistamientos.addAll(lista);
      }
    }

    // 1. Primer Avistamiento
    final int totalEspeciesCapturadas = desbloqueadas.length;

    // 2. Total de fotografías tomadas
    final int totalFotos = todosLosAvistamientos.length;

    // 3. Especies Raras o Legendarias
    final int rarasOLegendarias = desbloqueadas
        .where((e) => e.rareza == 'Rara' || e.rareza == 'Legendaria')
        .length;

    // 4. Primera Legendaria
    final int legendarias =
        desbloqueadas.where((e) => e.rareza == 'Legendaria').length;

    // 5. Especialista en Colibríes (Trochilidae)
    final int colibries = desbloqueadas
        .where((e) => e.familia.toLowerCase() == 'trochilidae')
        .length;

    // 6. Explorador con GPS
    final int conGps = todosLosAvistamientos
        .where((a) => a.latitud != null && a.longitud != null)
        .length;

    // 7. Diversidad de Familias
    final int familiasDistintas =
        desbloqueadas.map((e) => e.familia.toLowerCase()).toSet().length;

    // 8. Maestro Ornitólogo
    final int metaMaestro = especies.length >= 15 ? 15 : especies.length;

    return [
      MedallaLogro(
        id: 'primer_disparo',
        titulo: 'Primer Disparo',
        descripcion: 'Fotografía y desbloquea tu primera especie en Avidex.',
        icono: Icons.camera_alt_rounded,
        color: const Color(0xFF2E7D32),
        progresoActual: totalEspeciesCapturadas,
        meta: 1,
      ),
      MedallaLogro(
        id: 'explorador_gps',
        titulo: 'Cartógrafo de Campo',
        descripcion: 'Registra 3 fotografías con coordenadas GPS activas.',
        icono: Icons.explore_rounded,
        color: const Color(0xFF0277BD),
        progresoActual: conGps,
        meta: 3,
      ),
      MedallaLogro(
        id: 'cazador_rarezas',
        titulo: 'Ojo Clínico',
        descripcion: 'Captura 2 especies clasificadas como Rara o Legendaria.',
        icono: Icons.auto_awesome_rounded,
        color: const Color(0xFF8E24AA),
        progresoActual: rarasOLegendarias,
        meta: 2,
      ),
      MedallaLogro(
        id: 'leyenda_bosque',
        titulo: 'Leyenda del Bosque',
        descripcion: 'Logra fotografiar una especie Legendaria.',
        icono: Icons.workspace_premium_rounded,
        color: const Color(0xFFFFB300),
        progresoActual: legendarias,
        meta: 1,
      ),
      MedallaLogro(
        id: 'taxonomo',
        titulo: 'Taxónomo Naturalista',
        descripcion: 'Fotografía aves de al menos 5 familias distintas.',
        icono: Icons.account_tree_rounded,
        color: const Color(0xFF00838F),
        progresoActual: familiasDistintas,
        meta: 5,
      ),
      MedallaLogro(
        id: 'reflejos_colibri',
        titulo: 'Reflejos de Colibrí',
        descripcion: 'Captura 2 especies de la familia Trochilidae.',
        icono: Icons.bolt_rounded,
        color: const Color(0xFFD81B60),
        progresoActual: colibries,
        meta: 2,
      ),
      MedallaLogro(
        id: 'bitacora_activa',
        titulo: 'Bitácora Incansable',
        descripcion: 'Acumula 10 fotografías registradas en tu colección.',
        icono: Icons.photo_library_rounded,
        color: const Color(0xFFEF6C00),
        progresoActual: totalFotos,
        meta: 10,
      ),
      MedallaLogro(
        id: 'maestro_avidex',
        titulo: 'Maestro Avidex',
        descripcion: 'Desbloquea $metaMaestro especies distintas en el catálogo.',
        icono: Icons.emoji_events_rounded,
        color: const Color(0xFFC62828),
        progresoActual: totalEspeciesCapturadas,
        meta: metaMaestro > 0 ? metaMaestro : 1,
      ),
    ];
  }
}