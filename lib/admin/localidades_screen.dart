import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';
import 'admin_theme.dart';

/// Crear o editar localidades: nombre, orden y si está activa.
class LocalidadesScreen extends StatelessWidget {
  const LocalidadesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    return Scaffold(
      appBar: adminAppBar('Localidades'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.adminOscuro,
        foregroundColor: Colors.white,
        onPressed: () => _editar(context, datos, null),
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
      ),
      body: AnchoAdmin(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            const Text(
              'Solo las localidades activas aparecen en la app. El orden define '
              'cómo se listan en "¿Dónde estás?".',
              style: TextStyle(color: AppColors.secundario),
            ),
            const SizedBox(height: 14),
            if (datos.localidades.isEmpty)
              const Tarjeta(child: Text('Todavía no hay localidades.')),
            for (final l in datos.localidades) ...[
              Tarjeta(
                onTap: () => _editar(context, datos, l),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text(
                        '${l.orden}',
                        style: const TextStyle(
                          color: AppColors.secundario,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.nombre,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            l.id,
                            style: const TextStyle(
                              color: AppColors.secundario,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    l.activa
                        ? const ChipEstado(texto: 'Activa')
                        : const ChipEstado(
                            texto: 'Inactiva',
                            fondo: Color(0xFFECEFED),
                            color: AppColors.secundario,
                          ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _editar(
    BuildContext context,
    DatosApp datos,
    Localidad? localidad,
  ) async {
    final siguienteOrden = datos.localidades.isEmpty
        ? 1
        : datos.localidades
                  .map((l) => l.orden)
                  .reduce((a, b) => a > b ? a : b) +
              1;
    await showDialog<void>(
      context: context,
      builder: (_) =>
          _DialogoLocalidad(localidad: localidad, ordenNuevo: siguienteOrden),
    );
  }
}

class _DialogoLocalidad extends StatefulWidget {
  const _DialogoLocalidad({required this.localidad, required this.ordenNuevo});

  final Localidad? localidad;
  final int ordenNuevo;

  @override
  State<_DialogoLocalidad> createState() => _DialogoLocalidadState();
}

class _DialogoLocalidadState extends State<_DialogoLocalidad> {
  final _form = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.localidad?.nombre);
  late final _orden = TextEditingController(
    text: '${widget.localidad?.orden ?? widget.ordenNuevo}',
  );
  late bool _activa = widget.localidad?.activa ?? true;
  bool _guardando = false;

  bool get _esNueva => widget.localidad == null;

  @override
  void dispose() {
    _nombre.dispose();
    _orden.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final nombre = _nombre.text.trim();
    final id = widget.localidad?.id ?? idDeNombre(nombre);
    setState(() => _guardando = true);
    try {
      if (_esNueva && await Repo.instancia.existeLocalidad(id)) {
        if (mounted) {
          avisar(context, 'Ya existe una localidad "$id".', error: true);
        }
        return;
      }
      await Repo.instancia.guardarLocalidad(
        Localidad(
          id: id,
          nombre: nombre,
          orden: int.parse(_orden.text.trim()),
          activa: _activa,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_esNueva ? 'Nueva localidad' : 'Editar localidad'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: (v) =>
                  idDeNombre(v ?? '').isEmpty ? 'Poné el nombre' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _orden,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Orden'),
              validator: (v) =>
                  int.tryParse(v?.trim() ?? '') == null ? 'Un número' : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Activa'),
              subtitle: const Text('Se muestra en la app'),
              value: _activa,
              onChanged: (v) => setState(() => _activa = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.adminOscuro),
          onPressed: _guardando ? null : _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
