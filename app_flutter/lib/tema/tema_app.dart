import 'package:material_ui/material_ui.dart';

class TemaApp {
  // Colores suaves acordados por el equipo.
  static const Color azul = Color(0xFF4A78A8);
  static const Color naranja = Color(0xFFF2A65A);
  static const Color cafe = Color(0xFF8D6E63);

  static ThemeData get claro {
    final esquema = ColorScheme.fromSeed(
      seedColor: azul,
      secondary: naranja,
      tertiary: cafe,
    );

    return ThemeData(
      colorScheme: esquema,
      appBarTheme: AppBarTheme(
        backgroundColor: esquema.primary,
        foregroundColor: esquema.onPrimary,
      ),
    );
  }
}
