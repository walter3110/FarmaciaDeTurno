import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../turno_logic.dart';
import 'admin_theme.dart';
import 'localidad_admin.dart';

class CambiarTurnoScreen extends StatefulWidget {
  const CambiarTurnoScreen({super.key});

  @override
  State<CambiarTurnoScreen> createState() => _CambiarTurnoScreenState();
}

/// "Farmacia A", "Farmacia A y Farmacia B", "A, B y C".
String unirNombres(List<String> nombres) => switch (nombres.length) {
  0 => '',
  1 => nombres.first,
  _ => '${nombres.sublist(0, nombres.length - 1).join(', ')} y ${nombres.last}',
};

/// Aviso prellenado: "Cambio de turno: hoy atiende Farmacia X".
String textoAvisoCambio(List<String> nombres, DateTime dia, bool esHoy) {
  final verbo = nombres.length > 1 ? 'atienden' : 'atiende';
  final cuando = esHoy ? 'hoy' : 'el ${fechaLarga(dia).toLowerCase()}';
  return 'Cambio de turno: $cuando $verbo ${unirNombres(nombres)}';
}

class _CambiarTurnoScreenState extends State<CambiarTurnoScreen> {
  DateTime? _dia;
  Localidad? _localidad;
  Turno? _actual;
  bool _cargandoActual = true;
  final List<String> _elegidas = [];
  final _aviso = TextEditingController();
  bool _guardando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_dia == null) {
      final datos = DatosScope.of(context);
      _dia = datos.fechaVigente; // por defecto: turno vigente
      _localidad = LocalidadAdmin.instancia.actual(datos);
      _cargarActual();
    }
  }

  @override
  void dispose() {
    _aviso.dispose();
    super.dispose();
  }

  Future<void> _cargarActual() async {
    final loc = _localidad;
    setState(() {
      _cargandoActual = true;
      _actual = null;
      _elegidas.clear();
      _aviso.clear();
    });
    if (loc == null) {
      setState(() => _cargandoActual = false);
      return;
    }
    try {
      final t = await Repo.instancia.turnoDe(loc.id, _dia!);
      if (!mounted) return;
      setState(() {
        _actual = t;
        _aviso.text = t?.aviso ?? '';
      });
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargandoActual = false);
    }
  }

  Future<void> _elegirDia() async {
    final hoy = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _dia,
      firstDate: DateTime(hoy.year - 1),
      lastDate: DateTime(hoy.year + 2),
      helpText: 'Elegí el día del turno',
      cancelText: 'Cancelar',
      confirmText: 'Elegir',
    );
    if (d == null) return;
    _dia = d;
    _cargarActual();
  }

  void _alternar(Farmacia f) {
    final datos = DatosScope.of(context);
    setState(() {
      _elegidas.contains(f.id) ? _elegidas.remove(f.id) : _elegidas.add(f.id);
      _aviso.text = _elegidas.isEmpty
          ? (_actual?.aviso ?? '')
          : textoAvisoCambio(
              [for (final id in _elegidas) datos.farmacias[id]?.nombre ?? id],
              _dia!,
              mismoDia(_dia!, datos.fechaVigente),
            );
    });
  }

  Future<void> _confirmar() async {
    final loc = _localidad;
    if (_elegidas.isEmpty || loc == null) return;
    setState(() => _guardando = true);
    try {
      await Repo.instancia.guardarTurno(
        loc.id,
        Turno(
          fecha: _dia!,
          farmaciaIds: List.of(_elegidas),
          aviso: _aviso.text.trim(),
        ),
      );
      if (!mounted) return;
      avisar(context, 'Turno actualizado en la app');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    final loc = _localidad;
    final farmacias = [
      for (final f in datos.farmacias.values)
        if (f.localidadId == loc?.id) f,
    ];
    final anteriores = [
      for (final id in _actual?.farmaciaIds ?? const <String>[])
        datos.farmacias[id]?.nombre ?? 'farmacia borrada',
    ];

    return Scaffold(
      appBar: adminAppBar(
        loc == null ? 'Cambiar turno' : 'Cambiar turno · ${loc.nombre}',
      ),
      body: AnchoAdmin(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Día', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: _elegirDia,
              icon: const Icon(Icons.event),
              label: Text(
                '${fechaLarga(_dia!)} de ${_dia!.year}'
                '${mismoDia(_dia!, datos.fechaVigente) ? ' (vigente)' : ''}',
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFECEFED),
                borderRadius: BorderRadius.circular(14),
              ),
              child: _cargandoActual
                  ? const Text('Buscando...')
                  : Text(
                      anteriores.isEmpty
                          ? 'Ese día no tiene turno cargado.'
                          : 'Estaba de turno: ${unirNombres(anteriores)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
            ),
            const SizedBox(height: 18),
            const Text(
              'La reemplaza',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 2, bottom: 6),
              child: Text(
                'Podés elegir una o más farmacias.',
                style: TextStyle(color: AppColors.secundario),
              ),
            ),
            if (farmacias.isEmpty)
              const Text(
                'No hay farmacias cargadas en esta localidad.',
                style: TextStyle(color: AppColors.secundario),
              ),
            for (final f in farmacias)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: CheckboxListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  value: _elegidas.contains(f.id),
                  activeColor: AppColors.verde,
                  title: Text(
                    f.nombre,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(f.direccion),
                  onChanged: (_) => _alternar(f),
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _aviso,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Aviso para los vecinos (opcional)',
                helperText: 'Se muestra arriba de la tarjeta. Dejalo vacío para no mostrar nada.',
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.adminOscuro,
              ),
              onPressed: _elegidas.isEmpty || _guardando ? null : _confirmar,
              child: _guardando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Confirmar cambio'),
            ),
          ],
        ),
      ),
    );
  }
}
