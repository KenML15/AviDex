import 'package:flutter/material.dart';

class LocaleService {
  static final ValueNotifier<String> idiomaNotifier =
      ValueNotifier<String>('es');

  static bool get esIngles => idiomaNotifier.value == 'en';

  static void alternarIdioma() {
    idiomaNotifier.value = idiomaNotifier.value == 'es' ? 'en' : 'es';
  }

  static const Map<String, Map<String, String>> _diccionario = {
    'es': {
      'progreso_campo': 'PROGRESO DE CAMPO',
      'especies_de': 'especies',
      'buscar_hint': 'Buscar ave, nombre científico o #...',
      'todas': 'Todas',
      'capturadas': 'Capturadas',
      'pendientes': 'Pendientes',
      'nueva_especie': 'Nueva Especie',
      'sin_coincidencias': 'No hay especies que coincidan',
      'tab_avidex': 'Avidex',
      'tab_mapa': 'Mapa',
      'tab_medallero': 'Medallero',
      'tab_equipo': 'Equipo',
      'estadisticas_titulo': 'Estadísticas de Campo',
      'equipo_optica': 'Equipo y Óptica Más Usada',
      'camara_principal': 'Cámara principal',
      'distancia_focal': 'Distancia focal',
      'sensibilidad_iso': 'Sensibilidad ISO',
      'locacion_top': 'Locación top',
      'coleccion_rareza': 'Colección por Rareza',
      'avance_familia': 'Avance por Familia Taxonómica',
      'seleccionar_mapa': 'Seleccionar punto en mapa',
      'confirmar': 'Confirmar',
      'instruccion_pin': 'Toca el mapa para fijar el pin o elige una reserva arriba',
      'nombre_lugar': 'Nombre del lugar o reserva',
      'registrar_avistamiento': 'Registrar Avistamiento',
      'anadir_otra_foto': 'Añadir otra foto',
      'registro_fotografico': 'Registro Fotográfico',
      'especie_sin_capturar': 'Especie aún sin capturar',
      'exportar_zip': 'Exportar respaldo ZIP',
      'restaurar_zip': 'Restaurar desde ZIP',
      'modo_dia': 'Modo día',
      'modo_nocturno': 'Modo nocturno de campo',
    },
    'en': {
      'progreso_campo': 'FIELD PROGRESS',
      'especies_de': 'species',
      'buscar_hint': 'Search bird, scientific name or #...',
      'todas': 'All',
      'capturadas': 'Captured',
      'pendientes': 'Pending',
      'nueva_especie': 'New Species',
      'sin_coincidencias': 'No matching species found',
      'tab_avidex': 'Avidex',
      'tab_mapa': 'Map',
      'tab_medallero': 'Badges',
      'tab_equipo': 'Gear',
      'estadisticas_titulo': 'Field Statistics',
      'equipo_optica': 'Most Used Camera & Optics',
      'camara_principal': 'Primary camera',
      'distancia_focal': 'Focal length',
      'sensibilidad_iso': 'ISO sensitivity',
      'locacion_top': 'Top location',
      'coleccion_rareza': 'Collection by Rarity',
      'avance_familia': 'Progress by Taxonomic Family',
      'seleccionar_mapa': 'Pick location on map',
      'confirmar': 'Confirm',
      'instruccion_pin': 'Tap map to drop pin or choose a reserve above',
      'nombre_lugar': 'Location or reserve name',
      'registrar_avistamiento': 'Log Sighting',
      'anadir_otra_foto': 'Add another photo',
      'registro_fotografico': 'Photo Log',
      'especie_sin_capturar': 'Species not yet captured',
      'exportar_zip': 'Export ZIP backup',
      'restaurar_zip': 'Restore from ZIP',
      'modo_dia': 'Day mode',
      'modo_nocturno': 'Field night mode',
    },
  };

  static String t(String clave) {
    final lang = idiomaNotifier.value;
    return _diccionario[lang]?[clave] ?? _diccionario['es']?[clave] ?? clave;
  }

  static String traducirRareza(String rareza) {
    if (!esIngles) return rareza;
    switch (rareza) {
      case 'Legendaria':
        return 'Legendary';
      case 'Rara':
        return 'Rare';
      case 'Poco Común':
        return 'Uncommon';
      default:
        return 'Common';
    }
  }
}