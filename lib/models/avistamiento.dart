class Avistamiento {
  final int? id;
  final int especieId;
  final String rutaFotoLocal;
  final String fechaCaptura;
  final String lugar;
  final double? latitud;
  final double? longitud;
  final String? camaraModelo;
  final String? apertura;
  final String? velocidad;
  final String? iso;
  final String? distanciaFocal;
  final String? notas;

  Avistamiento({
    this.id,
    required this.especieId,
    required this.rutaFotoLocal,
    required this.fechaCaptura,
    required this.lugar,
    this.latitud,
    this.longitud,
    this.camaraModelo,
    this.apertura,
    this.velocidad,
    this.iso,
    this.distanciaFocal,
    this.notas,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'especie_id': especieId,
      'ruta_foto_local': rutaFotoLocal,
      'fecha_captura': fechaCaptura,
      'lugar': lugar,
      'latitud': latitud,
      'longitud': longitud,
      'camara_modelo': camaraModelo,
      'apertura': apertura,
      'velocidad': velocidad,
      'iso': iso,
      'distancia_focal': distanciaFocal,
      'notas': notas,
    };
  }

  factory Avistamiento.fromMap(Map<String, dynamic> map) {
    return Avistamiento(
      id: map['id'],
      especieId: map['especie_id'],
      rutaFotoLocal: map['ruta_foto_local'],
      fechaCaptura: map['fecha_captura'],
      lugar: map['lugar'],
      latitud: map['latitud'] != null ? (map['latitud'] as num).toDouble() : null,
      longitud: map['longitud'] != null ? (map['longitud'] as num).toDouble() : null,
      camaraModelo: map['camara_modelo'],
      apertura: map['apertura'],
      velocidad: map['velocidad'],
      iso: map['iso'],
      distanciaFocal: map['distancia_focal'],
      notas: map['notas'],
    );
  }
}
class AvistamientoMapa {
  final String rutaFotoLocal;
  final String fechaCaptura;
  final String lugar;
  final double latitud;
  final double longitud;
  final String nombreComun;
  final String nombreCientifico;
  final String numeroCatalogo;

  AvistamientoMapa({
    required this.rutaFotoLocal,
    required this.fechaCaptura,
    required this.lugar,
    required this.latitud,
    required this.longitud,
    required this.nombreComun,
    required this.nombreCientifico,
    required this.numeroCatalogo,
  });
}