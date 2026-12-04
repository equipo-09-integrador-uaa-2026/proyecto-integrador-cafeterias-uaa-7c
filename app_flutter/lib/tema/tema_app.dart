import 'package:flutter/material.dart';

class TemaApp {
  // Colores acordados por el equipo.
  static const Color azul = Color(0xFF4A78A8);
  static const Color naranja = Color(0xFFF2A65A);
  static const Color cafe = Color(0xFF8D6E63);

  // Diseño B · Cálida: tonos derivados del café y el naranja.
  static const Color crema = Color(0xFFFBF6EF);
  static const Color cremaOscuro = Color(0xFFF4EADF);
  static const Color borde = Color(0xFFEADFD3);
  static const Color cafeOscuro = Color(0xFF3E2C23);
  static const Color cafeMedio = Color(0xFF6B5246);
  static const Color textoSobreNaranja = Color(0xFF3B2410);
  static const Color durazno = Color(0xFFFDEBD8);

  static const String fuenteTitulos = 'Fraunces';

  static ThemeData get claro {
    final esquema = ColorScheme.fromSeed(seedColor: naranja).copyWith(
      primary: cafeOscuro,
      onPrimary: crema,
      primaryContainer: cremaOscuro,
      onPrimaryContainer: cafeOscuro,
      secondary: naranja,
      onSecondary: textoSobreNaranja,
      secondaryContainer: cremaOscuro,
      onSecondaryContainer: cafeOscuro,
      tertiary: cafe,
      onTertiary: Colors.white,
      tertiaryContainer: durazno,
      onTertiaryContainer: const Color(0xFF5C3410),
      surface: crema,
      onSurface: cafeOscuro,
      onSurfaceVariant: cafeMedio,
      surfaceContainerHighest: cremaOscuro,
      outline: const Color(0xFFCDBBAA),
      outlineVariant: borde,
    );

    final base = ThemeData(colorScheme: esquema, useMaterial3: true);

    TextStyle? titulo(TextStyle? estilo, FontWeight peso) =>
        estilo?.copyWith(fontFamily: fuenteTitulos, fontWeight: peso);

    final textos = base.textTheme
        .copyWith(
          headlineLarge: titulo(base.textTheme.headlineLarge, FontWeight.w700),
          headlineMedium: titulo(
            base.textTheme.headlineMedium,
            FontWeight.w700,
          ),
          headlineSmall: titulo(base.textTheme.headlineSmall, FontWeight.w700),
          titleLarge: titulo(base.textTheme.titleLarge, FontWeight.w700),
          titleMedium: titulo(base.textTheme.titleMedium, FontWeight.w600),
        )
        .apply(bodyColor: cafeOscuro, displayColor: cafeOscuro);

    final redondeado = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );

    return base.copyWith(
      scaffoldBackgroundColor: crema,
      textTheme: textos,
      appBarTheme: AppBarTheme(
        backgroundColor: crema,
        foregroundColor: cafeOscuro,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textos.titleLarge?.copyWith(fontSize: 22),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borde),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: naranja,
          foregroundColor: textoSobreNaranja,
          minimumSize: const Size(64, 48),
          shape: redondeado,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cafeOscuro,
          side: const BorderSide(color: Color(0xFFCDBBAA)),
          minimumSize: const Size(64, 48),
          shape: redondeado,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: cafeMedio),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: naranja,
        foregroundColor: textoSobreNaranja,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borde),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: naranja, width: 2),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (estados) =>
              estados.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (estados) => estados.contains(WidgetState.selected) ? naranja : null,
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: cremaOscuro,
        side: BorderSide.none,
        shape: StadiumBorder(),
        labelStyle: TextStyle(color: cafeOscuro, fontWeight: FontWeight.w600),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: cafeOscuro,
        contentTextStyle: TextStyle(color: crema),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(color: borde),
    );
  }
}
