/// Arma el mensaje para compartir el turno por WhatsApp.
///
/// Es código sin Flutter ni Firebase para poder probarlo con tests.
library;

import 'models.dart';

/// Enlace de la app en Google Play. Se arma con el applicationId real
/// (android/app/build.gradle.kts). Funciona una vez publicada la app; durante
/// la prueba cerrada solo lo pueden abrir los testers anotados.
const kEnlaceDescarga =
    'https://play.google.com/store/apps/details?id=com.wrctech.farmaciasdeturno';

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

/// "13/11 – 08:00 hs"
String fechaHoraCorta(DateTime f) {
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(f.day)}/${dos(f.month)} – ${dos(f.hour)}:${dos(f.minute)} hs';
}

const _separador = '━━━━━━━━━━━━━━';

/// Mensaje para WhatsApp. [desde] y [hasta] son el inicio y el fin del turno;
/// [farmacias] las que están de turno (hoy es una por día). Los emojis son
/// solo del mensaje: en las pantallas de la app no se usan.
String mensajeTurno({
  required DateTime desde,
  required DateTime hasta,
  required List<Farmacia> farmacias,
  String enlace = kEnlaceDescarga,
}) {
  final titulo = farmacias.length > 1
      ? 'FARMACIAS DE TURNO'
      : 'FARMACIA DE TURNO';
  final b = StringBuffer()
    ..writeln('💚 FARMACIA DE TURNO')
    ..writeln()
    ..writeln('🕗 TURNO VIGENTE')
    ..writeln('Desde: ${fechaHoraCorta(desde)}')
    ..writeln('Hasta: ${fechaHoraCorta(hasta)}')
    ..writeln()
    ..writeln(_separador)
    ..writeln()
    ..writeln('🏥 $titulo');
  for (final f in farmacias) {
    b
      ..writeln()
      ..writeln('💊 ${f.nombre}')
      ..writeln()
      ..writeln('📍 Dirección: ${f.direccion}');
    if (f.telefono.trim().isNotEmpty) {
      b
        ..writeln()
        ..writeln('📞 Teléfono: ${f.telefono}');
    }
  }
  b
    ..writeln()
    ..writeln('☎️ Recomendamos llamar antes para confirmar disponibilidad.')
    ..writeln()
    ..writeln(_separador)
    ..writeln()
    ..writeln('📲 Consultá tu farmacia de turno desde nuestra aplicación.')
    ..writeln()
    ..writeln('👇 DESCARGÁ LA APP GRATIS')
    ..writeln(enlace)
    ..writeln()
    ..write('💚 Farmacias de Turno');
  return b.toString();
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
