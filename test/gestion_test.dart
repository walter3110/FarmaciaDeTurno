import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:turnos_claypole/admin/gestion_screen.dart';
import 'package:turnos_claypole/gestion.dart';
import 'package:turnos_claypole/models.dart';
import 'package:turnos_claypole/theme.dart';

// Datos de prueba: nombres claramente ficticios.
const a = Farmacia(id: 'a', nombre: 'Farmacia Prueba A', direccion: 'Calle 1');
const b = Farmacia(id: 'b', nombre: 'Farmacia Prueba B', direccion: 'Calle 2');
const c = Farmacia(id: 'c', nombre: 'Farmacia Prueba C', direccion: 'Calle 3');
const d = Farmacia(id: 'd', nombre: 'Farmacia Prueba D', direccion: 'Calle 4');

final hoy = DateTime(2026, 12, 22); // martes

void main() {
  group('estados', () {
    test('se guardan con un id fijo y se leen igual', () {
      for (final e in EstadoComercial.values) {
        expect(EstadoComercial.desdeId(e.id), e);
      }
    });
    test('un id desconocido o vacío es "Sin visitar"', () {
      expect(EstadoComercial.desdeId(null), EstadoComercial.sinVisitar);
      expect(EstadoComercial.desdeId('otro'), EstadoComercial.sinVisitar);
    });
  });

  group('ficha comercial', () {
    test('ida y vuelta por Firestore', () {
      final f = FichaComercial(
        farmaciaId: 'a',
        estado: EstadoComercial.interesada,
        contactoNombre: 'Persona Prueba',
        contactoTelefono: '1100000000',
        proximaVisita: DateTime(2026, 12, 23),
        ultimaVisita: DateTime(2026, 12, 20),
      );
      final m = f.toMap();
      expect(m['proximaVisita'], '2026-12-23');
      final g = FichaComercial.desdeMapa('a', m);
      expect(g.estado, EstadoComercial.interesada);
      expect(g.contactoNombre, 'Persona Prueba');
      expect(g.proximaVisita, DateTime(2026, 12, 23));
      expect(g.ultimaVisita, DateTime(2026, 12, 20));
    });
    test('sin datos: sin visitar y sin fechas', () {
      final f = FichaComercial.desdeMapa('x', {'proximaVisita': ''});
      expect(f.estado, EstadoComercial.sinVisitar);
      expect(f.proximaVisita, isNull);
    });
    test('copiar puede borrar la próxima visita', () {
      final f = FichaComercial(
        farmaciaId: 'a',
        proximaVisita: DateTime(2026, 12, 23),
      );
      expect(f.copiar(sinProximaVisita: true).proximaVisita, isNull);
      expect(f.copiar().proximaVisita, DateTime(2026, 12, 23));
    });
    test('las farmacias sin ficha cuentan como "Sin visitar"', () {
      final fichas = fichasDe(
        const [a, b],
        {
          'a': const FichaComercial(
            farmaciaId: 'a',
            estado: EstadoComercial.cartelPegado,
          ),
        },
      );
      final cuenta = contarPorEstado(fichas);
      expect(cuenta[EstadoComercial.cartelPegado], 1);
      expect(cuenta[EstadoComercial.sinVisitar], 1);
      expect(cuenta[EstadoComercial.destacadaPaga], 0);
    });
  });

  group('agenda', () {
    FichaComercial conVisita(String id, DateTime? f) =>
        FichaComercial(farmaciaId: id, proximaVisita: f);

    test('agrupa en atrasadas, hoy, esta semana y más adelante', () {
      final ag = armarAgenda([
        conVisita('a', DateTime(2026, 12, 20)), // atrasada
        conVisita('b', DateTime(2026, 12, 22)), // hoy
        conVisita('c', DateTime(2026, 12, 29)), // justo 7 días: semana
        conVisita('d', DateTime(2026, 12, 30)), // más adelante
        conVisita('e', null), // sin fecha: no aparece
        conVisita('f', DateTime(2026, 12, 24)), // semana
      ], hoy);
      expect(ag.atrasadas.map((f) => f.farmaciaId), ['a']);
      expect(ag.hoy.map((f) => f.farmaciaId), ['b']);
      expect(ag.estaSemana.map((f) => f.farmaciaId), ['f', 'c']);
      expect(ag.masAdelante.map((f) => f.farmaciaId), ['d']);
      expect(ag.vacia, isFalse);
    });

    test('pasa bien el fin de año', () {
      final ag = armarAgenda([
        conVisita('a', DateTime(2027, 1, 2)),
      ], DateTime(2026, 12, 30));
      expect(ag.estaSemana.length, 1);
    });

    test('cómo se escribe cuándo es la visita', () {
      expect(cuandoVisita(DateTime(2026, 12, 22), hoy), 'hoy');
      expect(cuandoVisita(DateTime(2026, 12, 23), hoy), 'mañana');
      expect(cuandoVisita(DateTime(2026, 12, 21), hoy), 'ayer');
      expect(cuandoVisita(DateTime(2026, 12, 26), hoy), 'sáb 26/12');
    });
  });

  testWidgets('pantalla de gestión: agenda, estados y filtro', (tester) async {
    tester.view.physicalSize = const Size(1000, 3200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    EstadoComercial? filtro;
    final fichas = {
      'a': FichaComercial(
        farmaciaId: 'a',
        estado: EstadoComercial.interesada,
        proximaVisita: DateTime(2026, 12, 20),
        contactoNombre: 'Persona Prueba',
      ),
      'b': FichaComercial(
        farmaciaId: 'b',
        estado: EstadoComercial.cartelPegado,
        proximaVisita: DateTime(2026, 12, 22),
      ),
      'c': const FichaComercial(
        farmaciaId: 'c',
        estado: EstadoComercial.destacadaPaga,
      ),
    };

    Future<void> dibujar() => tester.pumpWidget(
      MaterialApp(
        theme: construirTema(),
        home: Scaffold(
          body: GestionContenido(
            farmacias: const [a, b, c, d],
            fichas: fichas,
            hoy: hoy,
            filtro: filtro,
            onFiltro: (e) => filtro = e,
            onAbrir: (_) {},
          ),
        ),
      ),
    );

    await dibujar();
    expect(find.text('Agenda de visitas'), findsOneWidget);
    expect(find.text('Atrasadas (1)'), findsOneWidget);
    expect(find.text('Hoy (1)'), findsOneWidget);
    expect(find.text('Todas (4)'), findsOneWidget);
    expect(find.text('Sin visitar (1)'), findsOneWidget); // D, sin ficha
    expect(find.text('Destacada (paga) (1)'), findsOneWidget);
    expect(find.textContaining('Contacto: Persona Prueba'), findsOneWidget);

    // Filtrar por "Destacada (paga)": queda solo C en la lista.
    await tester.tap(find.text('Destacada (paga) (1)'));
    expect(filtro, EstadoComercial.destacadaPaga);
    await dibujar();
    expect(find.text('Farmacia Prueba D'), findsNothing);
    expect(find.text('Farmacia Prueba C'), findsOneWidget);
  });
}
