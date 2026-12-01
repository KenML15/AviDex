import 'package:flutter/material.dart';

class Especie {
  final int? id;
  final String numeroCatalogo;
  final String nombreComun;
  final String nombreCientifico;
  final String familia;
  final String habitat;
  final String descripcion;
  final String imagenGuiaAsset;
  final bool desbloqueada;
  final String rareza; // 'Común', 'Poco Común', 'Rara', 'Legendaria'

  Especie({
    this.id,
    required this.numeroCatalogo,
    required this.nombreComun,
    required this.nombreCientifico,
    required this.familia,
    required this.habitat,
    required this.descripcion,
    required this.imagenGuiaAsset,
    this.desbloqueada = false,
    this.rareza = 'Común',
  });

  Especie copyWith({
    int? id,
    String? numeroCatalogo,
    String? nombreComun,
    String? nombreCientifico,
    String? familia,
    String? habitat,
    String? descripcion,
    String? imagenGuiaAsset,
    bool? desbloqueada,
    String? rareza,
  }) {
    return Especie(
      id: id ?? this.id,
      numeroCatalogo: numeroCatalogo ?? this.numeroCatalogo,
      nombreComun: nombreComun ?? this.nombreComun,
      nombreCientifico: nombreCientifico ?? this.nombreCientifico,
      familia: familia ?? this.familia,
      habitat: habitat ?? this.habitat,
      descripcion: descripcion ?? this.descripcion,
      imagenGuiaAsset: imagenGuiaAsset ?? this.imagenGuiaAsset,
      desbloqueada: desbloqueada ?? this.desbloqueada,
      rareza: rareza ?? this.rareza,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'numero_catalogo': numeroCatalogo,
      'nombre_comun': nombreComun,
      'nombre_cientifico': nombreCientifico,
      'familia': familia,
      'habitat': habitat,
      'descripcion': descripcion,
      'imagen_guia_asset': imagenGuiaAsset,
      'desbloqueada': desbloqueada ? 1 : 0,
      'rareza': rareza,
    };
  }

  factory Especie.fromMap(Map<String, dynamic> map) {
    return Especie(
      id: map['id'],
      numeroCatalogo: map['numero_catalogo'],
      nombreComun: map['nombre_comun'],
      nombreCientifico: map['nombre_cientifico'],
      familia: map['familia'],
      habitat: map['habitat'],
      descripcion: map['descripcion'],
      imagenGuiaAsset: map['imagen_guia_asset'],
      desbloqueada: map['desbloqueada'] == 1,
      rareza: map['rareza'] ?? 'Común',
    );
  }

  static Color colorPorRareza(String rareza) {
    switch (rareza) {
      case 'Legendaria':
        return const Color(0xFFFFB300); // Dorado
      case 'Rara':
        return const Color(0xFF8E24AA); // Morado
      case 'Poco Común':
        return const Color(0xFF1E88E5); // Azul
      default:
        return const Color(0xFF2E7D32); // Verde Común
    }
  }

  static int estrellasPorRareza(String rareza) {
    switch (rareza) {
      case 'Legendaria':
        return 4;
      case 'Rara':
        return 3;
      case 'Poco Común':
        return 2;
      default:
        return 1;
    }
  }
}