import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/services/locale_service.dart';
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
    final esOscuro = AppTheme.isDark(context);
    final accentColor = esOscuro ? AppTheme.emeraldAccent : AppTheme.pokedexRed;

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
          border: Border(
            top: BorderSide(
              color: esOscuro ? Colors.white10 : Colors.black12,
              width: 0.8,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _indiceActual,
          onDestinationSelected: (nuevoIndice) {
            setState(() => _indiceActual = nuevoIndice);
          },
          backgroundColor: AppTheme.cardColor(context),
          indicatorColor: accentColor.withValues(alpha: 0.16),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          height: 68,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(
                Icons.auto_stories_rounded,
                color: accentColor,
              ),
              label: LocaleService.t('tab_avidex'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded, color: accentColor),
              label: LocaleService.t('tab_mapa'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.emoji_events_outlined),
              selectedIcon: Icon(
                Icons.emoji_events_rounded,
                color: accentColor,
              ),
              label: LocaleService.t('tab_medallero'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded, color: accentColor),
              label: LocaleService.t('tab_equipo'),
            ),
          ],
        ),
      ),
    );
  }
}
