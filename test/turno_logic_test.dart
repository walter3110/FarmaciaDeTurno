import 'package:flutter_test/flutter_test.dart';
import 'package:turnos_claypole/models.dart';
import 'package:turnos_claypole/turno_logic.dart';

void main() {
  DateTime d(int y, int m, int dd) => DateTime(y, m, dd);
  const c830 = HoraCambio(8, 30);

  group('fechaTurnoVigente (cambio 08:30)', () {
    test('07:59 sigue el turno del día anterior', () {
      expect(
        fechaTurnoVigente(DateTime(2026, 11, 12, 7, 59), c830),
        d(2026, 11, 11),
      );
    });

    test('08:29:59 todavía es el día anterior', () {
      expect(
        fechaTurnoVigente(DateTime(2026, 11, 12, 8, 29, 59), c830),
        d(2026, 11, 11),
      );
    });

    test('08:30 en punto empieza el turno del día', () {
      expect(
        fechaTurnoVigente(DateTime(2026, 11, 12, 8, 30), c830),
        d(2026, 11, 12),
      );
    });

    test('23:59 es el turno del mismo día', () {
      expect(
        fechaTurnoVigente(DateTime(2026, 11, 12, 23, 59), c830),
        d(2026, 11, 12),
      );
    });

    test('00:00 es el turno del día anterior', () {
      expect(
        fechaTurnoVigente(DateTime(2026, 11, 13, 0, 0), c830),
        d(2026, 11, 12),
      );
    });

    test('cambio de mes: 1/12 a las 07:00 es el 30/11', () {
      expect(
        fechaTurnoVigente(DateTime(2026, 12, 1, 7, 0), c830),
        d(2026, 11, 30),
      );
    });

    test('cambio de mes a febrero bisiesto: 1/3/2028 07:00 es el 29/2', () {
      expect(
        fechaTurnoVigente(DateTime(2028, 3, 1, 7, 0), c830),
        d(2028, 2, 29),
      );
    });

    test('cambio de año: 1/1 a las 08:00 es el 31/12 del año anterior', () {
      expect(
        fechaTurnoVigente(DateTime(2027, 1, 1, 8, 0), c830),
        d(2026, 12, 31),
      );
    });

    test('cambio de año: 1/1 a las 08:30 ya es el 1/1', () {
      expect(
        fechaTurnoVigente(DateTime(2027, 1, 1, 8, 30), c830),
        d(2027, 1, 1),
      );
    });

    test('el ID del documento vigente se arma bien', () {
      expect(
        idDeFecha(fechaTurnoVigente(DateTime(2027, 1, 1, 3, 0), c830)),
        '2026-12-31',
      );
    });
  });

  group('otra hora de cambio', () {
    const nueve = HoraCambio(9, 0);
    test('08:59 con cambio 09:00 es el día anterior', () {
      expect(
        fechaTurnoVigente(DateTime(2026, 11, 12, 8, 59), nueve),
        d(2026, 11, 11),
      );
    });
    test('09:00 con cambio 09:00 es el día', () {
      expect(
        fechaTurnoVigente(DateTime(2026, 11, 12, 9, 0), nueve),
        d(2026, 11, 12),
      );
    });
  });

  group('HoraCambio.parse', () {
    test('lee "08:30" y "8:30"', () {
      expect(HoraCambio.parse('08:30'), const HoraCambio(8, 30));
      expect(HoraCambio.parse('8:30'), const HoraCambio(8, 30));
    });
    test('texto inválido o vacío usa el valor por defecto (08:00)', () {
      expect(HoraCambio.porDefecto, const HoraCambio(8, 0));
      expect(HoraCambio.parse(null), HoraCambio.porDefecto);
      expect(HoraCambio.parse(''), HoraCambio.porDefecto);
      expect(HoraCambio.parse('25:00'), HoraCambio.porDefecto);
      expect(HoraCambio.parse('ocho'), HoraCambio.porDefecto);
    });
    test('texto "8:30"', () {
      expect(const HoraCambio(8, 30).texto, '8:30');
      expect(const HoraCambio(9, 5).texto, '9:05');
    });
  });

  group('textos y límites del turno', () {
    test('a la tarde dura hasta mañana', () {
      expect(
        textoHastaCuando(DateTime(2026, 11, 12, 15, 0), c830),
        'hasta mañana 8:30 h',
      );
    });
    test('de madrugada dura hasta hoy', () {
      expect(
        textoHastaCuando(DateTime(2026, 11, 12, 3, 0), c830),
        'hasta hoy 8:30 h',
      );
    });
    test('fin de turno del 31/12 es el 1/1 a las 8:30', () {
      expect(finDeTurno(d(2026, 12, 31), c830), DateTime(2027, 1, 1, 8, 30));
    });
    test('esTurnoVigente', () {
      expect(
        esTurnoVigente(d(2026, 11, 11), DateTime(2026, 11, 12, 7, 0), c830),
        isTrue,
      );
      expect(
        esTurnoVigente(d(2026, 11, 12), DateTime(2026, 11, 12, 7, 0), c830),
        isFalse,
      );
    });
  });

  group('helpers de fecha en español', () {
    test('fechaLarga, diaCorto, mesAnio', () {
      expect(fechaLarga(d(2026, 11, 12)), 'Jueves 12 de noviembre');
      expect(diaCorto(d(2026, 11, 12)), 'JUE');
      expect(mesAnio(d(2026, 11, 1)), 'Noviembre 2026');
    });
    test('idDeFecha y fechaDesdeId son inversas', () {
      expect(idDeFecha(d(2026, 2, 5)), '2026-02-05');
      expect(fechaDesdeId('2026-02-05'), d(2026, 2, 5));
    });
  });
}
