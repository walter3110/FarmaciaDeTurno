import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../horario.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../datos.dart';
import 'admin_theme.dart';
import 'localidad_admin.dart';

class EditarFarmaciaScreen extends StatefulWidget {
  const EditarFarmaciaScreen({super.key, this.farmacia});

  /// null = farmacia nueva.
  final Farmacia? farmacia;

  @override
  State<EditarFarmaciaScreen> createState() => _EditarFarmaciaScreenState();
}

class _EditarFarmaciaScreenState extends State<EditarFarmaciaScreen> {
  final _form = GlobalKey<FormState>();
  late final String _id;
  late final _nombre = TextEditingController(text: widget.farmacia?.nombre);
  late final _direccion = TextEditingController(
    text: widget.farmacia?.direccion,
  );
  late final _telefono = TextEditingController(text: widget.farmacia?.telefono);
  late final _whatsapp = TextEditingController(text: widget.farmacia?.whatsapp);
  late final _lat = TextEditingController(
    text: widget.farmacia?.lat?.toString(),
  );
  late final _lng = TextEditingController(
    text: widget.farmacia?.lng?.toString(),
  );
  final _nuevoServicio = TextEditingController();
  late final _horario = [
    for (final d in diasHorario)
      TextEditingController(text: widget.farmacia?.horario[d] ?? ''),
  ];
  late bool _destacada = widget.farmacia?.destacada ?? false;
  String? _localidadId;
  late final List<String> _servicios = [...?widget.farmacia?.servicios];
  late final String? _fotoUrl = widget.farmacia?.fotoUrl;
  Uint8List? _fotoNueva;
  bool _guardando = false;

