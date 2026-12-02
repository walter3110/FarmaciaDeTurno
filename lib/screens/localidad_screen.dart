import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../theme.dart';
import '../widgets.dart';

/// "¿Dónde estás?": lista de localidades activas.
///
/// Aparece sola en la primera apertura si hay más de una localidad, y desde
/// el encabezado de Hoy para cambiarla ([cambiando] = true, con "volver").
class ElegirLocalidadScreen extends StatelessWidget {
  const ElegirLocalidadScreen({super.key, this.cambiando = false});

  final bool cambiando;

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    final activas = datos.localidadesActivas;

    return Scaffold(
      appBar: cambiando
          ? AppBar(
              backgroundColor: AppColors.fondo,
              surfaceTintColor: Colors.transparent,
              foregroundColor: AppColors.petroleo,
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kAnchoMaximo),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                if (!cambiando) ...[
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.verde,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const CruzFarmacia(tamano: 24),
                  ),
                  const SizedBox(height: 18),
                ],
                const Text(
                  '¿Dónde estás?',
                  style: TextStyle(
                    color: AppColors.petroleo,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Elegí tu localidad para ver las farmacias de turno. '
                  'Después la podés cambiar desde el inicio.',
                  style: TextStyle(color: AppColors.secundario, fontSize: 15),
                ),
                const SizedBox(height: 20),
                if (activas.isEmpty)
                  const EstadoMensaje(
                    icono: Icons.location_city_outlined,
                    titulo: 'Todavía no hay localidades cargadas',
                  ),
                for (final l in activas) ...[
                  Tarjeta(
                    onTap: () async {
                      await datos.elegirLocalidad(l.id);
                      if (cambiando && context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.verde,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l.nombre,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          l.id == datos.localidadId
                              ? Icons.check_circle
                              : Icons.chevron_right,
                          color: l.id == datos.localidadId
                              ? AppColors.verde
                              : AppColors.secundario,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
