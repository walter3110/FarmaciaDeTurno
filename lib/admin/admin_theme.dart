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
/// Mensaje para una cuenta sin permisos de escritura (por ejemplo, la cuenta
/// de revisión de Google Play).
const kSoloLectura =
    'Cuenta de solo lectura: no tiene permisos para modificar datos';

String mensajeDeError(Object e) {
  final t = e.toString();
  // Firestore: permission-denied. Storage: unauthorized.
  if (t.contains('permission-denied') ||
      t.contains('PERMISSION_DENIED') ||
      t.contains('unauthorized')) {
    return kSoloLectura;
  }
  if (t.contains('unavailable') || t.contains('network')) {
    return 'Sin conexión. Probá de nuevo.';
  }
  return 'Ocurrió un error: $t';
}

/// Limita el ancho del contenido en pantallas grandes (panel web en la PC):
/// queda centrado en lugar de estirarse de punta a punta.
class AnchoAdmin extends StatelessWidget {
  const AnchoAdmin({super.key, required this.child, this.maximo = 860});

  final Widget child;
  final double maximo;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maximo),
      child: child,
    ),
  );
}
