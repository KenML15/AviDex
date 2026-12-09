import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme/app_theme.dart';
import '../core/services/locale_service.dart';

class SitioReferencia {
  final String nombre;
  final LatLng coordenadas;

  const SitioReferencia(this.nombre, this.coordenadas);
}

class UbicacionSeleccionada {
  final String nombre;
  final double latitud;
  final double longitud;

  const UbicacionSeleccionada({
    required this.nombre,
    required this.latitud,
    required this.longitud,
  });
}

class MapPickerDialog extends StatefulWidget {
  final LatLng? ubicacionInicial;
  final String? nombreInicial;

  const MapPickerDialog({
    super.key,
    this.ubicacionInicial,
    this.nombreInicial,
  });

  static Future<UbicacionSeleccionada?> seleccionarUbicacion(
    BuildContext context, {
    LatLng? ubicacionInicial,
    String? nombreInicial,
  }) {
    return Navigator.push<UbicacionSeleccionada>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => MapPickerDialog(
          ubicacionInicial: ubicacionInicial,
          nombreInicial: nombreInicial,
        ),
      ),
    );
  }

  @override
  State<MapPickerDialog> createState() => _MapPickerDialogState();
}

class _MapPickerDialogState extends State<MapPickerDialog> {
  final MapController _mapController = MapController();
  late LatLng _puntoSeleccionado;
  late TextEditingController _nombreController;
  bool _obteniendoGps = false;

  static const _sitiosCostaRica = [
    SitioReferencia('Parque Nacional Tapantí, Cartago', LatLng(9.7568, -83.7844)),
    SitioReferencia('Parque Nacional Los Quetzales', LatLng(9.5553, -83.8058)),
    SitioReferencia('Reserva Biológica Monteverde', LatLng(10.3025, -84.7963)),
    SitioReferencia('Estación Biológica La Selva, Sarapiquí', LatLng(10.4306, -84.0069)),
    SitioReferencia('Parque Nacional Carara, Tárcoles', LatLng(9.7802, -84.6061)),
    SitioReferencia('Parque Nacional Tortuguero', LatLng(10.5432, -83.5024)),
    SitioReferencia('Parque Nacional Corcovado, Osa', LatLng(8.5385, -83.5754)),
    SitioReferencia('Parque Nacional Palo Verde', LatLng(10.3489, -85.3422)),
    SitioReferencia('Parque Nacional Volcán Poás', LatLng(10.1978, -84.2306)),
    SitioReferencia('Parque Nacional Cahuita, Limón', LatLng(9.7369, -82.8414)),
  ];

  @override
  void initState() {
    super.initState();
    _puntoSeleccionado =
        widget.ubicacionInicial ?? const LatLng(9.9281, -84.0907);
    _nombreController = TextEditingController(text: widget.nombreInicial ?? '');
  }

  @override
  void dispose() {
    _nombreController.dispose();
    super.dispose();
  }

  Future<void> _centrarEnGps() async {
    setState(() => _obteniendoGps = true);
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings:
              const LocationSettings(accuracy: LocationAccuracy.high),
        );
        final nuevo = LatLng(pos.latitude, pos.longitude);
        setState(() => _puntoSeleccionado = nuevo);
        _mapController.move(nuevo, 14.5);
      }
    } catch (_) {
      // Mantiene punto actual si no hay señal
    } finally {
      if (mounted) setState(() => _obteniendoGps = false);
    }
  }

  void _confirmar() {
    final nombreFinal = _nombreController.text.trim().isEmpty
        ? '${_puntoSeleccionado.latitude.toStringAsFixed(4)}, ${_puntoSeleccionado.longitude.toStringAsFixed(4)}'
        : _nombreController.text.trim();

    Navigator.pop(
      context,
      UbicacionSeleccionada(
        nombre: nombreFinal,
        latitud: _puntoSeleccionado.latitude,
        longitud: _puntoSeleccionado.longitude,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esOscuro = AppTheme.isDark(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(LocaleService.t('seleccionar_mapa')),
        actions: [
          TextButton.icon(
            onPressed: _confirmar,
            icon: const Icon(Icons.check_rounded, color: Colors.white),
            label: Text(
              LocaleService.t('confirmar'),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            height: 48,
            color: AppTheme.cardColor(context),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: _sitiosCostaRica.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final sitio = _sitiosCostaRica[index];
                return ActionChip(
                  avatar: const Icon(Icons.park_rounded,
                      size: 16, color: AppTheme.emeraldAccent),
                  label: Text(
                    sitio.nombre,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.primaryText(context),
                    ),
                  ),
                  backgroundColor: AppTheme.elevatedColor(context),
                  onPressed: () {
                    setState(() {
                      _puntoSeleccionado = sitio.coordenadas;
                      _nombreController.text = sitio.nombre;
                    });
                    _mapController.move(sitio.coordenadas, 13.0);
                  },
                );
              },
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _puntoSeleccionado,
                    initialZoom: widget.ubicacionInicial != null ? 13.5 : 8.2,
                    onTap: (_, latLng) {
                      setState(() => _puntoSeleccionado = latLng);
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.kennethmiranda.avidex',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _puntoSeleccionado,
                          width: 48,
                          height: 48,
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: AppTheme.pokedexRed,
                            size: 46,
                          ),
                        ),
                      ],
                    ),
                    RichAttributionWidget(
                      alignment: AttributionAlignment.bottomLeft,
                      attributions: const [
                        TextSourceAttribution('OpenStreetMap contributors'),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      LocaleService.t('instruccion_pin'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: FloatingActionButton.small(
                    heroTag: 'gps_picker_btn',
                    backgroundColor: AppTheme.cardColor(context),
                    onPressed: _obteniendoGps ? null : _centrarEnGps,
                    child: _obteniendoGps
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            Icons.my_location_rounded,
                            color: esOscuro
                                ? AppTheme.emeraldAccent
                                : AppTheme.pokedexRed,
                          ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.cardColor(context),
                border: Border(
                  top: BorderSide(
                    color: esOscuro ? Colors.white10 : Colors.grey.shade300,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _nombreController,
                    style: TextStyle(color: AppTheme.primaryText(context)),
                    decoration: InputDecoration(
                      labelText: LocaleService.t('nombre_lugar'),
                      prefixIcon: const Icon(Icons.edit_location_alt_rounded),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'GPS: ${_puntoSeleccionado.latitude.toStringAsFixed(5)}, ${_puntoSeleccionado.longitude.toStringAsFixed(5)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: esOscuro
                          ? AppTheme.emeraldAccent
                          : AppTheme.forestGreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}