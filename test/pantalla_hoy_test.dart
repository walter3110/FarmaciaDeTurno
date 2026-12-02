import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:turnos_claypole/datos.dart';
import 'package:turnos_claypole/models.dart';
import 'package:turnos_claypole/screens/hoy_screen.dart';
import 'package:turnos_claypole/theme.dart';

// Datos de prueba: nombres claramente ficticios.
const farmaciaA = Farmacia(
  id: 'a',
  nombre: 'Farmacia Prueba A',
  direccion: 'Calle Ficticia 100',
  telefono: '1100000001',
);
const farmaciaB = Farmacia(
  id: 'b',
  nombre: 'Farmacia Prueba B',
  direccion: 'Calle Ficticia 200',
  telefono: '1100000002',
);

Widget app(DatosApp datos) => MaterialApp(
  theme: construirTema(),
  builder: (context, child) => DatosScope(datos: datos, child: child!),
  home: Scaffold(body: HoyScreen(onVerMapa: () {})),
);

void main() {
  testWidgets('el reloj avanza cada segundo y cambia de turno a las 08:00', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    // Hora de reloj de Argentina, simulada.
    var ahora = DateTime.utc(2026, 11, 13, 3, 44, 14);
    final datos = DatosApp.fijo(
      reloj: () => ahora,
      farmacias: {'a': farmaciaA, 'b': farmaciaB},
      turnos: [
        Turno(fecha: DateTime(2026, 11, 12), farmaciaIds: ['a']),
        Turno(fecha: DateTime(2026, 11, 13), farmaciaIds: ['b']),
      ],
    );
    addTearDown(datos.dispose);

    await tester.pumpWidget(app(datos));

    // Antes de las 08:00 del 13 sigue el turno que empezó el 12.
    expect(find.text('Farmacia Prueba A'), findsOneWidget);
    expect(find.text('EL TURNO TERMINA EN'), findsOneWidget);
    expect(find.text('04'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('46'), findsOneWidget);
    expect(
      find.text(
        'Finaliza el viernes 13 de noviembre a\u00A0las\u00A008:00\u00A0h',
      ),
      findsOneWidget,
    );
    expect(find.text('COMPARTIR TURNO'), findsOneWidget);
    expect(find.textContaining('De turno · 24 horas'), findsOneWidget);
    expect(find.textContaining('Abierta ahora'), findsNothing);
    expect(
      find.text(
        'Te recomendamos llamar antes para confirmar que esté abierta.',
      ),
      findsOneWidget,
    );

    // Pasa un segundo: 04:15:45.
    ahora = ahora.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('45'), findsOneWidget);

    // 07:59:59: falta 1 segundo.
    ahora = DateTime.utc(2026, 11, 13, 7, 59, 59);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('01'), findsOneWidget);
    expect(find.text('Farmacia Prueba A'), findsOneWidget);

    // 08:00:00: cambia solo al turno siguiente, sin esperar los 30 s.
    ahora = DateTime.utc(2026, 11, 13, 8, 0, 0);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Farmacia Prueba B'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(
      find.text(
        'Finaliza el sábado 14 de noviembre a\u00A0las\u00A008:00\u00A0h',
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox()); // corta el Timer del reloj
  });

  testWidgets('sin turno cargado: muestra el aviso y el reloj sigue', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final datos = DatosApp.fijo(reloj: () => DateTime.utc(2026, 11, 13, 10));
    addTearDown(datos.dispose);
    await tester.pumpWidget(app(datos));

    expect(
      find.text('Todavía no está cargado el turno de hoy'),
      findsOneWidget,
    );
    expect(find.text('EL TURNO TERMINA EN'), findsOneWidget);

    // Compartir sin datos avisa y no abre nada.
    await tester.ensureVisible(find.text('COMPARTIR TURNO'));
    await tester.tap(find.text('COMPARTIR TURNO'));
    await tester.pump();
    expect(
      find.text('No hay datos disponibles para compartir.'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
  });
}
