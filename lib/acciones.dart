import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'compartir.dart';
import 'datos.dart';
import 'models.dart';

/// Abre una URL en otra app y avisa si no se pudo.
Future<void> _abrir(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) {
    messenger.showSnackBar(
      const SnackBar(content: Text('No se pudo abrir. Probá de nuevo.')),
    );
  }
}

String _soloDigitos(String s) => s.replaceAll(RegExp(r'[^0-9+]'), '');

Future<void> llamar(BuildContext context, Farmacia f) =>
    _abrir(context, Uri(scheme: 'tel', path: _soloDigitos(f.telefono)));

Future<void> abrirWhatsapp(BuildContext context, Farmacia f) => _abrir(
  context,
  Uri.https('wa.me', '/${_soloDigitos(f.whatsapp).replaceAll('+', '')}'),
);

/// Abre la navegación de Google Maps. Si la farmacia no tiene coordenadas,
/// busca por dirección (con su localidad).
Future<void> comoLlegar(BuildContext context, Farmacia f) =>
    _abrir(context, enlaceComoLlegar(f, nombreLocalidad(context, f)));

/// Nombre de la localidad de la farmacia ("Claypole"), si se conoce.
String? nombreLocalidad(BuildContext context, Farmacia f) {
  for (final l in DatosScope.of(context).localidades) {
    if (l.id == f.localidadId) return l.nombre;
  }
  return null;
}

/// Comparte el turno que empieza el día [fecha]. Abre el menú de compartir
/// del celular (WhatsApp u otra app); si falla, abre WhatsApp directo.
/// Si no hay datos reales para compartir, avisa y no abre nada.
Future<void> compartirTurno(
  BuildContext context, {
  required DateTime fecha,
  required List<Farmacia> farmacias,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final motivo = motivoParaNoCompartir(farmacias);
  if (motivo != null) {
    messenger.showSnackBar(SnackBar(content: Text(motivo)));
    return;
  }
  final datos = DatosScope.of(context);
  final texto = mensajeTurno(
    fecha: fecha,
    farmacias: farmacias,
    localidad:
        nombreLocalidad(context, farmacias.first) ?? datos.localidad?.nombre,
    ahora: datos.horaActual(),
    horaCambio: datos.horaCambio,
  );
  try {
    final r = await SharePlus.instance.share(ShareParams(text: texto));
    if (r.status != ShareResultStatus.unavailable) return;
  } catch (_) {
    // Sin menú de compartir: probamos con WhatsApp directo.
  }
  if (context.mounted) await _abrir(context, enlaceWhatsapp(texto));
}
