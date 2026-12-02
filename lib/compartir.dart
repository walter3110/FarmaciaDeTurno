/// Arma el mensaje para compartir el turno (WhatsApp u otra app).
///
/// Es código sin Flutter ni Firebase para poder probarlo con tests.
library;

import 'models.dart';
import 'turno_logic.dart';

/// Las farmacias de "Cargar datos de ejemplo" tienen IDs que empiezan así.
const kPrefijoEjemplo = 'ejemplo-';

/// "Jueves 12 de noviembre, 08:00 h" (lo usa el reloj de cuenta regresiva).
String fechaHoraLarga(DateTime f) =>
    '${fechaLarga(f)}, ${f.hour.toString().padLeft(2, '0')}:'
    '${f.minute.toString().padLeft(2, '0')} h';

/// Por qué no se puede compartir, o null si se puede.
String? motivoParaNoCompartir(List<Farmacia> farmacias) {
  if (farmacias.isEmpty) {
    return 'No hay datos disponibles para compartir.';
  }
  if (farmacias.any((f) => f.id.startsWith(kPrefijoEjemplo))) {
    return 'Es una farmacia de ejemplo. Cargá las farmacias reales para '
        'poder compartir el turno.';
  }
  return null;
}

/// Firma al final del mensaje.
const kFirmaCompartir = 'Enviado desde Farmacias de Turno Alte. Brown';

/// "hasta mañana 8:00 h" / "hasta hoy 8:00 h" si el turno del día [fecha] es
/// el vigente. Para otro día: "hasta el domingo 6 de diciembre a las 8:00 h".
String hastaCuandoTurno(DateTime fecha, DateTime ahora, HoraCambio hc) {
  if (esTurnoVigente(fecha, ahora, hc)) return textoHastaCuando(ahora, hc);
  final fin = fechaLarga(finDeTurno(fecha, hc));
  return 'hasta el ${fin[0].toLowerCase()}${fin.substring(1)} a las '
      '${hc.texto} h';
}

/// Texto para compartir el turno que empieza el día [fecha]:
///
///     💊 Farmacia de turno en Claypole — Sábado 5 de diciembre
///     Farmacia X
///     📍 Calle 123
///     📞 4200-0000
///     🕗 De turno hasta mañana 8:00 h
///     Cómo llegar: https://www.google.com/maps/dir/?api=1&destination=...
///
///     Enviado desde Farmacias de Turno Alte. Brown
///
/// Las líneas vacías (por ejemplo, sin teléfono) se omiten. Con varias
/// farmacias, la línea 🕗 va una sola vez y después cada farmacia.
String mensajeTurno({
  required DateTime fecha,
  required List<Farmacia> farmacias,
  required String? localidad,
  required DateTime ahora,
  HoraCambio horaCambio = HoraCambio.porDefecto,
}) {
  final varias = farmacias.length > 1;
  final enLocalidad = (localidad ?? '').trim().isEmpty
      ? ''
      : ' en ${localidad!.trim()}';
  final hasta = '🕗 De turno ${hastaCuandoTurno(fecha, ahora, horaCambio)}';
  final lineas = <String>[
    '💊 ${varias ? 'Farmacias' : 'Farmacia'} de turno$enLocalidad — '
        '${fechaLarga(fecha)}',
    if (varias) hasta,
  ];
  for (final f in farmacias) {
    if (varias) lineas.add('');
    lineas.addAll([
      f.nombre,
      if (f.direccion.trim().isNotEmpty) '📍 ${f.direccion.trim()}',
      if (f.telefono.trim().isNotEmpty) '📞 ${f.telefono.trim()}',
      if (!varias) hasta,
      'Cómo llegar: ${enlaceComoLlegar(f, localidad)}',
    ]);
  }
  lineas
    ..add('')
    ..add(kFirmaCompartir);
  return lineas.join('\n');
}

/// Destino para Google Maps: coordenadas si las hay; si no, la dirección
/// con la localidad: "Calle 123, Claypole, Almirante Brown, Buenos Aires".
String destinoDe(Farmacia f, String? localidad) => f.tieneUbicacion
    ? '${f.lat},${f.lng}'
    : [
        f.direccion,
        if (localidad != null && localidad.isNotEmpty) localidad,
        'Almirante Brown',
        'Buenos Aires',
      ].join(', ');

/// https://www.google.com/maps/dir/?api=1&destination=...
Uri enlaceComoLlegar(Farmacia f, String? localidad) => Uri.https(
  'www.google.com',
  '/maps/dir/',
  {'api': '1', 'destination': destinoDe(f, localidad)},
);

/// Enlace de WhatsApp para compartir [texto], con espacios, saltos de línea,
/// acentos y símbolos codificados.
Uri enlaceWhatsapp(String texto) =>
    Uri.parse('https://wa.me/?text=${Uri.encodeComponent(texto)}');
