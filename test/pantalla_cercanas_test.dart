import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:turnos_claypole/datos.dart';
import 'package:turnos_claypole/models.dart';
import 'package:turnos_claypole/screens/cercanas_screen.dart';
import 'package:turnos_claypole/theme.dart';
import 'package:turnos_claypole/ubicacion.dart';

// Datos de prueba: nombres claramente ficticios.
const horarioComun = {
  'lun': '08:30-13:00, 16:30-20:30',
  'mar': '08:30-13:00, 16:30-20:30',
  'mie': '08:30-13:00, 16:30-20:30',
  'jue': '08:30-13:00, 16:30-20:30',
  'vie': '08:30-13:00, 16:30-20:30',
  'sab': '09:00-13:00',
  'dom': '',
};

const cerca = Farmacia(
  id: 'cerca',
  nombre: 'Farmacia Prueba Cerca',
  direccion: 'Calle Ficticia 1',
  telefono: '1100000001',
  lat: -34.8005,
  lng: -58.3300,
  horario: horarioComun,
);
const media = Farmacia(
  id: 'media',
  nombre: 'Farmacia Prueba Media',
  direccion: 'Calle Ficticia 2',
  lat: -34.8050,
  lng: -58.3300,
  horario: horarioComun,
);
const lejosDeTurno = Farmacia(
  id: 'turno',
  nombre: 'Farmacia Prueba De Turno',
  direccion: 'Calle Ficticia 3',
  lat: -34.8200,
  lng: -58.3300,
);
const sinHorario = Farmacia(
  id: 'sin',
  nombre: 'Farmacia Prueba Sin Horario',
  direccion: 'Calle Ficticia 4',
  lat: -34.8010,
  lng: -58.3300,
);

Future<DatosApp> abrir(WidgetTester tester, DateTime ahora) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  Ubicacion.instancia.fijarParaPruebas(-34.8000, -58.3300);
  addTearDown(() => Ubicacion.instancia.fijarParaPruebas(null, null));
  final datos = DatosApp.fijo(
    reloj: () => ahora,
    farmacias: {
      for (final f in [cerca, media, lejosDeTurno, sinHorario]) f.id: f,
    },
    turnos: [
      Turno(fecha: DateTime(2026, 11, 15), farmaciaIds: ['turno']),
      Turno(fecha: DateTime(2026, 11, 16), farmaciaIds: ['turno']),
    ],
  );
  addTearDown(datos.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: construirTema(),
      builder: (c, child) => DatosScope(datos: datos, child: child!),
      home: const CercanasScreen(),
    ),
  );
  await tester.pump();
  return datos;
}

void main() {
  testWidgets('por defecto muestra TODAS las farmacias cargadas', (
    tester,
  ) async {
    await abrir(tester, DateTime.utc(2026, 11, 16, 10));

    // Todas, no solo la de turno (también la que no tiene horario cargado).
    for (final n in [
      'Farmacia Prueba Cerca',
      'Farmacia Prueba Media',
      'Farmacia Prueba De Turno',
      'Farmacia Prueba Sin Horario',
    ]) {
      expect(find.text(n), findsOneWidget);
    }
    expect(find.textContaining('Abierta · cierra 13:00'), findsNWidgets(2));
    expect(find.textContaining('DE TURNO · 24 horas'), findsOneWidget);
    expect(find.textContaining('Horario sin cargar'), findsOneWidget);

    // Orden: primero las abiertas por distancia: cerca (55 m), media
    // (560 m), de turno (2,2 km); después el resto (sin horario, 110 m).
    final y = [
      'Farmacia Prueba Cerca',
      'Farmacia Prueba Media',
      'Farmacia Prueba De Turno',
      'Farmacia Prueba Sin Horario',
    ].map((t) => tester.getTopLeft(find.text(t)).dy).toList();
    expect(y[0] < y[1] && y[1] < y[2] && y[2] < y[3], isTrue);
    expect(find.text('60 m'), findsOneWidget);

    // Con "Solo abiertas ahora" se oculta la que no tiene horario.
    await tester.tap(find.text('Solo abiertas ahora'));
    await tester.pumpAndSettle();
    expect(find.text('Farmacia Prueba Sin Horario'), findsNothing);
    expect(find.text('Ver 1 farmacia cerrada o sin horario'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a la noche la de turno va primera; el filtro deja solo esa', (
    tester,
  ) async {
    await abrir(tester, DateTime.utc(2026, 11, 16, 23));

    expect(find.text('Farmacia Prueba Cerca'), findsOneWidget);
    expect(
      find.textContaining('Cerrada · abre mañana 08:30'),
      findsNWidgets(2),
    );
    // La de turno (la única abierta) queda primera aunque esté más lejos.
    expect(
      tester.getTopLeft(find.text('Farmacia Prueba De Turno')).dy,
      lessThan(tester.getTopLeft(find.text('Farmacia Prueba Cerca')).dy),
    );

    await tester.tap(find.text('Solo abiertas ahora'));
    await tester.pumpAndSettle();
    expect(find.text('Farmacia Prueba De Turno'), findsOneWidget);
    expect(find.text('Farmacia Prueba Cerca'), findsNothing);
    expect(find.text('Ver 3 farmacias cerradas o sin horario'), findsOneWidget);

    await tester.tap(find.text('Ver 3 farmacias cerradas o sin horario'));
    await tester.pumpAndSettle();
    expect(find.text('Farmacia Prueba Cerca'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('sin permiso de ubicación pide permitirla', (tester) async {
    await abrir(tester, DateTime.utc(2026, 11, 16, 10));
    Ubicacion.instancia.fijarParaPruebas(null, null);
    await tester.pump();
    expect(find.text('Necesitamos tu ubicación'), findsOneWidget);
    expect(find.text('Permitir ubicación'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
