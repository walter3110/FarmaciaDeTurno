/// Horario de atención de una farmacia y si está abierta en un momento dado.
///
/// Es código sin Flutter ni Firebase para poder probarlo con tests.
///
/// En Firestore se guarda como un mapa de día a texto:
///   horario: { "lun": "08:30-13:00, 16:30-20:30", "sab": "09:00-13:00",
///              "dom": "" }
/// Texto vacío = cerrado ese día. Si falta el mapa entero = horario sin cargar.
library;

/// Claves de los días, de lunes (1) a domingo (7), como DateTime.weekday.
const diasHorario = ['lun', 'mar', 'mie', 'jue', 'vie', 'sab', 'dom'];
const nombresDiasHorario = [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];

/// Un tramo de atención en minutos desde la medianoche. Si [fin] <= [inicio]
/// cruza la medianoche (por ejemplo 20:00-02:00).
class Tramo {
  const Tramo(this.inicio, this.fin);

  final int inicio;
  final int fin;

  bool get cruzaMedianoche => fin <= inicio;

  @override
  bool operator ==(Object other) =>
      other is Tramo && other.inicio == inicio && other.fin == fin;

  @override
  int get hashCode => Object.hash(inicio, fin);

  @override
  String toString() => '${textoMinutos(inicio)}-${textoMinutos(fin)}';
}

/// "08:30" a partir de minutos desde la medianoche.
String textoMinutos(int m) =>
    '${(m ~/ 60 % 24).toString().padLeft(2, '0')}:'
    '${(m % 60).toString().padLeft(2, '0')}';

/// Lee "08:30-13:00, 16:30-20:30". Devuelve null si el texto es inválido.
/// Texto vacío o "cerrado" = lista vacía (cerrado todo el día).
List<Tramo>? parsearTramos(String texto) {
  final t = texto.trim().toLowerCase();
  if (t.isEmpty || t == 'cerrado') return const [];
  final tramos = <Tramo>[];
  for (final parte in t.split(RegExp(r'[,;y]'))) {
    final p = parte.trim();
    if (p.isEmpty) continue;
    final m = RegExp(
      r'^(\d{1,2})(?:[:.](\d{2}))?\s*(?:-|a|–)\s*(\d{1,2})(?:[:.](\d{2}))?$',
    ).firstMatch(p);
    if (m == null) return null;
    final h1 = int.parse(m.group(1)!), m1 = int.parse(m.group(2) ?? '0');
    final h2 = int.parse(m.group(3)!), m2 = int.parse(m.group(4) ?? '0');
    if (h1 > 24 || h2 > 24 || m1 > 59 || m2 > 59) return null;
    final ini = h1 * 60 + m1, fin = h2 * 60 + m2;
    if (ini == fin) return null;
    tramos.add(Tramo(ini, fin == 24 * 60 ? 24 * 60 : fin));
  }
  return tramos;
}

/// Mensaje de error para el formulario del panel, o null si está bien.
String? validarTextoHorario(String texto) => parsearTramos(texto) == null
    ? 'Formato: 08:30-20:30 (o 08:30-13:00, 16:30-20:30). Vacío = cerrado.'
    : null;

enum Apertura { abierta, cerrada, sinDatos }

class EstadoHorario {
  const EstadoHorario(this.apertura, {this.cambia});

  final Apertura apertura;

  /// Si está abierta: cuándo cierra. Si está cerrada: cuándo abre.
  /// Null si no se sabe (o si no vuelve a abrir en la semana).
  final DateTime? cambia;
}

/// ¿Está abierta en [ahora]? [ahora] debe ser la hora de reloj de Argentina.
EstadoHorario estadoHorario(Map<String, String> horario, DateTime ahora) {
  if (horario.isEmpty) return const EstadoHorario(Apertura.sinDatos);

  List<Tramo> tramosDe(int diaSemana) =>
      parsearTramos(horario[diasHorario[diaSemana - 1]] ?? '') ?? const [];

  DateTime enDia(DateTime base, int deltaDias, int minutos) => base.isUtc
      ? DateTime.utc(base.year, base.month, base.day + deltaDias, 0, minutos)
      : DateTime(base.year, base.month, base.day + deltaDias, 0, minutos);

  final minutoAhora = ahora.hour * 60 + ahora.minute;

  // ¿Sigue abierto un tramo de ayer que cruzó la medianoche?
  final ayer = (ahora.weekday + 5) % 7 + 1;
  for (final t in tramosDe(ayer)) {
    if (t.cruzaMedianoche && minutoAhora < t.fin) {
      return EstadoHorario(Apertura.abierta, cambia: enDia(ahora, 0, t.fin));
    }
  }
  // ¿Algún tramo de hoy?
  for (final t in tramosDe(ahora.weekday)) {
    final dentro = t.cruzaMedianoche
        ? minutoAhora >= t.inicio
        : minutoAhora >= t.inicio && minutoAhora < t.fin;
    if (dentro) {
      return EstadoHorario(
        Apertura.abierta,
        cambia: enDia(ahora, t.cruzaMedianoche ? 1 : 0, t.fin),
      );
    }
  }
  // Cerrada: buscar la próxima apertura en los próximos 7 días.
  for (var d = 0; d <= 7; d++) {
    final dia = (ahora.weekday - 1 + d) % 7 + 1;
    final tramos = [...tramosDe(dia)]..sort((a, b) => a.inicio - b.inicio);
    for (final t in tramos) {
      if (d == 0 && t.inicio <= minutoAhora) continue;
      return EstadoHorario(Apertura.cerrada, cambia: enDia(ahora, d, t.inicio));
    }
  }
  return const EstadoHorario(Apertura.cerrada);
}
