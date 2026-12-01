import 'package:flutter/material.dart';
import 'admin_screen.dart';
import 'menu_screen.dart';

const rojo = Color(0xFFC8102E);
const amarillo = Color(0xFFFFC72C);
const tinta = Color(0xFF3A1D0F);

void main() => runApp(const BreakApp());

class BreakApp extends StatelessWidget {
  const BreakApp({super.key});

  @override
  Widget build(BuildContext context) {
    final params = Uri.base.queryParameters;
    // El QR de cada mesa abre: https://tu-dominio.com/?mesa=5
    final mesa = int.tryParse(params['mesa'] ?? '');
    // El panel de cocina se abre con: https://tu-dominio.com/?admin=1
    final esAdmin = params['admin'] == '1';

    return MaterialApp(
      title: 'Pizzería y Juguería Break',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: rojo,
          primary: rojo,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: tinta,
        ),
        scaffoldBackgroundColor: amarillo,
        appBarTheme: const AppBarTheme(
          backgroundColor: rojo,
          foregroundColor: Colors.white,
        ),
        tabBarTheme: const TabBarThemeData(
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: amarillo,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      // En pantallas grandes (portátil) el contenido queda centrado y angosto.
      builder: (context, child) => ColoredBox(
        color: amarillo,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: child,
          ),
        ),
      ),
      home: esAdmin ? const AdminLoginScreen() : MenuScreen(mesa: mesa),
    );
  }
}
