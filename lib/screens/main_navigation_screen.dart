import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import 'home_screen.dart';
import 'mapa_screen.dart';
import 'medallero_screen.dart';
import 'estadisticas_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _indiceActual = 0;

  @override
  Widget build(BuildContext context) {
    // Usamos una llave única en las pestañas secundarias para que al cambiar
    // de pestaña siempre lean los últimos datos guardados en SQLite.
    final pantallas = <Widget>[
      const HomeScreen(),
      MapaScreen(key: ValueKey('mapa_$_indiceActual')),
      MedalleroScreen(key: ValueKey('medallero_$_indiceActual')),
      EstadisticasScreen(key: ValueKey('stats_$_indiceActual')),
    ];

    return Scaffold(
      body: pantallas[_indiceActual],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _indiceActual,
          onDestinationSelected: (nuevoIndice) {
            setState(() => _indiceActual = nuevoIndice);
          },
          backgroundColor: Colors.white,
          indicatorColor: AppTheme.pokedexRed.withValues(alpha: 0.14),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          height: 68,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.catching_pokemon_outlined),
              selectedIcon: Icon(
                Icons.catching_pokemon,
                color: AppTheme.pokedexRed,
              ),
              label: 'Avidex',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(
                Icons.explore_rounded,
                color: AppTheme.pokedexRed,
              ),
              label: 'Mapa',
            ),
            NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(
                Icons.emoji_events_rounded,
                color: AppTheme.pokedexRed,
              ),
              label: 'Medallero',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(
                Icons.bar_chart_rounded,
                color: AppTheme.pokedexRed,
              ),
              label: 'Equipo',
            ),
          ],
        ),
      ),
    );
  }
}