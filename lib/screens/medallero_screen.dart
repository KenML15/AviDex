import 'package:flutter/material.dart';
import '../core/services/logros_service.dart';
import '../core/theme/app_theme.dart';

class MedalleroScreen extends StatefulWidget {
  const MedalleroScreen({super.key});

  @override
  State<MedalleroScreen> createState() => _MedalleroScreenState();
}

class _MedalleroScreenState extends State<MedalleroScreen> {
  var _medallas = <MedallaLogro>[];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarMedallas();
  }

  Future<void> _cargarMedallas() async {
    final lista = await LogrosService.evaluarMedallas();
    setState(() {
      _medallas = lista;
      _cargando = false;
    });
  }

  void _mostrarDetalleMedalla(MedallaLogro medalla) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: medalla.desbloqueada
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          medalla.color.withValues(alpha: 0.7),
                          medalla.color,
                        ],
                      )
                    : null,
                color: medalla.desbloqueada ? null : Colors.grey.shade300,
                boxShadow: medalla.desbloqueada
                    ? [
                        BoxShadow(
                          color: medalla.color.withValues(alpha: 0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                medalla.icono,
                size: 42,
                color: medalla.desbloqueada ? Colors.white : Colors.grey,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              medalla.titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              medalla.descripcion,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: medalla.desbloqueada
                    ? medalla.color.withValues(alpha: 0.15)
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                medalla.desbloqueada
                    ? '¡MEDALLA OBTENIDA!'
                    : 'Progreso: ${medalla.progresoActual} / ${medalla.meta}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: medalla.desbloqueada
                      ? medalla.color
                      : Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int obtenidas = _medallas.where((m) => m.desbloqueada).length;
    final int total = _medallas.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medallero de Campo'),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Estuche superior de resumen
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppTheme.pokedexRed, AppTheme.pokedexDarkRed],
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.emoji_events_rounded,
                          color: Color(0xFFFFD740),
                          size: 34,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ESTUCHE DE INSIGNIAS',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$obtenidas de $total medallas obtenidas',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Cuadrícula de medallas
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.86,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                    ),
                    itemCount: _medallas.length,
                    itemBuilder: (context, index) {
                      final medalla = _medallas[index];
                      return _buildTarjetaMedalla(medalla);
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildTarjetaMedalla(MedallaLogro medalla) {
    final bool activa = medalla.desbloqueada;

    return GestureDetector(
      onTap: () => _mostrarDetalleMedalla(medalla),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: activa ? Colors.white : const Color(0xFF222B32),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: activa
                ? medalla.color.withValues(alpha: 0.7)
                : Colors.white12,
            width: activa ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: activa
                  ? medalla.color.withValues(alpha: 0.18)
                  : Colors.black.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Emblema circular metálico
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: activa
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          medalla.color.withValues(alpha: 0.65),
                          medalla.color,
                        ],
                      )
                    : null,
                color: activa ? null : Colors.white10,
                border: Border.all(
                  color: activa ? Colors.white : Colors.white24,
                  width: 2.5,
                ),
                boxShadow: activa
                    ? [
                        BoxShadow(
                          color: medalla.color.withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                medalla.icono,
                size: 34,
                color: activa ? Colors.white : Colors.white24,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              medalla.titulo,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
                color: activa ? AppTheme.darkSlate : Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            if (activa)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: medalla.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'DESBLOQUEADA',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: medalla.color,
                    letterSpacing: 0.4,
                  ),
                ),
              )
            else
              Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: medalla.porcentaje,
                      minHeight: 6,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation<Color>(medalla.color),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${medalla.progresoActual} / ${medalla.meta}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}