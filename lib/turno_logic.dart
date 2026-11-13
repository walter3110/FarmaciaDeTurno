/// Lógica del turno vigente. Es el ÚNICO lugar donde se decide qué turno es
/// "hoy". No depende de Flutter ni de Firebase para poder testearla fácil.
library;

/// Hora a la que cambia el turno (por defecto 08:30).
class HoraCambio {
  final int hora;
  final int minuto;

  const HoraCambio(this.hora, this.minuto);

  static const porDefecto = HoraCambio(8, 30);

  /// Lee "08:30" (o "8:30"). Si el texto es inválido usa 08:30.
  static HoraCambio parse(String? texto) {
    if (texto == null) return porDefecto;
    final m = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*$').firstMatch(texto);
    if (m == null) return porDefecto;
    final h = int.parse(m.group(1)!);
    final mi = int.parse(m.group(2)!);
    if (h > 23 || mi > 59) return porDefecto;
    return HoraCambio(h, mi);
  }

  /// "8:30"
  String get texto => '$hora:${minuto.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is HoraCambio && other.hora == hora && other.minuto == minuto;

  @override
  int get hashCode => Object.hash(hora, minuto);
}

/// Devuelve la fecha (sin hora) del turno vigente en el momento [ahora].
///
/// El turno dura 24 h y empieza a la [cambio] del día de su documento.
/// Antes de esa hora sigue de turno la farmacia del día anterior.
DateTime fechaTurnoVigente(
  DateTime ahora, [
  HoraCambio cambio = HoraCambio.porDefecto,
]) {
  final inicioHoy = DateTime(
    ahora.year,
    ahora.month,
    ahora.day,
    cambio.hora,
    cambio.minuto,
  );
  if (ahora.isBefore(inicioHoy)) {
    // DateTime normaliza el día 0 al último del mes anterior (y de año).
    return DateTime(ahora.year, ahora.month, ahora.day - 1);
  }
  return DateTime(ahora.year, ahora.month, ahora.day);
}

/// Momento en que empieza el turno del día [fecha].
DateTime inicioDeTurno(
  DateTime fecha, [
  HoraCambio cambio = HoraCambio.porDefecto,
]) => DateTime(fecha.year, fecha.month, fecha.day, cambio.hora, cambio.minuto);

/// Momento en que termina el turno del día [fecha] (el día siguiente).
DateTime finDeTurno(
  DateTime fecha, [
  HoraCambio cambio = HoraCambio.porDefecto,
]) => DateTime(
  fecha.year,
  fecha.month,
  fecha.day + 1,
  cambio.hora,
  cambio.minuto,
);

/// ¿El turno del día [fecha] está vigente en [ahora]?
bool esTurnoVigente(
  DateTime fecha,
  DateTime ahora, [
  HoraCambio cambio = HoraCambio.porDefecto,
]) {
  final v = fechaTurnoVigente(ahora, cambio);
  return v.year == fecha.year && v.month == fecha.month && v.day == fecha.day;
}

/// Texto "hasta mañana 8:30 h" / "hasta hoy 8:30 h" para el turno vigente.
String textoHastaCuando(
  DateTime ahora, [
  HoraCambio cambio = HoraCambio.porDefecto,
]) {
  final fin = finDeTurno(fechaTurnoVigente(ahora, cambio), cambio);
  final esHoy =
      fin.year == ahora.year &&
      fin.month == ahora.month &&
      fin.day == ahora.day;
  return 'hasta ${esHoy ? 'hoy' : 'mañana'} ${cambio.texto} h';
}

/// Mismo día calendario.
bool mismoDia(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
