import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../datos.dart';
import '../gestion.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../turno_logic.dart';
import '../widgets.dart';
import 'admin_theme.dart';
import 'localidad_admin.dart';

/// Colores de cada estado comercial (fondo, texto).
(Color, Color) coloresEstado(EstadoComercial e) => switch (e) {
  EstadoComercial.sinVisitar => (const Color(0xFFECEFED), AppColors.secundario),
  EstadoComercial.cartelPegado => (AppColors.verdeAgua, AppColors.petroleo),
  EstadoComercial.interesada => (AppColors.aviso, AppColors.avisoTexto),
  EstadoComercial.destacadaGratis => (
    const Color(0xFFFBF0DC),
    AppColors.destacada,
  ),
  EstadoComercial.destacadaPaga => (AppColors.verde, Colors.white),
  EstadoComercial.noInteresa => (const Color(0xFFF6E3E1), AppColors.error),
};

class ChipComercial extends StatelessWidget {
  const ChipComercial(this.estado, {super.key});

  final EstadoComercial estado;

  @override
  Widget build(BuildContext context) {
    final (fondo, color) = coloresEstado(estado);
    return ChipEstado(texto: estado.nombre, fondo: fondo, color: color);
  }
}

/// "hoy", "mañana" o "jue 3".
String cuandoVisita(DateTime f, DateTime hoy) {
  final h = DateTime(hoy.year, hoy.month, hoy.day);
  final d = DateTime(f.year, f.month, f.day);
  if (d == h) return 'hoy';
  if (d == DateTime(h.year, h.month, h.day + 1)) return 'mañana';
  if (d == DateTime(h.year, h.month, h.day - 1)) return 'ayer';
  return '${diaCortoMinuscula(d)} ${d.day}/${d.month}';
}

DateTime _hoy() => soloFecha(ahoraArgentina());

/// Panel > "Gestión comercial": agenda de visitas, estados y lista de
/// farmacias de la localidad elegida en el panel. Privado: solo admin.
class GestionScreen extends StatefulWidget {
  const GestionScreen({super.key});

  @override
  State<GestionScreen> createState() => _GestionScreenState();
}

class _GestionScreenState extends State<GestionScreen> {
  final _stream = Repo.instancia.fichasComerciales();
  EstadoComercial? _filtro;

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    final loc = LocalidadAdmin.instancia.actual(datos);
    final farmacias = [
      for (final f in datos.farmacias.values)
        if (f.localidadId == loc?.id) f,
    ]..sort((a, b) => a.nombre.compareTo(b.nombre));

