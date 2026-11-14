/// Lógica del turno vigente. Es el ÚNICO lugar donde se decide qué turno es
/// "hoy". No depende de Flutter ni de Firebase para poder testearla fácil.
library;

/// Argentina usa UTC-3 todo el año: no tiene horario de verano desde 2009.
const offsetArgentina = Duration(hours: -3);

/// Hora actual en Argentina (America/Argentina/Buenos_Aires), sin importar la
/// zona horaria que tenga configurada el celular.
///
/// Devuelve un DateTime marcado como UTC cuyos campos (año, mes, día, hora,
/// minuto) son la hora de reloj de Buenos Aires. Al estar en UTC, las cuentas
/// no se ven afectadas por cambios de horario del celular.
DateTime ahoraArgentina([DateTime? instante]) =>
    (instante ?? DateTime.now()).toUtc().add(offsetArgentina);

/// Arma una fecha del mismo tipo (UTC o local) que [ref], para poder
/// compararlas sin mezclar zonas horarias.
DateTime _fechaComo(
  DateTime ref,
  int y,
  int m,
  int d, [
  int h = 0,
  int mi = 0,
]) => ref.isUtc ? DateTime.utc(y, m, d, h, mi) : DateTime(y, m, d, h, mi);

/// Solo la fecha (año, mes, día) como DateTime local a medianoche.
DateTime soloFecha(DateTime f) => DateTime(f.year, f.month, f.day);

/// Hora a la que cambia el turno (por defecto 08:00).
///
/// El valor real se lee de Firestore (`config/general.horaCambio`); este
/// valor por defecto se usa solo si ese documento no existe.
class HoraCambio {
  final int hora;
  final int minuto;

  const HoraCambio(this.hora, this.minuto);

  static const porDefecto = HoraCambio(8, 0);

  /// Lee "08:30" (o "8:30"). Si el texto es inválido usa el valor por defecto.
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
  final inicioHoy = _fechaComo(
    ahora,
    ahora.year,
    ahora.month,
    ahora.day,
    cambio.hora,
    cambio.minuto,
  );
  if (ahora.isBefore(inicioHoy)) {
    // DateTime normaliza el día 0 al último del mes anterior (y de año).
    return _fechaComo(ahora, ahora.year, ahora.month, ahora.day - 1);
  }
  return _fechaComo(ahora, ahora.year, ahora.month, ahora.day);
}

/// Momento en que empieza el turno del día [fecha].
DateTime inicioDeTurno(
  DateTime fecha, [
  HoraCambio cambio = HoraCambio.porDefecto,
]) => _fechaComo(
  fecha,
  fecha.year,
  fecha.month,
  fecha.day,
  cambio.hora,
  cambio.minuto,
);

/// Momento en que termina el turno del día [fecha] (el día siguiente).
DateTime finDeTurno(
  DateTime fecha, [
  HoraCambio cambio = HoraCambio.porDefecto,
]) => _fechaComo(
  fecha,
  fecha.year,
  fecha.month,
  fecha.day + 1,
  cambio.hora,
  cambio.minuto,
);

/// Cuánto falta para que termine el turno vigente en [ahora].
/// Nunca es negativo: justo a la hora de cambio empieza el turno siguiente.
Duration tiempoRestante(
  DateTime ahora, [
  HoraCambio cambio = HoraCambio.porDefecto,
]) => finDeTurno(fechaTurnoVigente(ahora, cambio), cambio).difference(ahora);

/// ¿El turno del día [fecha] está vigente en [ahora]?
bool esTurnoVigente(
  DateTime fecha,
  DateTime ahora, [
  HoraCambio cambio = HoraCambio.porDefecto,
]) {
  final v = fechaTurnoVigente(ahora, cambio);
  return v.year == fecha.year && v.month == fecha.month && v.day == fecha.day;
}

/// Texto "hasta mañana 8:00 h" / "hasta hoy 8:00 h" para el turno vigente.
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