  bool get _esNueva => widget.farmacia == null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_localidadId != null) return;
    // La de la farmacia si es válida; si no, la elegida en el panel.
    final datos = DatosScope.of(context);
    final propia = widget.farmacia?.localidadId;
    _localidadId = datos.localidades.any((l) => l.id == propia)
        ? propia
        : LocalidadAdmin.instancia.actual(datos)?.id;
  }

  @override
  void initState() {
    super.initState();
    _id = widget.farmacia?.id ?? Repo.instancia.nuevoIdFarmacia();
    _lat.addListener(_separarCoordenadasPegadas);
  }

  @override
  void dispose() {
    for (final c in [
      _nombre,
      _direccion,
      _telefono,
      _whatsapp,
      _lat,
      _lng,
      _nuevoServicio,
      ..._horario,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Todos vacíos = horario sin cargar ({}). Si hay alguno, se guardan los 7
  /// días (vacío = cerrado ese día).
  Map<String, String> _horarioParaGuardar() {
    if (_horario.every((c) => c.text.trim().isEmpty)) return const {};
    return {
      for (var i = 0; i < 7; i++) diasHorario[i]: _horario[i].text.trim(),
    };
  }

  /// Copia el horario del lunes a martes, miércoles, jueves y viernes.
  void _copiarLunesASemana() {
    setState(() {
      for (var i = 1; i <= 4; i++) {
        _horario[i].text = _horario[0].text;
      }
    });
  }

  /// Si pegan "-34.80, -58.33" en latitud, lo reparte en los dos campos.
  void _separarCoordenadasPegadas() {
    final m = RegExp(r'^\s*(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)\s*$')
        .firstMatch(_lat.text);
    if (m != null) {
      _lat.text = m.group(1)!;
      _lng.text = m.group(2)!;
    }
  }

  Future<void> _elegirFoto(ImageSource origen) async {
    try {
      final x = await ImagePicker().pickImage(
        source: origen,
        maxWidth: 1280, // comprime a ~1280 px de ancho
        imageQuality: 80,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (bytes.lengthInBytes > 2 * 1024 * 1024) {
        if (mounted) {
          avisar(
            context,
            'La foto pesa más de 2 MB. Probá con otra.',
            error: true,
          );
        }
        return;
      }
      setState(() => _fotoNueva = bytes);
    } catch (e) {
      if (mounted) {
        avisar(
          context,
          'No se pudo abrir la cámara o la galería.',
          error: true,
        );
      }
    }
  }

  double? _num(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  String? _validarCoord(String? v, double max) {
    if (v == null || v.trim().isEmpty) return null; // opcional
    final n = _num(v);
    if (n == null || n.abs() > max) return 'Número inválido';
    return null;
  }

  void _agregarServicio() {
    final s = _nuevoServicio.text.trim();
    if (s.isEmpty || _servicios.contains(s)) return;
    setState(() {
      _servicios.add(s);
      _nuevoServicio.clear();
    });
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final lat = _num(_lat.text);
    final lng = _num(_lng.text);
    if ((lat == null) != (lng == null)) {
      avisar(
        context,
        'Completá latitud y longitud, o dejá las dos vacías.',
        error: true,
      );
      return;
    }
    setState(() => _guardando = true);
    try {
      var url = _fotoUrl;
      if (_fotoNueva != null) {
        url = await Repo.instancia.subirFotoFrente(_id, _fotoNueva!);
      }
      await Repo.instancia.guardarFarmacia(
        Farmacia(
          id: _id,
          localidadId: _localidadId!,
          nombre: _nombre.text.trim(),
          direccion: _direccion.text.trim(),
          telefono: _telefono.text.trim(),
          whatsapp: _whatsapp.text.replaceAll(RegExp(r'[^0-9]'), ''),
          lat: lat,
          lng: lng,
          destacada: _destacada,
          fotoUrl: url,
          servicios: _servicios,
          horario: _horarioParaGuardar(),
        ),
      );
      if (!mounted) return;
      avisar(context, 'Cambios guardados');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _borrar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Borrar farmacia'),
        content: Text(
          '¿Seguro que querés borrar "${widget.farmacia!.nombre}"? '
          'Los turnos asignados a esta farmacia van a quedar sin farmacia.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await Repo.instancia.borrarFarmacia(_id);
      if (!mounted) return;
      avisar(context, 'Farmacia borrada');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget foto;
    if (_fotoNueva != null) {
      foto = Image.memory(_fotoNueva!, fit: BoxFit.cover);
    } else if ((_fotoUrl ?? '').isNotEmpty) {
      foto = Image.network(_fotoUrl!, fit: BoxFit.cover);
    } else {
      foto = const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add_a_photo_outlined,
              size: 36,
              color: AppColors.secundario,
            ),
            SizedBox(height: 6),
            Text(
              'Sin foto del frente',
              style: TextStyle(color: AppColors.secundario),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: adminAppBar(
        _esNueva ? 'Nueva farmacia' : 'Editar farmacia',
        actions: [
          if (!_esNueva)
            IconButton(
              tooltip: 'Borrar farmacia',
              onPressed: _guardando ? null : _borrar,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: AnchoAdmin(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 180,
                  color: AppColors.verdeClaro,
                  child: foto,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _elegirFoto(ImageSource.camera),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Sacar foto'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _elegirFoto(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Galería'),
                    ),
                  ),
                ],
              ),
              if (!_destacada)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'La foto solo se muestra en la app con el plan destacado.',
                    style: TextStyle(color: AppColors.secundario, fontSize: 13),
                  ),
                ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Plan destacado',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Muestra foto, sello, servicios y WhatsApp',
                ),
                value: _destacada,
                onChanged: (v) => setState(() => _destacada = v),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nombre,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Poné el nombre' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _localidadId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Localidad'),
                items: [
                  for (final l in DatosScope.of(context).localidades)
                    DropdownMenuItem(value: l.id, child: Text(l.nombre)),
                ],
                onChanged: (v) => setState(() => _localidadId = v),
                validator: (v) => v == null ? 'Elegí la localidad' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _direccion,
                decoration: const InputDecoration(labelText: 'Dirección'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Poné la dirección' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telefono,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Teléfono'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _whatsapp,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'WhatsApp',
                  helperText:
                      'Con código de país, sin espacios. Ej.: 5491123456789',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _lat,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Latitud'),
                      validator: (v) => _validarCoord(v, 90),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _lng,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Longitud'),
                      validator: (v) => _validarCoord(v, 180),
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'En Google Maps, mantené presionado el lugar y copiá las '
                  'coordenadas. Podés pegarlas juntas en "Latitud".',
                  style: TextStyle(color: AppColors.secundario, fontSize: 13),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Horario de atención',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4, bottom: 10),
                child: Text(
                  'Ej.: 08:30-20:30, o cortado 08:30-13:00, 16:30-20:30. '
                  'Vacío = cerrado ese día. Si dejás todo vacío, la app muestra '
                  '"Horario sin cargar".',
                  style: TextStyle(color: AppColors.secundario, fontSize: 13),
                ),
              ),
              for (var i = 0; i < 7; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextFormField(
                    controller: _horario[i],
                    keyboardType: TextInputType.text,
                    decoration: InputDecoration(
                      labelText: nombresDiasHorario[i],
                      hintText: i == 6 ? 'Cerrado' : '08:30-20:30',
                    ),
                    validator: (v) => validarTextoHorario(v ?? ''),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _copiarLunesASemana,
                  icon: const Icon(Icons.content_copy, size: 18),
                  label: const Text('Copiar el lunes de martes a viernes'),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Servicios',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in _servicios)
                    InputChip(
                      label: Text(s),
                      onDeleted: () => setState(() => _servicios.remove(s)),
                      deleteButtonTooltipMessage: 'Quitar',
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nuevoServicio,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _agregarServicio(),
                      decoration: const InputDecoration(
                        hintText: 'Ej.: Vacunación, Obras sociales',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Agregar servicio',
                    onPressed: _agregarServicio,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.adminOscuro,
                ),
                onPressed: _guardando ? null : _guardar,
                child: _guardando
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Guardar cambios'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
