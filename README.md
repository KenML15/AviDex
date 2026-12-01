@'
# Avidex 🦜📸

Aplicación móvil multiplataforma desarrollada en **Flutter** diseñada como una guía de campo interactiva estilo *Pokédex* para fotógrafos de naturaleza y observadores de aves en Costa Rica. Permite catalogar especies offline, extraer metadatos fotográficos (EXIF), georreferenciar avistamientos en mapas, generar postales editoriales para compartir y respaldar toda la colección de forma portátil.

---

## Características Principales

* **Catálogo Interactivo Offline (SQLite):** Carga inicial automática desde JSON (`assets/data/aves_costa_rica.json`) con barra de progreso en tiempo real, búsqueda instantánea por nombre común, nombre científico o número de catálogo, y filtros combinables por estado (*Todas / Capturadas / Pendientes*) y nivel de rareza.
* **Sistema de Rareza Coleccionable y Celebración de Desbloqueo:** Clasificación visual en 4 niveles (**Común**, **Poco Común**, **Rara** y **Legendaria**) con tarjetas dinámicas, selección de **foto de portada** por especie y un diálogo animado con vibración háptica al registrar una especie por primera vez.
* **Extracción Automática de Metadatos EXIF:** Lectura de modelo de cámara, distancia focal (`mm`), apertura (`f/`), velocidad de obturación, sensibilidad ISO y fecha de captura directamente desde las fotografías importadas o tomadas en campo.
* **Generador de Postales EXIF para Redes Sociales:** Exportación directa desde el visor en alta resolución con un marco editorial que integra la fotografía, datos taxonómicos, nivel de rareza, ubicación del avistamiento y los parámetros EXIF de la toma.
* **Mapa Georreferenciado (OpenStreetMap):** Visualización interactiva de los avistamientos con coordenadas GPS mediante `flutter_map` y `latlong2`.
* **Medallero de Campo y Estadísticas de Equipo:**
  * **Medallero:** Sistema dinámico de insignias desbloqueables según el progreso real en SQLite.
  * **Estadísticas:** Métricas de cámara principal, distancia focal favorita, ISO más frecuente, locación con más registros, conteo por rareza y barras de avance por familia taxonómica.
* **Respaldo Portátil Bidireccional (Exportar e Importar ZIP):** Empaquetado completo de fotografías, datos estructurados en JSON y tabla compatible con Excel en CSV, además de restauración integral desde archivos `.zip` previos mediante `file_picker`.
* **Modo Nocturno de Campo (Dark Theme):** Alternancia rápida entre tema claro y modo oscuro carbón diseñado para observaciones de madrugada o fauna nocturna.

---

## Arquitectura del Proyecto

```text
lib/
├── core/
│   ├── services/
│   │   ├── backup_service.dart      # Exportación e importación bidireccional ZIP (JSON + CSV + fotos)
│   │   ├── foto_service.dart        # Captura/galería, almacenamiento local y lectura EXIF
│   │   └── logros_service.dart      # Evaluación dinámica de medallas y progreso
│   └── theme/
│       └── app_theme.dart           # Paleta visual Pokédex/Naturaleza, temas claro/oscuro y tipografía
├── data/
│   ├── database/
│   │   └── database_helper.dart     # Persistencia SQLite, transacciones, migraciones y portada
│   └── seed/
│       └── aves_iniciales.dart      # Datos semilla de respaldo
├── models/
│   ├── avistamiento.dart            # Modelo de captura fotográfica, EXIF y coordenadas GPS
│   └── especie.dart                 # Modelo taxonómico y utilidades de rareza
├── screens/
│   ├── add_especie_screen.dart      # Registro manual de nuevas especies
│   ├── add_foto_screen.dart         # Registro de avistamientos con EXIF y GPS
│   ├── especie_detail_screen.dart   # Ficha expandible, visor EXIF HUD, portada y selector de rareza
│   ├── estadisticas_screen.dart     # Analítica de óptica, equipo, rarezas y familias taxonómicas
│   ├── foto_viewer_screen.dart      # Visor con zoom y generador de postales EXIF
│   ├── home_screen.dart             # Catálogo principal con filtros, búsqueda y respaldo ZIP
│   ├── main_navigation_screen.dart  # Barra de navegación inferior (Avidex, Mapa, Medallero, Equipo)
│   ├── mapa_screen.dart             # Mapa interactivo OpenStreetMap de avistamientos
│   └── medallero_screen.dart        # Estuche de insignias y progreso de logros
├── widgets/
│   ├── desbloqueo_dialog.dart       # Diálogo animado al registrar una especie nueva
│   └── especie_card.dart            # Tarjeta coleccionable con animación Hero y rareza
└── main.dart