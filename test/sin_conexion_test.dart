import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:turnos_claypole/admin/admin_theme.dart';
import 'package:turnos_claypole/datos.dart';
import 'package:turnos_claypole/models.dart';
import 'package:turnos_claypole/screens/hoy_screen.dart';
import 'package:turnos_claypole/screens/inicio_shell.dart';
import 'package:turnos_claypole/theme.dart';
import 'package:turnos_claypole/widgets.dart';

// Datos de prueba: nombres claramente ficticios.
const loc = Localidad(id: 'prueba', nombre: 'Localidad Prueba', orden: 1);
const farmacia = Farmacia(
  id: 'a',
  nombre: 'Farmacia Prueba A',
  direccion: 'Calle Ficticia 1',
  telefono: '1100000001',
  localidadId: 'prueba',
  lat: -34.8,
  lng: -58.33,
);

Widget app(DatosApp d, Widget home) => MaterialApp(
  theme: construirTema(),
  builder: (c, child) => DatosScope(datos: d, child: child!),
  home: home,
);

void main() {
  group('texto sin conexión', () {
    test('con fecha de la última sincronización', () {
      expect(
        textoSinConexion(DateTime(2026, 12, 2, 9, 5)),
        'Sin conexión · datos guardados el 02/12/2026 09:05',
      );
    });
    test('sin fecha', () {
      expect(
        textoSinConexion(null),
        'Sin conexión · mostrando datos guardados',
      );
    });
  });

  test('cuenta sin permisos: mensaje claro, no un error técnico', () {
    expect(
      mensajeDeError(
        Exception('[cloud_firestore/permission-denied] Missing permissions'),
      ),
      'Cuenta de solo lectura: no tiene permisos para modificar datos',
    );
    expect(
      mensajeDeError(Exception('[firebase_storage/unauthorized] User is not')),
      kSoloLectura,
    );
  });

  testWidgets('primera apertura sin internet y sin caché', (tester) async {
    final d = DatosApp.fijo(
      reloj: () => DateTime.utc(2026, 12, 5, 10),
      localidades: const [],
      localidadId: null,
      sinConexion: true,
    );
    addTearDown(d.dispose);
    await tester.pumpWidget(app(d, const InicioShell()));

    expect(
      find.text('Necesitás internet la primera vez para descargar los turnos'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('con varias localidades, arranca preguntando "¿Dónde estás?"', (
    tester,
  ) async {
    final d = DatosApp.fijo(
      reloj: () => DateTime.utc(2026, 12, 5, 10),
      localidades: const [
        loc,
        Localidad(id: 'otra', nombre: 'Otra', orden: 2),
      ],
      localidadId: null,
    );
    addTearDown(d.dispose);
    await tester.pumpWidget(app(d, const InicioShell()));
    expect(find.text('¿Dónde estás?'), findsOneWidget);
  });

  testWidgets(
    'sin conexión pero con datos guardados: banner y botones funcionan',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 3000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final d = DatosApp.fijo(
        reloj: () => DateTime.utc(2026, 12, 5, 10),
        localidades: const [loc],
        farmacias: const {'a': farmacia},
        turnos: [
          Turno(fecha: DateTime(2026, 12, 5), farmaciaIds: const ['a']),
        ],
        sinConexion: true,
        ultimaSincronizacion: DateTime(2026, 12, 4, 21, 30),
      );
      addTearDown(d.dispose);
      await tester.pumpWidget(
        app(d, Scaffold(body: HoyScreen(onVerMapa: () {}))),
      );

      expect(
        find.text('Sin conexión · datos guardados el 04/12/2026 21:30'),
        findsOneWidget,
      );
      // El banner va arriba, antes de la tarjeta de la farmacia.
      expect(
        tester.getTopLeft(find.textContaining('Sin conexión')).dy,
        lessThan(tester.getTopLeft(find.text('Farmacia Prueba A')).dy),
      );
      expect(find.text('Llamar'), findsOneWidget);
      expect(find.text('Compartir'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
