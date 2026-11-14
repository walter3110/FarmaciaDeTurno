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
    );

    test('arma el formato pedido con los datos de la farmacia', () {
      final m = mensajeTurno(
        desde: DateTime(2026, 11, 13, 8),
        hasta: DateTime(2026, 11, 14, 8),
        farmacias: [real],
      );
      expect(
        m,
        '💚 FARMACIA DE TURNO\n'
        '\n'
        '🕗 TURNO VIGENTE\n'
        'Desde: 13/11 – 08:00 hs\n'
        'Hasta: 14/11 – 08:00 hs\n'
        '\n'
        '━━━━━━━━━━━━━━\n'
        '\n'
        '🏥 FARMACIA DE TURNO\n'
        '\n'
        '💊 Farmacia Del Centro\n'
        '\n'
        '📍 Dirección: Av. Siempreviva 742\n'
        '\n'
        '📞 Teléfono: 4200-0000\n'
        '\n'
        '☎️ Recomendamos llamar antes para confirmar disponibilidad.\n'
        '\n'
        '━━━━━━━━━━━━━━\n'
        '\n'
        '📲 Consultá tu farmacia de turno desde nuestra aplicación.\n'
        '\n'
        '👇 DESCARGÁ LA APP GRATIS\n'
        '$kEnlaceDescarga\n'
        '\n'
        '💚 Farmacias de Turno',
      );
    });

    test('el enlace es el de esta app, no otro', () {
      expect(
        kEnlaceDescarga,
        'https://play.google.com/store/apps/details?id=com.turnosclaypole.turnos_claypole',
      );
    });

    test('fin de año: 31/12 a 01/01', () {
      final m = mensajeTurno(
        desde: DateTime(2026, 12, 31, 8),
        hasta: DateTime(2027, 1, 1, 8),
        farmacias: [real],
      );
      expect(m, contains('Desde: 31/12 – 08:00 hs\nHasta: 01/01 – 08:00 hs'));
    });

    test('con dos farmacias el título va en plural', () {
      final m = mensajeTurno(
        desde: DateTime(2026, 11, 13, 8),
        hasta: DateTime(2026, 11, 14, 8),
        farmacias: [
          real,
          const Farmacia(
            id: 'y',
            nombre: 'Farmacia Otra',
            direccion: 'Calle 2',
          ),
        ],
      );
      expect(m, contains('🏥 FARMACIAS DE TURNO'));
      expect(m, contains('💊 Farmacia Del Centro'));
      expect(m, contains('💊 Farmacia Otra'));
    });

    test('los emojis llegan bien codificados al enlace de WhatsApp', () {
      final texto = mensajeTurno(
        desde: DateTime(2026, 11, 13, 8),
        hasta: DateTime(2026, 11, 14, 8),
        farmacias: [real],
      );
      expect(enlaceWhatsapp(texto).queryParameters['text'], texto);
    });

    test('sin teléfono no agrega la línea vacía', () {
      final m = mensajeTurno(
        desde: DateTime(2026, 11, 12, 8),
        hasta: DateTime(2026, 11, 13, 8),
        farmacias: [const Farmacia(id: 'x', nombre: 'F', direccion: 'Calle 1')],
      );
      expect(m.contains('Teléfono'), isFalse);
    });

    test('el enlace de WhatsApp codifica acentos, saltos y símbolos', () {
      final uri = enlaceWhatsapp('Dirección: Av. 1 & 2\n• Teléfono #3');
      expect(uri.host, 'wa.me');
      expect(uri.toString(), isNot(contains('\n')));
      expect(uri.toString(), isNot(contains(' ')));
      expect(uri.toString(), contains('%0A')); // salto de línea
      expect(uri.toString(), contains('%26')); // &
      expect(uri.toString(), contains('%23')); // #
      // WhatsApp recibe el texto original, sin cambios.
      expect(
        uri.queryParameters['text'],
        'Dirección: Av. 1 & 2\n• Teléfono #3',
      );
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
