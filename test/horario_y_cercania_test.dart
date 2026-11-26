import 'package:flutter_test/flutter_test.dart';
import 'package:turnos_claypole/cercania.dart';
import 'package:turnos_claypole/horario.dart';
import 'package:turnos_claypole/models.dart';

void main() {
  // Hora de reloj de Argentina. El 16/11/2026 es lunes.
  DateTime ar(int d, int h, [int m = 0]) => DateTime.utc(2026, 11, d, h, m);

  const comun = {
    'lun': '08:30-13:00, 16:30-20:30',
    'mar': '08:30-13:00, 16:30-20:30',
    'mie': '08:30-13:00, 16:30-20:30',
    'jue': '08:30-13:00, 16:30-20:30',
    'vie': '08:30-13:00, 16:30-20:30',
    'sab': '09:00-13:00',
    'dom': '',
  };

  group('leer el texto del horario', () {
    test('formatos aceptados', () {
      expect(parsearTramos('08:30-20:30'), [const Tramo(510, 1230)]);
      expect(parsearTramos('8.30 a 20.30'), [const Tramo(510, 1230)]);
      expect(parsearTramos('8-13 y 16-20'), [
        const Tramo(480, 780),
        const Tramo(960, 1200),
      ]);
      expect(parsearTramos(''), isEmpty);
      expect(parsearTramos('Cerrado'), isEmpty);
    });
    test('texto inválido', () {
      expect(parsearTramos('mañana'), isNull);
      expect(parsearTramos('25:00-26:00'), isNull);
      expect(parsearTramos('08:00-08:00'), isNull);
      expect(validarTextoHorario('cualquier cosa'), isNotNull);
      expect(validarTextoHorario('08:30-20:30'), isNull);
    });
  });

  group('¿está abierta?', () {
    test('lunes 10:00 abierta, cierra 13:00', () {
      final e = estadoHorario(comun, ar(16, 10));
      expect(e.apertura, Apertura.abierta);
      expect(e.cambia, ar(16, 13));
    });
    test('lunes 14:00 (mediodía) cerrada, abre 16:30', () {
      final e = estadoHorario(comun, ar(16, 14));
      expect(e.apertura, Apertura.cerrada);
      expect(e.cambia, ar(16, 16, 30));
    });
    test('a las 13:00 en punto ya cerró', () {
      expect(estadoHorario(comun, ar(16, 13)).apertura, Apertura.cerrada);
    });
    test('lunes 22:00 cerrada, abre mañana 08:30', () {
      final e = estadoHorario(comun, ar(16, 22));
      expect(e.apertura, Apertura.cerrada);
      expect(e.cambia, ar(17, 8, 30));
    });
    test('sábado 15:00 cerrada, abre el lunes (domingo cerrado)', () {
      final e = estadoHorario(comun, ar(21, 15));
      expect(e.apertura, Apertura.cerrada);
      expect(e.cambia, ar(23, 8, 30));
    });
    test('horario que pasa la medianoche (20:00-02:00)', () {
      const noche = {'lun': '20:00-02:00'};
      expect(estadoHorario(noche, ar(16, 23)).apertura, Apertura.abierta);
      final martes1 = estadoHorario(noche, ar(17, 1));
      expect(martes1.apertura, Apertura.abierta);
      expect(martes1.cambia, ar(17, 2));
      expect(estadoHorario(noche, ar(17, 3)).apertura, Apertura.cerrada);
    });
    test('sin horario cargado', () {
      expect(estadoHorario(const {}, ar(16, 10)).apertura, Apertura.sinDatos);
    });
    test('cerrada toda la semana: no inventa una apertura', () {
      final e = estadoHorario(const {'lun': ''}, ar(16, 10));
      expect(e.apertura, Apertura.cerrada);
      expect(e.cambia, isNull);
    });
  });

  group('orden por distancia', () {
    const cerca = Farmacia(
      id: 'c',
      nombre: 'C',
      direccion: '',
      lat: -34.801,
      lng: -58.330,
    );
    const lejos = Farmacia(
      id: 'l',
      nombre: 'L',
      direccion: '',
      lat: -34.830,
      lng: -58.330,
    );
    const sinCoordA = Farmacia(id: 'a', nombre: 'A', direccion: '');
    const sinCoordB = Farmacia(id: 'b', nombre: 'B', direccion: '');

    test('de la más cercana a la más lejana; sin coordenadas al final', () {
      final r = ordenarPorDistancia(
        [sinCoordB, lejos, sinCoordA, cerca],
        -34.800,
        -58.330,
      );
      expect(r.map((e) => e.farmacia.id), ['c', 'l', 'a', 'b']);
      expect(r[2].metros, isNull);
    });

    test('distancia razonable: 0,001° de latitud ≈ 111 m', () {
      final m = distanciaMetros(-34.800, -58.330, -34.801, -58.330);
      expect(m, closeTo(111.2, 1));
    });
  });

  test('el modelo guarda y lee el horario', () {
    const f = Farmacia(id: 'x', nombre: 'X', direccion: '', horario: comun);
    expect(f.toMap()['horario'], comun);
  });
}
