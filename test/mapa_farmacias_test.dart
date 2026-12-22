import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:turnos_claypole/admin/mapa_farmacias_screen.dart';
import 'package:turnos_claypole/models.dart';
import 'package:turnos_claypole/resumen_turnos.dart';
import 'package:turnos_claypole/theme.dart';

// Datos de prueba: nombres claramente ficticios.
const a = Farmacia(
  id: 'a',
  nombre: 'Farmacia Prueba A',
  direccion: 'Calle Ficticia 1',
  localidadId: 'x',
  lat: -34.80,
  lng: -58.33,
);
const b = Farmacia(
  id: 'b',
  nombre: 'Farmacia Prueba B',
  direccion: 'Calle Ficticia 2',
  localidadId: 'x',
  lat: -34.81,
  lng: -58.34,
);
const c = Farmacia(
  id: 'c',
  nombre: 'Farmacia Prueba C',
  direccion: 'Calle Ficticia 3',
  localidadId: 'x',
);

Turno t(int dia, List<String> ids) =>
    Turno(fecha: DateTime(2026, 12, dia), farmaciaIds: ids);

void main() {
  final turnos = [
    t(3, ['a']),
    t(1, ['b']),
    t(2, ['a', 'c']),
  ];

  group('reparto de turnos', () {
    test('agrupa por farmacia y ordena las fechas', () {
      final r = turnosPorFarmacia(turnos);
      expect(r['a'], [DateTime(2026, 12, 2), DateTime(2026, 12, 3)]);
      expect(r['b'], [DateTime(2026, 12, 1)]);
      expect(r['c'], [DateTime(2026, 12, 2)]);
    });

    test('días del mes sin turno cargado', () {
      final faltan = diasSinTurno(DateTime(2026, 12), turnos);
      expect(faltan.length, 31 - 3);
      expect(faltan.first, DateTime(2026, 12, 4));
      expect(diasSinTurno(DateTime(2026, 12), [t(5, [])]).length, 31);
    });

    test('texto de los días', () {
      expect(
        textoDiasDeTurno([DateTime(2026, 12, 3), DateTime(2026, 12, 15)]),
        'jue 3 · mar 15',
      );
      expect(textoDiasDeTurno(const []), 'Sin turnos este mes');
    });
  });

  Future<void> abrir(
    WidgetTester tester, {
    required double ancho,
    DateTime? dia,
  }) async {
    tester.view.physicalSize = Size(ancho * 2, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        home: Scaffold(
          body: MapaFarmaciasContenido(
            mes: DateTime(2026, 12),
            dias: [for (var d = 1; d <= 31; d++) DateTime(2026, 12, d)],
            dia: dia,
            elegida: null,
            farmacias: const [a, b, c],
            turnos: turnos,
            mostrarMapa: false,
            onCambiarMes: (_) {},
            onElegirDia: (_) {},
            onTodoElMes: () {},
            onElegirFarmacia: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('todo el mes: turnos y días de cada farmacia', (tester) async {
    await abrir(tester, ancho: 420);
    expect(find.text('Faltan cargar 28 días'), findsOneWidget);
    expect(find.text('Farmacias (3)'), findsOneWidget);
    expect(find.text('2 turnos'), findsOneWidget); // A
    expect(find.text('1 turno'), findsNWidgets(2)); // B y C
    expect(find.text('mié 2 · jue 3'), findsOneWidget);
    // C no tiene coordenadas: se avisa.
    expect(find.text('Sin coordenadas: no figura en el mapa'), findsOneWidget);
  });

  testWidgets('día elegido: marca las de turno ese día', (tester) async {
    await abrir(tester, ancho: 1200, dia: DateTime(2026, 12, 2));
    expect(
      find.text('De turno el miércoles 2 de diciembre: 2.'),
      findsOneWidget,
    );
    expect(find.text('De turno ese día'), findsNWidgets(2)); // A y C
    expect(find.text('Ver todo el mes'), findsOneWidget);
    // Las de turno quedan primeras en la lista.
    expect(
      tester.getTopLeft(find.text('Farmacia Prueba C')).dy,
      lessThan(tester.getTopLeft(find.text('Farmacia Prueba B')).dy),
    );
  });
}
