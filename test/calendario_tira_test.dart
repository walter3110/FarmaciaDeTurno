import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:turnos_claypole/screens/calendario_screen.dart';
import 'package:turnos_claypole/theme.dart';

void main() {
  final dias = [for (var d = 1; d <= 30; d++) DateTime(2026, 11, d)];

  for (final escala in [1.0, 1.3, 2.0]) {
    testWidgets('la tira de días no se corta con letra al ${escala * 100}%', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = escala;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      DateTime? tocado;
      await tester.pumpWidget(
        MaterialApp(
          theme: construirTema(),
          home: Scaffold(
            body: Column(
              children: [
                TiraDias(
                  dias: dias,
                  seleccionado: DateTime(2026, 11, 14),
                  onSeleccionar: (d) => tocado = d,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sin desbordes (si los hubiera, el test falla con una excepción).
      expect(tester.takeException(), isNull);
      // El día elegido (14) queda visible en pantalla.
      expect(find.text('14').hitTestable(), findsOneWidget);
      await tester.tap(find.text('14'));
      expect(tocado, DateTime(2026, 11, 14));
    });
  }
}
