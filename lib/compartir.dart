/// Arma el mensaje para compartir el turno por WhatsApp.
///
/// Es código sin Flutter ni Firebase para poder probarlo con tests.
library;

import 'models.dart';

/// Localidad que aparece en el título del mensaje.
const kLocalidad = 'Claypole';

/// Enlace de la app en Google Play. Se arma con el applicationId real
/// (android/app/build.gradle.kts). Funciona una vez publicada la app; durante
/// la prueba cerrada solo lo pueden abrir los testers anotados.
const kEnlaceDescarga =
    'https://play.google.com/store/apps/details?id=com.turnosclaypole.turnos_claypole';

/// Las farmacias de "Cargar datos de ejemplo" tienen IDs que empiezan así.
const kPrefijoEjemplo = 'ejemplo-';

/// "Jueves 12 de noviembre, 08:00 h"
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

/// Mensaje con el formato pedido. [desde] y [hasta] son el inicio y el fin
/// del turno; [farmacias] las que están de turno (hoy es una por día).
String mensajeTurno({
  required DateTime desde,
  required DateTime hasta,
  required List<Farmacia> farmacias,
  String localidad = kLocalidad,
  String enlace = kEnlaceDescarga,
}) {
  final b = StringBuffer()
    ..writeln('FARMACIAS DE TURNO – ${localidad.toUpperCase()}')
    ..writeln()
    ..writeln('Desde: ${fechaHoraLarga(desde)}')
    ..writeln('Hasta: ${fechaHoraLarga(hasta)}')
    ..writeln()
    ..writeln('Farmacias disponibles:');
  for (final f in farmacias) {
    b
      ..writeln()
      ..writeln('• ${f.nombre}')
      ..writeln('Dirección: ${f.direccion}');
    if (f.telefono.trim().isNotEmpty) b.writeln('Teléfono: ${f.telefono}');
  }
  b
    ..writeln()
    ..writeln('Descargá la aplicación:')
    ..write(enlace);
  return b.toString();
}

/// Enlace de WhatsApp para compartir [texto], con espacios, saltos de línea,
/// acentos y símbolos codificados.
Uri enlaceWhatsapp(String texto) =>
    Uri.parse('https://wa.me/?text=${Uri.encodeComponent(texto)}');
