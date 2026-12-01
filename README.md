@'
# Avidex 

Aplicación móvil multiplataforma desarrollada en **Flutter** diseñada como una guía de campo interactiva estilo *Pokédex* para fotógrafos de naturaleza y observadores de aves en Costa Rica. Permite catalogar especies offline, extraer metadatos fotográficos (EXIF), georreferenciar avistamientos en mapas y gamificar la colección mediante niveles de rareza y un medallero de logros.

---

## Características Principales

* **Catálogo Interactivo Offline (SQLite v4):** Carga inicial desde JSON (`assets/data/aves_costa_rica.json`) con búsqueda instantánea por nombre común, nombre científico o número de catálogo, además de filtros por estado (capturadas/pendientes) y nivel de rareza.
* **Sistema de Rareza Coleccionable:** Clasificación visual en 4 niveles (**Común**, **Poco Común**, **Rara** y **Legendaria**) con bordes, degradados y estrellas dinámicas que pueden ajustarse desde la ficha de cada especie.
* **Extracción Automática de Metadatos EXIF:** Lectura de cámara, distancia focal (`mm`), apertura (`f/`), velocidad de obturación, ISO y fecha de captura directamente desde las fotografías importadas o tomadas en campo.
* **Mapa Georreferenciado (OpenStreetMap):** Visualización de todos los avistamientos con coordenadas GPS sobre mapas interactivos mediante `flutter_map` y `latlong2`.
* **Medallero de Campo (Gamificación):** Sistema dinámico de 8 insignias desbloqueables según el progreso real en SQLite (diversidad taxonómica, capturas con GPS, especies legendarias, familias específicas, entre otras).
* **Respaldo Portátil en ZIP:** Exportación completa de la colección (fotografías originales, respaldo estructurado en JSON y tabla compatible con Excel en CSV) lista para compartir o guardar en la nube.

---

## Arquitectura del Proyecto

```text
lib/
├── core/
│   ├── services/
│   │   ├── backup_service.dart    # Empaquetado ZIP (JSON + CSV + fotos) y Share API
│   │   ├── foto_service.dart      # Captura/galería, almacenamiento local y lectura EXIF
│   │   └── logros_service.dart    # Evaluación dinámica de medallas y progreso
│   └── theme/
│       └── app_theme.dart         # Paleta visual, tipografía y estilos Material 3
├── data/
│   ├── database/
│   │   └── database_helper.dart   # Persistencia SQLite, transacciones y migraciones
│   └── seed/
│       └── aves_iniciales.dart    # Datos semilla de respaldo
├── models/
│   ├── avistamiento.dart          # Modelo de captura fotográfica, EXIF y coordenadas GPS
│   └── especie.dart               # Modelo taxonómico y utilidades de rareza
├── screens/
│   ├── add_especie_screen.dart    # Registro manual de nuevas especies
│   ├── add_foto_screen.dart       # Registro de avistamientos con EXIF y GPS
│   ├── especie_detail_screen.dart # Ficha expandible, visor EXIF HUD y selector de rareza
│   ├── foto_viewer_screen.dart    # Visor interactivo con zoom
│   ├── home_screen.dart           # Pantalla principal estilo Pokédex con filtros
│   ├── mapa_screen.dart           # Mapa interactivo de avistamientos georreferenciados
│   └── medallero_screen.dart      # Estuche de insignias y progreso de logros
├── widgets/
│   └── especie_card.dart          # Tarjeta coleccionable con animación Hero y rareza
└── main.dart
