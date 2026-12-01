import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'core/services/locale_service.dart';
import 'screens/main_navigation_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AvidexApp());
}

class AvidexApp extends StatelessWidget {
  const AvidexApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (_, modoActual, __) {
        return ValueListenableBuilder<String>(
          valueListenable: LocaleService.idiomaNotifier,
          builder: (_, idiomaActual, __) {
            return MaterialApp(
              key: ValueKey('app_$idiomaActual'),
              title: 'Avidex',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: modoActual,
              home: const MainNavigationScreen(),
            );
          },
        );
      },
    );
  }
}