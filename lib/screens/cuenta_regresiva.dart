import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../compartir.dart' show fechaHoraLarga;
import '../datos.dart';
import '../theme.dart';
import '../turno_logic.dart';

/// "EL TURNO TERMINA EN 04 HORAS | 15 MINUTOS | 46 SEGUNDOS".
///
/// No guarda un contador que se descuenta: cada segundo recalcula el tiempo
/// restante con la hora de Argentina. Por eso no se desfasa ni se reinicia
/// mal si la pantalla se reconstruye o la app queda en segundo plano.
class CuentaRegresiva extends StatefulWidget {
  const CuentaRegresiva({super.key});

  @override
  State<CuentaRegresiva> createState() => _CuentaRegresivaState();
}

class _CuentaRegresivaState extends State<CuentaRegresiva> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    final hc = datos.horaCambio;
    final ahora = datos.horaActual();
    final vigente = fechaTurnoVigente(ahora, hc);

    // Llegó la hora de cambio: que toda la app pase al turno siguiente.
    if (!mismoDia(vigente, datos.fechaVigente)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) datos.actualizarAhora();
      });
    }

    final fin = finDeTurno(vigente, hc);
    // "viernes 13 de noviembre a las 08:00 h". Los espacios de "a las 08:00 h"
    // no se cortan (\u00A0), así la "h" nunca queda sola en otra línea.
    final f = fechaHoraLarga(fin);
    final textoFin = '${f[0].toLowerCase()}${f.substring(1)}'
        .replaceFirst(', ', ' a\u00A0las\u00A0')
        .replaceFirst(' h', '\u00A0h');
    var resta = tiempoRestante(ahora, hc);
    if (resta.isNegative) resta = Duration.zero;
    final horas = resta.inHours;
    final minutos = resta.inMinutes % 60;
    final segundos = resta.inSeconds % 60;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borde),
      ),
      child: Semantics(
        label:
            'El turno termina en $horas horas, $minutos minutos y '
            '$segundos segundos',
        excludeSemantics: true,
        child: Column(
          children: [
            const Text(
              'EL TURNO TERMINA EN',
              style: TextStyle(
                color: AppColors.secundario,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Bloque(valor: horas, etiqueta: 'HORAS'),
                const _Separador(),
                _Bloque(valor: minutos, etiqueta: 'MINUTOS'),
                const _Separador(),
                _Bloque(valor: segundos, etiqueta: 'SEGUNDOS'),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Finaliza el $textoFin',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.secundario,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bloque extends StatelessWidget {
  const _Bloque({required this.valor, required this.etiqueta});

  final int valor;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.verdeAgua,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                valor.toString().padLeft(2, '0'),
                style: const TextStyle(
                  color: AppColors.petroleo,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  // Números de ancho fijo: no "bailan" al cambiar.
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                etiqueta,
                style: const TextStyle(
                  color: AppColors.verde,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Separador extends StatelessWidget {
  const _Separador();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 36,
    margin: const EdgeInsets.symmetric(horizontal: 8),
    color: AppColors.borde,
  );
}
