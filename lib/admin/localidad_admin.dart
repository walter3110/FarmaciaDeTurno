import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../models.dart';

/// Localidad que se está administrando en el panel. Todo lo que se ve y se
/// edita (turnos, cambiar turno, cargar mes) es de esta localidad.
class LocalidadAdmin extends ValueNotifier<String?> {
  LocalidadAdmin._() : super(null);
  static final instancia = LocalidadAdmin._();

  /// La elegida en el panel; si no hay, la del público; si no, la primera.
  Localidad? actual(DatosApp datos) {
    final ids = datos.localidades.map((l) => l.id).toList();
    final id = [value, datos.localidadId].firstWhere(
      (x) => x != null && ids.contains(x),
      orElse: () => ids.isEmpty ? null : ids.first,
    );
    for (final l in datos.localidades) {
      if (l.id == id) return l;
    }
    return null;
  }
}
