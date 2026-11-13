import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../turno_logic.dart';
import 'admin_theme.dart';

class CambiarTurnoScreen extends StatefulWidget {
  const CambiarTurnoScreen({super.key});

  @override
  State<CambiarTurnoScreen> createState() => _CambiarTurnoScreenState();
}

class _CambiarTurnoScreenState extends State<CambiarTurnoScreen> {
  DateTime? _dia;
  Turno? _actual;
  bool _cargandoActual = true;
  String? _elegida;
  final _aviso = TextEditingController();
  bool _guardando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_dia == null) {
      _dia = DatosScope.of(context).fechaVigente; // por defecto: turno vigente
      _cargarActual();
    }
  }

  @override
  void dispose() {
    _aviso.dispose();
    super.dispose();
  }

  Future<void> _cargarActual() async {
    setState(() {
      _cargandoActual = true;
      _actual = null;
      _elegida = null;
      _aviso.clear();
    });
    try {
      final t = await Repo.instancia.turnoDe(_dia!);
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

  void _elegir(Farmacia f) {
    setState(() {
      _elegida = f.id;
      final esVigente = mismoDia(_dia!, DatosScope.of(context).fechaVigente);
      _aviso.text = esVigente
          ? 'Cambio de turno: hoy atiende ${f.nombre}'
          : 'Cambio de turno: el ${fechaLarga(_dia!).toLowerCase()} atiende ${f.nombre}';
    });
  }

  Future<void> _confirmar() async {
    if (_elegida == null) return;
    setState(() => _guardando = true);
    try {
      await Repo.instancia.guardarTurno(
        Turno(fecha: _dia!, farmaciaId: _elegida!, aviso: _aviso.text.trim()),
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
    final farmacias = datos.farmacias.values.toList();
    final anterior = _actual == null
        ? null
        : datos.farmacias[_actual!.farmaciaId];

    return Scaffold(
      appBar: adminAppBar('Cambiar turno'),
      body: ListView(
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
                    _actual == null
                        ? 'Ese día no tiene turno cargado.'
                        : 'Estaba de turno: ${anterior?.nombre ?? 'farmacia borrada'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
          ),
          const SizedBox(height: 18),
          const Text(
            'La reemplaza',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (farmacias.isEmpty)
            const Text(
              'No hay farmacias cargadas.',
              style: TextStyle(color: AppColors.secundario),
            ),
          for (final f in farmacias)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                minTileHeight: 56,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                selected: _elegida == f.id,
                selectedColor: AppColors.verde,
                title: Text(
                  f.nombre,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(f.direccion),
                trailing: Icon(
                  _elegida == f.id ? Icons.check_circle : Icons.circle_outlined,
                  color: _elegida == f.id ? AppColors.verde : AppColors.borde,
                ),
                onTap: () => _elegir(f),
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
            onPressed: _elegida == null || _guardando ? null : _confirmar,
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
    );
  }
}
