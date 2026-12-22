import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import 'admin_theme.dart';
import 'cambiar_turno_screen.dart' show unirNombres;
import 'localidad_admin.dart';

/// Asignar una o más farmacias a cada día de un mes, todo de una vez.
/// Trabaja sobre la localidad elegida en el panel.
class CargarMesScreen extends StatefulWidget {
  const CargarMesScreen({super.key});

  @override
  State<CargarMesScreen> createState() => _CargarMesScreenState();
}

class _CargarMesScreenState extends State<CargarMesScreen> {
  late DateTime _mes;
  Localidad? _localidad;
  Map<int, List<String>> _asignado = {}; // día del mes -> farmaciaIds
  Map<int, List<String>> _original = {};
  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final hoy = DateTime.now();
    _mes = DateTime(hoy.year, hoy.month);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_localidad == null) {
      _localidad = LocalidadAdmin.instancia.actual(DatosScope.of(context));
      _cargar();
    }
  }

  int get _diasDelMes => DateTime(_mes.year, _mes.month + 1, 0).day;

  List<String> _de(Map<int, List<String>> m, int dia) => m[dia] ?? const [];

  bool _cambio(int dia) =>
      !listEquals(_de(_asignado, dia), _de(_original, dia));

  bool get _hayCambios {
    for (var d = 1; d <= _diasDelMes; d++) {
      if (_cambio(d)) return true;
    }
    return false;
  }

  Future<void> _cargar() async {
    final loc = _localidad;
    if (loc == null) {
      setState(() => _cargando = false);
      return;
    }
    setState(() => _cargando = true);
    try {
      final turnos = await Repo.instancia.turnosDelMes(loc.id, _mes);
      final m = <int, List<String>>{
        for (final t in turnos.values) t.fecha.day: t.farmaciaIds,
      };
      if (!mounted) return;
      setState(() {
        _original = Map.of(m);
        _asignado = Map.of(m);
      });
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _cambiarMes(int delta) async {
    if (_hayCambios) {
      final seguir = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Cambios sin guardar'),
          content: const Text(
            'Si cambiás de mes se pierden los cambios. ¿Seguir?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Seguir'),
            ),
          ],
        ),
      );
      if (seguir != true) return;
    }
    _mes = DateTime(_mes.year, _mes.month + delta);
    _cargar();
  }

  Future<void> _guardar() async {
    final loc = _localidad;
    if (loc == null) return;
    final cambios = <DateTime, List<String>>{
      for (var d = 1; d <= _diasDelMes; d++)
        if (_cambio(d)) DateTime(_mes.year, _mes.month, d): _de(_asignado, d),
    };
    if (cambios.isEmpty) return;
    setState(() => _guardando = true);
    try {
      await Repo.instancia.guardarMes(loc.id, cambios);
      if (!mounted) return;
      setState(() => _original = Map.of(_asignado));
      avisar(context, 'Mes guardado (${cambios.length} días actualizados)');
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  /// Hoja con casillas para elegir las farmacias de un día.
  Future<void> _elegirFarmacias(int dia, List<Farmacia> farmacias) async {
    final elegidas = List.of(_de(_asignado, dia));
    final fecha = DateTime(_mes.year, _mes.month, dia);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setSheet) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(c).height * 0.8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    fechaLarga(fecha),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final f in farmacias)
                        CheckboxListTile(
                          value: elegidas.contains(f.id),
                          activeColor: AppColors.verde,
                          title: Text(f.nombre),
                          subtitle: Text(f.direccion),
                          onChanged: (_) => setSheet(
                            () => elegidas.contains(f.id)
                                ? elegidas.remove(f.id)
                                : elegidas.add(f.id),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setSheet(elegidas.clear),
                          child: const Text('Sin asignar'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.adminOscuro,
                          ),
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Listo'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true && mounted) {
      setState(() => _asignado[dia] = elegidas);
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
    final faltan = [
      for (var d = 1; d <= _diasDelMes; d++)
        if (_de(_asignado, d).isEmpty) d,
    ].length;

    return Scaffold(
      appBar: adminAppBar(
        loc == null ? 'Cargar mes' : 'Cargar mes · ${loc.nombre}',
      ),
      body: AnchoAdmin(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Mes anterior',
                    onPressed: _guardando ? null : () => _cambiarMes(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          mesAnio(_mes),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          faltan == 0
                              ? 'Todos los días asignados'
                              : 'Faltan $faltan días',
                          style: const TextStyle(color: AppColors.secundario),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Mes siguiente',
                    onPressed: _guardando ? null : () => _cambiarMes(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _cargando
                  ? const Center(child: CircularProgressIndicator())
                  : loc == null
                  ? const Center(child: Text('Primero elegí una localidad.'))
                  : farmacias.isEmpty
                  ? const Center(
                      child: Text(
                        'Primero cargá las farmacias de la localidad.',
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: _diasDelMes,
                      itemBuilder: (context, i) =>
                          _filaDia(i + 1, farmacias, datos),
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.adminOscuro,
                    ),
                    onPressed: !_hayCambios || _guardando ? null : _guardar,
                    child: _guardando
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Text('Guardar mes'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filaDia(int dia, List<Farmacia> farmacias, DatosApp datos) {
    final fecha = DateTime(_mes.year, _mes.month, dia);
    final ids = _de(_asignado, dia);
    final nombres = [
      for (final id in ids) datos.farmacias[id]?.nombre ?? 'farmacia borrada',
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _cambio(dia) ? AppColors.verde : AppColors.borde,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _guardando ? null : () => _elegirFarmacias(dia, farmacias),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    '${diaCorto(fecha)} $dia',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(
                  child: Text(
                    nombres.isEmpty ? 'Sin asignar' : unirNombres(nombres),
                    style: TextStyle(
                      color: nombres.isEmpty
                          ? AppColors.secundario
                          : AppColors.texto,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_drop_down, color: AppColors.secundario),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
