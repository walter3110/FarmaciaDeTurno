/// Cuenta cómo se reparten los turnos de un mes entre las farmacias.
///
/// Es código sin Flutter ni Firebase para poder probarlo con tests.
library;

import 'models.dart';

/// farmaciaId -> días del mes en que le toca turno, ordenados.
Map<String, List<DateTime>> turnosPorFarmacia(Iterable<Turno> turnos) {
  final res = <String, List<DateTime>>{};
  for (final t in turnos) {
    for (final id in t.farmaciaIds) {
      res.putIfAbsent(id, () => []).add(t.fecha);
    }
  }
  for (final fechas in res.values) {
    fechas.sort();
  }
  return res;
}

/// Días del mes que no tienen ninguna farmacia de turno cargada.
List<DateTime> diasSinTurno(DateTime mes, Iterable<Turno> turnos) {
  final conTurno = {
    for (final t in turnos)
      if (t.farmaciaIds.isNotEmpty) idDeFecha(t.fecha),
  };
  final ultimo = DateTime(mes.year, mes.month + 1, 0).day;
  return [
    for (var d = 1; d <= ultimo; d++)
      if (!conTurno.contains(idDeFecha(DateTime(mes.year, mes.month, d))))
        DateTime(mes.year, mes.month, d),
  ];
}

/// "jue 3 · mar 15 · sáb 26" (o "Sin turnos este mes").
String textoDiasDeTurno(List<DateTime> fechas) => fechas.isEmpty
    ? 'Sin turnos este mes'
    : fechas.map((f) => '${diaCortoMinuscula(f)} ${f.day}').join(' · ');
