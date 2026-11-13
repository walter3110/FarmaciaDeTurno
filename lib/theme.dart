import 'package:material_ui/material_ui.dart';

/// Colores de la app (ver AGENTS.md).
class AppColors {
  static const fondo = Color(0xFFF4F7F5);
  static const verde = Color(0xFF0F6B42);
  static const verdeClaro = Color(0xFFE3F1E9);
  static const texto = Color(0xFF14211B);
  static const secundario = Color(0xFF4F5F57);
  static const borde = Color(0xFFDDE5E0);
  static const adminOscuro = Color(0xFF1E2A25);
  static const aviso = Color(0xFFFFF1D6);
  static const avisoTexto = Color(0xFF7A4B00);
  static const destacada = Color(0xFFB7791F);
  static const error = Color(0xFFB3261E);
}

ThemeData construirTema() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.verde,
    primary: AppColors.verde,
    surface: Colors.white,
    onSurface: AppColors.texto,
  );
  const radio = BorderRadius.all(Radius.circular(14));
  const minBoton = Size(48, 48);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.fondo,
    textTheme: Typography.blackMountainView.apply(
      bodyColor: AppColors.texto,
      displayColor: AppColors.texto,
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: minBoton,
        backgroundColor: AppColors.verde,
        shape: const RoundedRectangleBorder(borderRadius: radio),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: minBoton,
        foregroundColor: AppColors.verde,
        side: const BorderSide(color: AppColors.borde),
        shape: const RoundedRectangleBorder(borderRadius: radio),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: minBoton),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: radio),
      enabledBorder: OutlineInputBorder(
        borderRadius: radio,
        borderSide: BorderSide(color: AppColors.borde),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.verdeClaro,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
