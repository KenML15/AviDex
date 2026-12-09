import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data/database/database_helper.dart';
import '../models/avistamiento.dart';
import '../core/theme/app_theme.dart';
import '../core/services/locale_service.dart';

class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  var _puntos = <AvistamientoMapa>[];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarPuntos();
  }

  Future<void> _cargarPuntos() async {
    final datos = await DatabaseHelper.instance.getAvistamientosConGps();
    if (!mounted) return;
    setState(() {
      _puntos = datos;
      _cargando = false;
    });
  }

  void _mostrarDetallePunto(AvistamientoMapa punto) {
    final archivoFoto = File(punto.rutaFotoLocal);
    final tieneFoto =
        punto.rutaFotoLocal.isNotEmpty && archivoFoto.existsSync();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: tieneFoto
                    ? Image.file(
                        archivoFoto,
                        width: 90,
                        height: 90,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        width: 90,
                        height: 90,
                        color: AppTheme.elevatedColor(context),
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          color: AppTheme.secondaryText(context),
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${punto.numeroCatalogo} ${punto.nombreComun}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      punto.nombreCientifico,
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: Colors.grey.shade700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '📍 ${punto.lugar}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    Text(
                      '📅 ${punto.fechaCaptura}',
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esIngles = LocaleService.esIngles;
    final LatLng centroInicial = _puntos.isNotEmpty
        ? LatLng(_puntos.first.latitud, _puntos.first.longitud)
        : const LatLng(9.9281, -84.0907);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          esIngles
              ? 'Sightings Map (${_puntos.length})'
              : 'Mapa de Avistamientos (${_puntos.length})',
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : FlutterMap(
              options: MapOptions(
                initialCenter: centroInicial,
                initialZoom: _puntos.isNotEmpty ? 11.0 : 8.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.kennethmiranda.avidex',
                ),
                MarkerLayer(
                  markers: _puntos.map((punto) {
                    return Marker(
                      point: LatLng(punto.latitud, punto.longitud),
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () => _mostrarDetallePunto(punto),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.pokedexRed,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black38,
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                RichAttributionWidget(
                  alignment: AttributionAlignment.bottomLeft,
                  attributions: const [
                    TextSourceAttribution('OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
    );
  }
}