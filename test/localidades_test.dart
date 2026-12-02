import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:turnos_claypole/admin/cambiar_turno_screen.dart';
import 'package:turnos_claypole/datos.dart';
import 'package:turnos_claypole/models.dart';
import 'package:turnos_claypole/screens/hoy_screen.dart';
import 'package:turnos_claypole/screens/localidad_screen.dart';
import 'package:turnos_claypole/theme.dart';

// Datos de prueba: nombres claramente ficticios.
const claypole = Localidad(id: 'claypole', nombre: 'Claypole', orden: 1);
const burzaco = Localidad(id: 'burzaco', nombre: 'Burzaco', orden: 2);
const inactiva = Localidad(
  id: 'calzada',
  nombre: 'Rafael Calzada',
  orden: 3,
  activa: false,
);

void main() {
  group('leer farmaciaIds', () {
    test('campo nuevo: lista', () {
      expect(
        leerFarmaciaIds({
          'farmaciaIds': ['a', 'b'],
        }),
        ['a', 'b'],
      );
    });
    test('campo viejo: texto = lista de un elemento', () {
      expect(leerFarmaciaIds({'farmaciaId': 'a'}), ['a']);
    });
    test('si están los dos, manda el nuevo', () {
      expect(
        leerFarmaciaIds({
          'farmaciaIds': ['b'],
          'farmaciaId': 'a',
        }),
        ['b'],
      );
    });
    test('vacío o con basura', () {
      expect(leerFarmaciaIds({}), isEmpty);
      expect(leerFarmaciaIds({'farmaciaId': ''}), isEmpty);
      expect(
        leerFarmaciaIds({
          'farmaciaIds': ['a', '', 3, null],
        }),
        ['a'],
      );
    });
    test('Turno lee el formato viejo y guarda el nuevo', () {
      final t = Turno.desdeMapa('2026-12-05', {
        'farmaciaId': 'x',
        'aviso': 'Hola',
      });
      expect(t.fecha, DateTime(2026, 12, 5));
      expect(t.farmaciaIds, ['x']);
      expect(t.toMap(), {
        'farmaciaIds': ['x'],
        'aviso': 'Hola',
      });
    });
  });

  group('migración', () {
    test('un turno viejo se copia con farmaciaIds y el mismo aviso', () {
      expect(turnoMigrado({'farmaciaId': 'f1', 'aviso': 'Cambio'}), {
        'farmaciaIds': ['f1'],
        'aviso': 'Cambio',
      });
    });
    test('sin aviso queda vacío', () {
      expect(turnoMigrado({'farmaciaId': 'f1'}), {
        'farmaciaIds': ['f1'],
        'aviso': '',
      });
    });
  });

  group('localidades', () {
    test('ID a partir del nombre', () {
      expect(idDeNombre('Claypole'), 'claypole');
      expect(idDeNombre('Rafael Calzada'), 'rafael-calzada');
      expect(idDeNombre(' José Mármol '), 'jose-marmol');
      expect(idDeNombre('San Francisco Solano'), 'san-francisco-solano');
      expect(idDeNombre('  '), '');
    });
    test('valores por defecto al leer', () {
      final l = Localidad.desdeMapa('x', {});
      expect([l.nombre, l.orden, l.activa], ['x', 0, true]);
    });
  });

  group('ventana de turnos descargados (mes actual y siguiente)', () {
    test('a mitad de mes: del 1.º al último del mes siguiente', () {
      final (d, h) = ventanaDeTurnos(DateTime.utc(2026, 12, 15, 10));
      expect([d, h], [DateTime(2026, 12, 1), DateTime(2027, 1, 31)]);
    });
    test('el día 1: incluye el día anterior (turno que sigue vigente)', () {
      final (d, h) = ventanaDeTurnos(DateTime.utc(2026, 12, 1, 7));
      expect([d, h], [DateTime(2026, 11, 30), DateTime(2027, 1, 31)]);
    });
    test('en enero llega hasta fin de febrero', () {
      final (_, h) = ventanaDeTurnos(DateTime.utc(2028, 1, 20));
      expect(h, DateTime(2028, 2, 29));
    });
  });

  group('avisos con una o varias farmacias', () {
    test('unir nombres', () {
      expect(unirNombres(['A']), 'A');
      expect(unirNombres(['A', 'B']), 'A y B');
      expect(unirNombres(['A', 'B', 'C']), 'A, B y C');
    });
    test('aviso prellenado', () {
      final dia = DateTime(2026, 12, 5);
      expect(
        textoAvisoCambio(['Farmacia X'], dia, true),
        'Cambio de turno: hoy atiende Farmacia X',
      );
      expect(
        textoAvisoCambio(['X', 'Y'], dia, false),
        'Cambio de turno: el sábado 5 de diciembre atienden X y Y',
      );
    });
  });

  group('elegir localidad', () {
    DatosApp datos({String? elegida, List<Localidad>? locs}) => DatosApp.fijo(
      reloj: () => DateTime.utc(2026, 12, 5, 10),
      localidades: locs ?? const [claypole, burzaco, inactiva],
      localidadId: elegida,
    );

    test('con varias activas y ninguna elegida, hay que preguntar', () {
      final d = datos();
      expect(d.necesitaElegirLocalidad, isTrue);
      expect(d.localidadesActivas.map((l) => l.id), ['claypole', 'burzaco']);
      d.dispose();
    });
    test('con una elegida, no pregunta', () {
      final d = datos(elegida: 'burzaco');
      expect(d.necesitaElegirLocalidad, isFalse);
      expect(d.localidad?.nombre, 'Burzaco');
      d.dispose();
    });
    test('con una sola activa no hace falta preguntar', () {
      final d = datos(locs: const [claypole, inactiva]);
      expect(d.necesitaElegirLocalidad, isFalse);
      d.dispose();
    });
    test('solo muestra farmacias de la localidad elegida', () {
      final d = DatosApp.fijo(
        reloj: () => DateTime.utc(2026, 12, 5, 10),
        localidades: const [claypole, burzaco],
        localidadId: 'burzaco',
        farmacias: const {
          'c': Farmacia(
            id: 'c',
            nombre: 'C',
            direccion: '',
            localidadId: 'claypole',
          ),
          'b': Farmacia(
            id: 'b',
            nombre: 'B',
            direccion: '',
            localidadId: 'burzaco',
          ),
        },
      );
      expect(d.farmaciasDeLocalidad.map((f) => f.id), ['b']);
      d.dispose();
    });
  });

  testWidgets('"¿Dónde estás?" lista solo las activas y guarda la elegida', (
    tester,
  ) async {
    final d = DatosApp.fijo(
      reloj: () => DateTime.utc(2026, 12, 5, 10),
      localidades: const [claypole, burzaco, inactiva],
      localidadId: null,
    );
    addTearDown(d.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        builder: (c, child) => DatosScope(datos: d, child: child!),
        home: const ElegirLocalidadScreen(),
      ),
    );
    expect(find.text('¿Dónde estás?'), findsOneWidget);
    expect(find.text('Claypole'), findsOneWidget);
    expect(find.text('Burzaco'), findsOneWidget);
    expect(find.text('Rafael Calzada'), findsNothing);

    await tester.tap(find.text('Burzaco'));
    await tester.pump();
    expect(d.localidadId, 'burzaco');
    expect(d.necesitaElegirLocalidad, isFalse);
  });

  testWidgets('Hoy con dos farmacias de turno: una tarjeta por farmacia', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final d = DatosApp.fijo(
      reloj: () => DateTime.utc(2026, 12, 6, 10),
      localidades: const [claypole, burzaco],
      localidadId: 'claypole',
      farmacias: const {
        'a': Farmacia(
          id: 'a',
          nombre: 'Farmacia Prueba A',
          direccion: 'Calle Ficticia 1',
          localidadId: 'claypole',
        ),
        'b': Farmacia(
          id: 'b',
          nombre: 'Farmacia Prueba B',
          direccion: 'Calle Ficticia 2',
          localidadId: 'claypole',
        ),
      },
      turnos: [
        Turno(fecha: DateTime(2026, 12, 6), farmaciaIds: const ['a', 'b']),
      ],
    );
    addTearDown(d.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        builder: (c, child) => DatosScope(datos: d, child: child!),
        home: Scaffold(body: HoyScreen(onVerMapa: () {})),
      ),
    );
    expect(find.text('Farmacias de turno hoy'), findsOneWidget);
    expect(find.text('Farmacia Prueba A'), findsOneWidget);
    expect(find.text('Farmacia Prueba B'), findsOneWidget);
    expect(find.textContaining('De turno · 24 horas'), findsNWidgets(2));
    // La localidad elegida aparece en el encabezado.
    expect(find.text('Claypole'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
