import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import 'admin_theme.dart';

/// Asignar una farmacia a cada día de un mes, todo de una vez.
class CargarMesScreen extends StatefulWidget {
  const CargarMesScreen({super.key});

  @override
  State<CargarMesScreen> createState() => _CargarMesScreenState();
}

class _CargarMesScreenState extends State<CargarMesScreen> {
  late DateTime _mes;
  Map<int, String?> _asignado = {}; // día del mes -> farmaciaId
  Map<int, String?> _original = {};
  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final hoy = DateTime.now();
    _mes = DateTime(hoy.year, hoy.month);
    _cargar();
  }

  int get _diasDelMes => DateTime(_mes.year, _mes.month + 1, 0).day;

  bool get _hayCambios {
    for (var d = 1; d <= _diasDelMes; d++) {
      if (_asignado[d] != _original[d]) return true;
    }
    return false;
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final turnos = await Repo.instancia.turnosDelMes(_mes);
      final m = <int, String?>{
        for (final t in turnos.values) t.fecha.day: t.farmaciaId,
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
    final cambios = <DateTime, String?>{};
    for (var d = 1; d <= _diasDelMes; d++) {
      if (_asignado[d] != _original[d]) {
        cambios[DateTime(_mes.year, _mes.month, d)] = _asignado[d];
      }
    }
    if (cambios.isEmpty) return;
    setState(() => _guardando = true);
    try {
      await Repo.instancia.guardarMes(cambios);
      if (!mounted) return;
      setState(() => _original = Map.of(_asignado));
      avisar(context, 'Mes guardado (${cambios.length} días actualizados)');
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final farmacias = DatosScope.of(context).farmacias.values.toList();
    final faltan = [
      for (var d = 1; d <= _diasDelMes; d++)
        if (_asignado[d] == null) d,
    ].length;

    return Scaffold(
      appBar: adminAppBar('Cargar mes'),
      body: Column(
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
                : farmacias.isEmpty
                ? const Center(child: Text('Primero cargá las farmacias.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: _diasDelMes,
                    itemBuilder: (context, i) => _filaDia(i + 1, farmacias),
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
    );
  }

  Widget _filaDia(int dia, List<Farmacia> farmacias) {
    final fecha = DateTime(_mes.year, _mes.month, dia);
    final valor = _asignado[dia];
    final existe = valor == null || farmacias.any((f) => f.id == valor);
    final cambiado = _asignado[dia] != _original[dia];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.only(left: 12, right: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cambiado ? AppColors.verde : AppColors.borde),
      ),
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
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                isExpanded: true,
                value: existe ? valor : null,
                hint: const Text('Sin asignar'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'Sin asignar',
                      style: TextStyle(color: AppColors.secundario),
                    ),
                  ),
                  for (final f in farmacias)
                    DropdownMenuItem<String?>(
                      value: f.id,
                      child: Text(f.nombre, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() => _asignado[dia] = v),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
