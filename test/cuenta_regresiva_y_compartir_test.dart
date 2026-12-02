import 'package:flutter_test/flutter_test.dart';
import 'package:turnos_claypole/compartir.dart';
import 'package:turnos_claypole/models.dart';
import 'package:turnos_claypole/turno_logic.dart';

void main() {
  DateTime ar(int y, int m, int d, [int h = 0, int mi = 0, int s = 0]) =>
      DateTime.utc(y, m, d, h, mi, s); // hora de reloj de Argentina

  group('cambio de turno a las 08:00 (valor por defecto)', () {
    test('07:59:59 sigue el turno del día anterior', () {
      expect(
        idDeFecha(fechaTurnoVigente(ar(2026, 11, 12, 7, 59, 59))),
        '2026-11-11',
      );
    });
    test('08:00:00 empieza el turno del día', () {
      expect(idDeFecha(fechaTurnoVigente(ar(2026, 11, 12, 8))), '2026-11-12');
    });
    test('23:59 sigue siendo el turno del día', () {
      expect(
        idDeFecha(fechaTurnoVigente(ar(2026, 11, 12, 23, 59))),
        '2026-11-12',
      );
    });
    test('cambio de mes: 1/12 a las 07:00 es el 30/11', () {
      expect(idDeFecha(fechaTurnoVigente(ar(2026, 12, 1, 7))), '2026-11-30');
    });
    test('cambio de año: 1/1 a las 07:30 es el 31/12', () {
      expect(idDeFecha(fechaTurnoVigente(ar(2027, 1, 1, 7, 30))), '2026-12-31');
    });
  });

  group('hora de Argentina', () {
    test('UTC 10:59 son las 07:59 en Buenos Aires', () {
      final a = ahoraArgentina(DateTime.utc(2026, 11, 12, 10, 59));
      expect([a.year, a.month, a.day, a.hour, a.minute], [2026, 11, 12, 7, 59]);
    });
    test('UTC 02:00 del 1/1 son las 23:00 del 31/12', () {
      final a = ahoraArgentina(DateTime.utc(2027, 1, 1, 2));
      expect([a.year, a.month, a.day, a.hour], [2026, 12, 31, 23]);
    });
    test(
      'no depende de la zona del celular: mismo instante, mismo resultado',
      () {
        final instante = DateTime.utc(2026, 11, 12, 11, 0);
        expect(ahoraArgentina(instante), ahoraArgentina(instante.toLocal()));
      },
    );
  });

  group('tiempo restante', () {
    test('04:15:46 antes de las 08:00', () {
      expect(
        tiempoRestante(ar(2026, 11, 13, 3, 44, 14)),
        const Duration(hours: 4, minutes: 15, seconds: 46),
      );
    });
    test('justo a las 08:00 empieza uno nuevo de 24 h', () {
      expect(tiempoRestante(ar(2026, 11, 13, 8)), const Duration(hours: 24));
    });
    test('un segundo antes del cambio queda 1 segundo', () {
      expect(
        tiempoRestante(ar(2026, 11, 13, 7, 59, 59)),
        const Duration(seconds: 1),
      );
    });
    test('fin de mes y de año sin errores', () {
      expect(tiempoRestante(ar(2026, 12, 31, 20)), const Duration(hours: 12));
      expect(
        finDeTurno(fechaTurnoVigente(ar(2026, 12, 31, 20))),
        DateTime.utc(2027, 1, 1, 8),
      );
    });
    test('29 de febrero (año bisiesto)', () {
      expect(
        finDeTurno(fechaTurnoVigente(ar(2028, 2, 29, 9))),
        DateTime.utc(2028, 3, 1, 8),
      );
    });
    test('respeta la hora configurada (08:30)', () {
      expect(
        tiempoRestante(ar(2026, 11, 13, 8, 0), const HoraCambio(8, 30)),
        const Duration(minutes: 30),
      );
    });
  });

  group('mensaje para compartir', () {
    const real = Farmacia(
      id: 'abc123',
      nombre: 'Farmacia Del Centro',
      direccion: 'Av. Siempreviva 742',
      telefono: '4200-0000',
      lat: -34.8,
      lng: -58.33,
    );
    const sinTelNiCoords = Farmacia(
      id: 'def456',
      nombre: 'Farmacia Norte',
      direccion: 'Calle 1 & 2',
    );
    // Sábado 5/12/2026 a las 10:00 (hora de Argentina): turno vigente del 5.
    final ahora = DateTime.utc(2026, 12, 5, 10);

    test('una farmacia: formato completo', () {
      final m = mensajeTurno(
        fecha: DateTime(2026, 12, 5),
        farmacias: [real],
        localidad: 'Claypole',
        ahora: ahora,
      );
      expect(
        m,
        '💊 Farmacia de turno en Claypole — Sábado 5 de diciembre\n'
        'Farmacia Del Centro\n'
        '📍 Av. Siempreviva 742\n'
        '📞 4200-0000\n'
        '🕗 De turno hasta mañana 8:00 h\n'
        'Cómo llegar: https://www.google.com/maps/dir/?api=1&destination=-34.8%2C-58.33\n'
        '\n'
        'Enviado desde Farmacias de Turno Alte. Brown',
      );
    });

    test('sin teléfono omite la línea; sin coordenadas usa la dirección', () {
      final m = mensajeTurno(
        fecha: DateTime(2026, 12, 5),
        farmacias: [sinTelNiCoords],
        localidad: 'Burzaco',
        ahora: ahora,
      );
      expect(m, isNot(contains('📞')));
      final link = Uri.parse(
        m
            .split('\n')
            .firstWhere((l) => l.startsWith('Cómo llegar: '))
            .substring('Cómo llegar: '.length),
      );
      expect(
        link.queryParameters['destination'],
        'Calle 1 & 2, Burzaco, Almirante Brown, Buenos Aires',
      );
    });

    test('de madrugada el turno vigente dura "hasta hoy"', () {
      final m = mensajeTurno(
        fecha: DateTime(2026, 12, 4),
        farmacias: [real],
        localidad: 'Claypole',
        ahora: DateTime.utc(2026, 12, 5, 3),
      );
      expect(m, contains('🕗 De turno hasta hoy 8:00 h'));
    });

    test('día futuro (Calendario): dice hasta qué día', () {
      final m = mensajeTurno(
        fecha: DateTime(2026, 12, 24),
        farmacias: [real],
        localidad: 'Claypole',
        ahora: ahora,
      );
      expect(m, startsWith('💊 Farmacia de turno en Claypole — Jueves 24 de'));
      expect(
        m,
        contains('🕗 De turno hasta el viernes 25 de diciembre a las 8:00 h'),
      );
    });

    test('varias farmacias: todas, y la hora una sola vez', () {
      final m = mensajeTurno(
        fecha: DateTime(2026, 12, 5),
        farmacias: [real, sinTelNiCoords],
        localidad: 'Claypole',
        ahora: ahora,
      );
      expect(m, startsWith('💊 Farmacias de turno en Claypole'));
      expect('🕗'.allMatches(m).length, 1);
      expect(m, contains('Farmacia Del Centro\n📍 Av. Siempreviva 742'));
      expect(m, contains('Farmacia Norte\n📍 Calle 1 & 2'));
      expect('Cómo llegar:'.allMatches(m).length, 2);
      expect(m, endsWith('\n\nEnviado desde Farmacias de Turno Alte. Brown'));
    });

    test('sin localidad no deja " en " colgado', () {
      final m = mensajeTurno(
        fecha: DateTime(2026, 12, 5),
        farmacias: [real],
        localidad: null,
        ahora: ahora,
      );
      expect(m, startsWith('💊 Farmacia de turno — Sábado 5 de diciembre'));
    });

    test('el enlace de WhatsApp (respaldo) codifica todo bien', () {
      final texto = mensajeTurno(
        fecha: DateTime(2026, 12, 5),
        farmacias: [real, sinTelNiCoords],
        localidad: 'Claypole',
        ahora: ahora,
      );
      final uri = enlaceWhatsapp(texto);
      expect(uri.host, 'wa.me');
      expect(uri.toString(), isNot(contains('\n')));
      expect(uri.toString(), isNot(contains(' ')));
      expect(uri.queryParameters['text'], texto);
    });

    test('sin farmacias avisa que no hay datos', () {
      expect(
        motivoParaNoCompartir(const []),
        'No hay datos disponibles para compartir.',
      );
    });

    test('no comparte farmacias de ejemplo', () {
      expect(
        motivoParaNoCompartir(const [
          Farmacia(
            id: 'ejemplo-1',
            nombre: 'Farmacia Ejemplo 1',
            direccion: '',
          ),
        ]),
        isNotNull,
      );
      expect(motivoParaNoCompartir(const [real]), isNull);
    });
  });
}