    return Scaffold(
      appBar: adminAppBar(
        loc == null ? 'Gestión comercial' : 'Gestión · ${loc.nombre}',
      ),
      body: StreamBuilder<Map<String, FichaComercial>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return EstadoMensaje(
              icono: Icons.lock_outline,
              titulo: 'No se pudo abrir la gestión',
              texto: mensajeDeError(snap.error!),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return GestionContenido(
            farmacias: farmacias,
            fichas: snap.data!,
            hoy: _hoy(),
            filtro: _filtro,
            onFiltro: (e) => setState(() => _filtro = e),
            onAbrir: (f) => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => FichaComercialScreen(farmacia: f),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// El contenido de la pantalla de gestión, separado para probarlo sin
/// Firebase.
class GestionContenido extends StatelessWidget {
  const GestionContenido({
    super.key,
    required this.farmacias,
    required this.fichas,
    required this.hoy,
    required this.filtro,
    required this.onFiltro,
    required this.onAbrir,
  });

  final List<Farmacia> farmacias;
  final Map<String, FichaComercial> fichas;
  final DateTime hoy;
  final EstadoComercial? filtro;
  final ValueChanged<EstadoComercial?> onFiltro;
  final ValueChanged<Farmacia> onAbrir;

  @override
  Widget build(BuildContext context) {
    if (farmacias.isEmpty) {
      return const EstadoMensaje(
        icono: Icons.storefront_outlined,
        titulo: 'Todavía no hay farmacias en esta localidad',
      );
    }
    final porId = {for (final f in farmacias) f.id: f};
    final lista = fichasDe(farmacias, fichas);
    final cuenta = contarPorEstado(lista);
    final agenda = armarAgenda(lista, hoy);
    final visibles = [
      for (final f in lista)
        if (filtro == null || f.estado == filtro) f,
    ]..sort(_porProximaVisita);

    Widget filaAgenda(FichaComercial f, {bool atrasada = false}) {
      final farmacia = porId[f.farmaciaId]!;
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onAbrir(farmacia),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 84,
                  child: Text(
                    cuandoVisita(f.proximaVisita!, hoy),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: atrasada ? AppColors.error : AppColors.verde,
                    ),
                  ),
                ),
                // Nombre arriba y estado abajo: entra bien en el celular.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        farmacia.nombre,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ChipComercial(f.estado),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget seccion(
      String titulo,
      List<FichaComercial> fs, {
      bool atrasada = false,
    }) => fs.isEmpty
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '$titulo (${fs.length})',
                  style: TextStyle(
                    color: atrasada ? AppColors.error : AppColors.petroleo,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final f in fs) filaAgenda(f, atrasada: atrasada),
            ],
          );

    return AnchoAdmin(
      maximo: 1000,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- Agenda ---
          Tarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.event_note, color: AppColors.verde),
                    SizedBox(width: 8),
                    Text(
                      'Agenda de visitas',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (agenda.atrasadas.isEmpty &&
                    agenda.hoy.isEmpty &&
                    agenda.estaSemana.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'No tenés visitas para esta semana. Abrí una farmacia y '
                      'poné la fecha de la próxima visita.',
                      style: TextStyle(color: AppColors.secundario),
                    ),
                  ),
                seccion('Atrasadas', agenda.atrasadas, atrasada: true),
                seccion('Hoy', agenda.hoy),
                seccion('Esta semana', agenda.estaSemana),
                if (agenda.masAdelante.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Más adelante: ${agenda.masAdelante.length}',
                      style: const TextStyle(color: AppColors.secundario),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // --- Estados ---
          const Text(
            'Estados',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text('Todas (${lista.length})'),
                selected: filtro == null,
                onSelected: (_) => onFiltro(null),
              ),
              for (final e in EstadoComercial.values)
                ChoiceChip(
                  label: Text('${e.nombre} (${cuenta[e]})'),
                  selected: filtro == e,
                  onSelected: (_) => onFiltro(filtro == e ? null : e),
                ),
            ],
          ),
          const SizedBox(height: 16),
          // --- Lista ---
          if (visibles.isEmpty)
            const Text(
              'Ninguna farmacia en este estado.',
              style: TextStyle(color: AppColors.secundario),
            ),
          for (final f in visibles) ...[
            _FilaFarmacia(
              farmacia: porId[f.farmaciaId]!,
              ficha: f,
              hoy: hoy,
              onTap: () => onAbrir(porId[f.farmaciaId]!),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  /// Primero las que tienen visita agendada (la más próxima primero).
  static int _porProximaVisita(FichaComercial a, FichaComercial b) {
    final pa = a.proximaVisita, pb = b.proximaVisita;
    if (pa == null && pb == null) return 0;
    if (pa == null) return 1;
    if (pb == null) return -1;
    return pa.compareTo(pb);
  }
}

class _FilaFarmacia extends StatelessWidget {
  const _FilaFarmacia({
    required this.farmacia,
    required this.ficha,
    required this.hoy,
    required this.onTap,
  });

  final Farmacia farmacia;
  final FichaComercial ficha;
  final DateTime hoy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final proxima = ficha.proximaVisita;
    return Tarjeta(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  farmacia.nombre,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ChipComercial(ficha.estado),
            ],
          ),
          Text(
            farmacia.direccion,
            style: const TextStyle(color: AppColors.secundario),
          ),
          const SizedBox(height: 4),
          Text(
            [
              proxima == null
                  ? 'Sin visita agendada'
                  : 'Próxima visita: ${cuandoVisita(proxima, hoy)}',
              if (ficha.contactoNombre.isNotEmpty)
                'Contacto: ${ficha.contactoNombre}',
            ].join(' · '),
            style: const TextStyle(fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}

/// Ficha comercial de una farmacia: estado, contacto, próxima visita e
/// historial de visitas.
class FichaComercialScreen extends StatefulWidget {
  const FichaComercialScreen({super.key, required this.farmacia});

  final Farmacia farmacia;

  @override
  State<FichaComercialScreen> createState() => _FichaComercialScreenState();
}

class _FichaComercialScreenState extends State<FichaComercialScreen> {
  late final _fichaStream = Repo.instancia.fichaComercial(widget.farmacia.id);
  late final _visitasStream = Repo.instancia.visitas(widget.farmacia.id);
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  EstadoComercial? _estado;
  DateTime? _proxima;
  bool _cargado = false;
  bool _guardando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    super.dispose();
  }

  void _cargar(FichaComercial f) {
    if (_cargado) return;
    _cargado = true;
    _nombre.text = f.contactoNombre;
    _telefono.text = f.contactoTelefono;
    _estado = f.estado;
    _proxima = f.proximaVisita;
  }

  FichaComercial _armar(FichaComercial base) => FichaComercial(
    farmaciaId: widget.farmacia.id,
    estado: _estado ?? base.estado,
    contactoNombre: _nombre.text.trim(),
    contactoTelefono: _telefono.text.trim(),
    proximaVisita: _proxima,
    ultimaVisita: base.ultimaVisita,
  );

  Future<void> _guardar(FichaComercial base) async {
    setState(() => _guardando = true);
    try {
      await Repo.instancia.guardarFicha(_armar(base));
      if (mounted) avisar(context, 'Ficha guardada');
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<DateTime?> _elegirFecha(DateTime? inicial, {String ayuda = ''}) {
    final hoy = _hoy();
    return showDatePicker(
      context: context,
      initialDate: inicial ?? hoy,
      firstDate: DateTime(hoy.year - 1),
      lastDate: DateTime(hoy.year + 2),
      helpText: ayuda,
      cancelText: 'Cancelar',
      confirmText: 'Elegir',
    );
  }

  Future<void> _registrarVisita(FichaComercial base) async {
    final resultado = await showModalBottomSheet<(Visita, DateTime?)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _HojaVisita(
        estadoActual: _estado ?? base.estado,
        elegirFecha: _elegirFecha,
      ),
    );
    if (resultado == null || !mounted) return;
    final (visita, proxima) = resultado;
    setState(() {
      _estado = visita.estado;
      _proxima = proxima;
    });
    final ficha = _armar(base).copiar(
      estado: visita.estado,
      ultimaVisita: visita.fecha,
      proximaVisita: proxima,
      sinProximaVisita: proxima == null,
    );
    try {
      await Repo.instancia.registrarVisita(ficha, visita);
      if (mounted) avisar(context, 'Visita registrada');
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.farmacia;
    final hoy = _hoy();
    return Scaffold(
      appBar: adminAppBar(f.nombre),
      body: StreamBuilder<FichaComercial>(
        stream: _fichaStream,
        builder: (context, snap) {
          if (snap.hasError) {
            return EstadoMensaje(
              icono: Icons.lock_outline,
              titulo: 'No se pudo abrir la ficha',
              texto: mensajeDeError(snap.error!),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final base = snap.data!;
          _cargar(base);
          return AnchoAdmin(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  f.direccion,
                  style: const TextStyle(color: AppColors.secundario),
                ),
                if (base.ultimaVisita != null)
                  Text(
                    'Última visita: ${cuandoVisita(base.ultimaVisita!, hoy)}',
                    style: const TextStyle(color: AppColors.secundario),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Estado',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final e in EstadoComercial.values)
                      ChoiceChip(
                        label: Text(e.nombre),
                        selected: _estado == e,
                        onSelected: (_) => setState(() => _estado = e),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Contacto en la farmacia',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nombre,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre (dueño, farmacéutico, encargado)',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _telefono,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono o WhatsApp',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Llamar',
                      onPressed: () {
                        final t = _telefono.text.replaceAll(
                          RegExp(r'[^0-9+]'),
                          '',
                        );
                        if (t.isNotEmpty) {
                          launchUrl(Uri(scheme: 'tel', path: t));
                        }
                      },
                      icon: const Icon(Icons.call),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Próxima visita',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final d = await _elegirFecha(
                          _proxima,
                          ayuda: 'Próxima visita',
                        );
                        if (d != null) setState(() => _proxima = d);
                      },
                      icon: const Icon(Icons.event),
                      label: Text(
                        _proxima == null
                            ? 'Elegir fecha'
                            : cuandoVisita(_proxima!, hoy),
                      ),
                    ),
                    for (final (texto, dias) in const [
                      ('Mañana', 1),
                      ('En 3 días', 3),
                      ('En una semana', 7),
                    ])
                      ActionChip(
                        label: Text(texto),
                        onPressed: () => setState(
                          () => _proxima = DateTime(
                            hoy.year,
                            hoy.month,
                            hoy.day + dias,
                          ),
                        ),
                      ),
                    if (_proxima != null)
                      TextButton(
                        onPressed: () => setState(() => _proxima = null),
                        child: const Text('Sin fecha'),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.adminOscuro,
                  ),
                  onPressed: _guardando ? null : () => _guardar(base),
                  child: const Text('Guardar ficha'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _registrarVisita(base),
                  icon: const Icon(Icons.add_task),
                  label: const Text('Registrar visita'),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Historial de visitas',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                StreamBuilder<List<Visita>>(
                  stream: _visitasStream,
                  builder: (context, s) {
                    final vs = s.data ?? const <Visita>[];
                    if (vs.isEmpty) {
                      return const Text(
                        'Todavía no registraste visitas.',
                        style: TextStyle(color: AppColors.secundario),
                      );
                    }
                    return Column(
                      children: [
                        for (final v in vs)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Tarjeta(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          fechaLarga(v.fecha),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      ChipComercial(v.estado),
                                    ],
                                  ),
                                  if (v.nota.trim().isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(v.nota),
                                  ],
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Hoja para registrar una visita: fecha, nota, cómo quedó y cuándo volver.
class _HojaVisita extends StatefulWidget {
  const _HojaVisita({required this.estadoActual, required this.elegirFecha});

  final EstadoComercial estadoActual;
  final Future<DateTime?> Function(DateTime?, {String ayuda}) elegirFecha;

  @override
  State<_HojaVisita> createState() => _HojaVisitaState();
}

class _HojaVisitaState extends State<_HojaVisita> {
  late DateTime _fecha = _hoy();
  final _nota = TextEditingController();
  late EstadoComercial _estado = widget.estadoActual;
  DateTime? _volver;

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hoy = _hoy();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: AnchoAdmin(
          maximo: 640,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              const Text(
                'Registrar visita',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await widget.elegirFecha(
                    _fecha,
                    ayuda: 'Fecha de la visita',
                  );
                  if (d != null) setState(() => _fecha = d);
                },
                icon: const Icon(Icons.event),
                label: Text('Fecha: ${cuandoVisita(_fecha, hoy)}'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nota,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Qué pasó (con quién hablaste, qué te dijeron)',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '¿Cómo quedó?',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in EstadoComercial.values)
                    ChoiceChip(
                      label: Text(e.nombre),
                      selected: _estado == e,
                      onSelected: (_) => setState(() => _estado = e),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                '¿Cuándo volver?',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('No volver por ahora'),
                    selected: _volver == null,
                    onSelected: (_) => setState(() => _volver = null),
                  ),
                  for (final (texto, dias) in const [
                    ('En 3 días', 3),
                    ('En una semana', 7),
                    ('En un mes', 30),
                  ])
                    ChoiceChip(
                      label: Text(texto),
                      selected:
                          _volver != null &&
                          mismoDia(
                            _volver!,
                            DateTime(
                              _fecha.year,
                              _fecha.month,
                              _fecha.day + dias,
                            ),
                          ),
                      onSelected: (_) => setState(
                        () => _volver = DateTime(
                          _fecha.year,
                          _fecha.month,
                          _fecha.day + dias,
                        ),
                      ),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.event, size: 18),
                    label: Text(
                      _volver == null
                          ? 'Otra fecha'
                          : cuandoVisita(_volver!, hoy),
                    ),
                    onPressed: () async {
                      final d = await widget.elegirFecha(
                        _volver,
                        ayuda: 'Volver el',
                      );
                      if (d != null) setState(() => _volver = d);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.adminOscuro,
                ),
                onPressed: () => Navigator.of(context).pop((
                  Visita(
                    fecha: _fecha,
                    nota: _nota.text.trim(),
                    estado: _estado,
                  ),
                  _volver,
                )),
                child: const Text('Guardar visita'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
