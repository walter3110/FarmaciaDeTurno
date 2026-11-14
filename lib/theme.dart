import 'package:material_ui/material_ui.dart';

/// Colores de la app: paleta de verdes claros y suaves.
class AppColors {
  /// Verde menta muy claro: fondo general.
  static const fondo = Color(0xFFF1F8F5);

  /// Verde agua: chips, fondos secundarios y encabezado.
  static const verdeAgua = Color(0xFFDCF1E9);

  /// Verde principal para botones e íconos (contraste AA con blanco).
  static const verde = Color(0xFF1A6E59);

  /// Verde petróleo: títulos y textos importantes.
  static const petroleo = Color(0xFF0F4C45);

  /// Alias histórico de [verdeAgua] (lo usan chips y cajas de fecha).
  static const verdeClaro = verdeAgua;

  static const texto = Color(0xFF17312C);
  static const secundario = Color(0xFF546A63);
  static const borde = Color(0xFFD5E8E1);
  static const adminOscuro = Color(0xFF1E2A25);
  static const aviso = Color(0xFFFFF4DF);
  static const avisoTexto = Color(0xFF7A4B00);
  static const destacada = Color(0xFFB7791F);
  static const error = Color(0xFFB3261E);
  static const whatsapp = Color(0xFF1F9E55);
}

/// Ancho máximo del contenido en pantallas grandes (tablets).
const kAnchoMaximo = 640.0;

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
      displayColor: AppColors.petroleo,
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
        side: BorderSide(color: AppColors.borde),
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
        backgroundColor: Colors.white,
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
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.verdeAgua,
      elevation: 0,
    ),
    dividerColor: AppColors.borde,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
