import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// AppBar oscura para diferenciar el panel de la app pública.
AppBar adminAppBar(String titulo, {List<Widget>? actions}) => AppBar(
  title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
  backgroundColor: AppColors.adminOscuro,
  foregroundColor: Colors.white,
  actions: actions,
);

/// Muestra un mensaje abajo.
void avisar(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(texto),
      backgroundColor: error ? AppColors.error : AppColors.adminOscuro,
    ),
  );
}

/// Traduce errores comunes de Firebase a algo entendible.
String mensajeDeError(Object e) {
  final t = e.toString();
  if (t.contains('permission-denied')) {
    return 'Sin permiso. Revisá que tu usuario sea el admin en las reglas.';
  }
  if (t.contains('unavailable') || t.contains('network')) {
    return 'Sin conexión. Probá de nuevo.';
  }
  return 'Ocurrió un error: $t';
}
