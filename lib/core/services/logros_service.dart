import 'package:flutter/material.dart';
import '../../models/especie.dart';
import '../../data/database/database_helper.dart';
import 'locale_service.dart';

class RangoOrnitologo {
  final String id;
  final String nombreEs;
  final String nombreEn;
  final String descripcionEs;
  final String descripcionEn;
  final int especiesRequeridas;
  final Color color;
  final Color colorSecundario;
  final IconData icono;

  const RangoOrnitologo({
    required this.id,
    required this.nombreEs,
    required this.nombreEn,
    required this.descripcionEs,
    required this.descripcionEn,
    required this.especiesRequeridas,
    required this.color,
    required this.colorSecundario,
    required this.icono,
  });

  String get nombre => LocaleService.esIngles ? nombreEn : nombreEs;
  String get descripcion =>
      LocaleService.esIngles ? descripcionEn : descripcionEs;
}

class ResultadoRangos {
  final int capturadas;
  final int totalEspecies;
  final RangoOrnitologo rangoActual;
  final RangoOrnitologo? siguienteRango;
  final List<RangoOrnitologo> todosLosRangos;

  const ResultadoRangos({
    required this.capturadas,
    required this.totalEspecies,
    required this.rangoActual,
    required this.siguienteRango,
    required this.todosLosRangos,
  });
}

class LogrosService {
  static const List<RangoOrnitologo> rangos = [
    RangoOrnitologo(
      id: 'hierro',
      nombreEs: 'Rango Hierro',
      nombreEn: 'Iron Rank',
      descripcionEs: 'Observador principiante: registra tu primera especie.',
      descripcionEn: 'Beginner watcher: log your first bird species.',
      especiesRequeridas: 1,
      color: Color(0xFF78909C),
      colorSecundario: Color(0xFF455A64),
      icono: Icons.shield_outlined,
    ),
    RangoOrnitologo(
      id: 'bronce',
      nombreEs: 'Rango Bronce',
      nombreEn: 'Bronze Rank',
      descripcionEs: 'Explorador de senderos: captura 25 especies distintas.',
      descripcionEn: 'Trail explorer: capture 25 distinct species.',
      especiesRequeridas: 25,
      color: Color(0xFFCD7F32),
      colorSecundario: Color(0xFF8D5524),
      icono: Icons.shield_rounded,
    ),
    RangoOrnitologo(
      id: 'plata',
      nombreEs: 'Rango Plata',
      nombreEn: 'Silver Rank',
      descripcionEs: 'Rastreador de bosque: captura 75 especies distintas.',
      descripcionEn: 'Forest tracker: capture 75 distinct species.',
      especiesRequeridas: 75,
      color: Color(0xFFB0BEC5),
      colorSecundario: Color(0xFF607D8B),
      icono: Icons.workspace_premium_outlined,
    ),
    RangoOrnitologo(
      id: 'oro',
      nombreEs: 'Rango Oro',
      nombreEn: 'Gold Rank',
      descripcionEs: 'Fotógrafo de campo: captura 150 especies distintas.',
      descripcionEn: 'Field photographer: capture 150 distinct species.',
      especiesRequeridas: 150,
      color: Color(0xFFFFB300),
      colorSecundario: Color(0xFFFF6F00),
      icono: Icons.workspace_premium_rounded,
    ),
    RangoOrnitologo(
      id: 'platino',
      nombreEs: 'Rango Platino',
      nombreEn: 'Platinum Rank',
      descripcionEs: 'Especialista aviar: captura 300 especies distintas.',
      descripcionEn: 'Avian specialist: capture 300 distinct species.',
      especiesRequeridas: 300,
      color: Color(0xFF26C6DA),
      colorSecundario: Color(0xFF00838F),
      icono: Icons.military_tech_rounded,
    ),
    RangoOrnitologo(
      id: 'diamante',
      nombreEs: 'Rango Diamante',
      nombreEn: 'Diamond Rank',
      descripcionEs: 'Naturalista de élite: captura 500 especies distintas.',
      descripcionEn: 'Elite naturalist: capture 500 distinct species.',
      especiesRequeridas: 500,
      color: Color(0xFF42A5F5),
      colorSecundario: Color(0xFF1565C0),
      icono: Icons.diamond_rounded,
    ),
    RangoOrnitologo(
      id: 'maestro',
      nombreEs: 'Maestro Ornitólogo',
      nombreEn: 'Master Ornithologist',
      descripcionEs: 'Leyenda de Costa Rica: captura 750 o más especies.',
      descripcionEn: 'Costa Rica legend: capture 750 or more species.',
      especiesRequeridas: 750,
      color: Color(0xFFAB47BC),
      colorSecundario: Color(0xFF6A1B9A),
      icono: Icons.emoji_events_rounded,
    ),
  ];

  static Future<ResultadoRangos> evaluarProgreso() async {
    final List<Especie> especies = await DatabaseHelper.instance.getAllEspecies();
    final int capturadas = especies.where((e) => e.desbloqueada).length;

    RangoOrnitologo actual = rangos.first;
    RangoOrnitologo? siguiente;

    for (int i = 0; i < rangos.length; i++) {
      if (capturadas >= rangos[i].especiesRequeridas) {
        actual = rangos[i];
        siguiente = (i + 1 < rangos.length) ? rangos[i + 1] : null;
      } else {
        if (capturadas < rangos.first.especiesRequeridas) {
          actual = rangos.first;
          siguiente = rangos.first;
        }
        break;
      }
    }

    return ResultadoRangos(
      capturadas: capturadas,
      totalEspecies: especies.length,
      rangoActual: actual,
      siguienteRango: siguiente,
      todosLosRangos: rangos,
    );
  }
}