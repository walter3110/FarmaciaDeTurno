import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../turno_logic.dart';
import '../widgets.dart';
import 'detalle_screen.dart';
import 'hoy_screen.dart' show CajaFecha, ListaNombresFarmacias;

class CalendarioScreen extends StatefulWidget {
  const CalendarioScreen({super.key});

  @override
  State<CalendarioScreen> createState() => _CalendarioScreenState();
}

class _CalendarioScreenState extends State<CalendarioScreen> {
  late DateTime _mes; // primer día del mes mostrado
  DateTime? _seleccionado;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;
  String? _localidadDelStream;
  final _claves = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    final hoy = soloFecha(fechaTurnoVigente(ahoraArgentina()));
    _mes = DateTime(hoy.year, hoy.month);
    _seleccionado = hoy;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Si cambió la localidad elegida, se vuelven a pedir los turnos.
    final loc = DatosScope.of(context).localidadId;
    if (loc != _localidadDelStream) {
      _localidadDelStream = loc;
      _claves.clear();
      _crearStream();
    }
  }

  void _crearStream() {
    final loc = _localidadDelStream;
    _stream = loc == null
        ? null
        : Repo.instancia.turnosEntre(
            loc,
            DateTime(_mes.year, _mes.month, 1),
            DateTime(_mes.year, _mes.month + 1, 0),
          );
  }

  void _cambiarMes(int delta) {
    setState(() {
      _mes = DateTime(_mes.year, _mes.month + delta);
      _seleccionado = null;
      _claves.clear();
      _crearStream();
    });
  }

  void _seleccionar(DateTime dia) {
    setState(() => _seleccionado = dia);
    final ctx = _claves[idDeFecha(dia)]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 300),
        alignment: 0.1,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    final diasDelMes = DateTime(_mes.year, _mes.month + 1, 0).day;
    final dias = [
      for (var d = 1; d <= diasDelMes; d++) DateTime(_mes.year, _mes.month, d),
    ];

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kAnchoMaximo),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Calendario',
                            style: TextStyle(
                              color: AppColors.petroleo,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            mesAnio(_mes),
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppColors.secundario,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Mes anterior',
                      iconSize: 28,
                      onPressed: () => _cambiarMes(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    IconButton(
                      tooltip: 'Mes siguiente',
                      iconSize: 28,
                      onPressed: () => _cambiarMes(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              TiraDias(
                dias: dias,
                seleccionado: _seleccionado,
                onSeleccionar: _seleccionar,
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _stream,
                  builder: (context, snap) {
                    if (_stream == null) {
                      return const EstadoMensaje(
                        icono: Icons.location_city_outlined,
                        titulo: 'Todavía no elegiste una localidad',
                      );
                    }
                    if (snap.hasError) {
                      return EstadoMensaje(
                        icono: Icons.wifi_off,
                        titulo: 'No pudimos cargar el calendario',
                        texto: 'Revisá tu conexión a internet.',
                        accion: () => setState(_crearStream),
                      );
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final turnos = snap.data!.docs
                        .map(Turno.fromDoc)
                        .toList(growable: false);
                    if (turnos.isEmpty) {
                      return EstadoMensaje(
                        icono: Icons.event_busy,
                        titulo:
                            'No hay turnos cargados para ${mesAnio(_mes).toLowerCase()}',
                        texto: snap.data!.metadata.isFromCache
                            ? 'Estás sin conexión.'
                            : 'Los turnos se cargan mes a mes.',
                      );
                    }
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        if (snap.data!.metadata.isFromCache) ...[
                          const FranjaSinConexion(),
                          const SizedBox(height: 10),
                        ],
                        for (final t in turnos)
                          Padding(
                            key: _claves.putIfAbsent(t.id, GlobalKey.new),
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _FilaTurno(
                              turno: t,
                              farmacias: datos.farmaciasDe(t),
                              esHoy: esTurnoVigente(
                                t.fecha,
                                datos.ahora,
                                datos.horaCambio,
                              ),
                              seleccionado:
                                  _seleccionado != null &&
                                  mismoDia(t.fecha, _seleccionado!),
                              horaCambio: datos.horaCambio,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaTurno extends StatelessWidget {
  const _FilaTurno({
    required this.turno,
    required this.farmacias,
    required this.esHoy,
    required this.seleccionado,
    required this.horaCambio,
  });

  final Turno turno;
  final List<Farmacia> farmacias;
  final bool esHoy;
  final bool seleccionado;
  final HoraCambio horaCambio;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: esHoy || seleccionado ? AppColors.verde : Colors.transparent,
          width: 2,
        ),
      ),
      child: Tarjeta(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: farmacias.isEmpty
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      DetalleScreen(farmacias: farmacias, turno: turno),
                ),
              ),
        child: Row(
          children: [
            CajaFecha(fecha: turno.fecha, resaltada: esHoy),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (esHoy) ...[
                    const ChipEstado(
                      texto: 'HOY',
                      fondo: AppColors.verde,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 6),
                  ],
                  ListaNombresFarmacias(farmacias: farmacias),
                  Text(
                    '${horaCambio.texto} a ${horaCambio.texto} h',
                    style: const TextStyle(
                      color: AppColors.secundario,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tira horizontal de días del mes ("DOM 1", "LUN 2", ...).
///
/// No tiene alto fijo: toma el que necesiten las cajitas, así no se corta
/// aunque el celular use letra grande. Al abrirse, muestra el día elegido.
class TiraDias extends StatefulWidget {
  const TiraDias({
    super.key,
    required this.dias,
    required this.seleccionado,
    required this.onSeleccionar,
  });

  final List<DateTime> dias;
  final DateTime? seleccionado;
  final ValueChanged<DateTime> onSeleccionar;

  @override
  State<TiraDias> createState() => _TiraDiasState();
}

class _TiraDiasState extends State<TiraDias> {
  final _claveElegido = GlobalKey();

  @override
  void initState() {
    super.initState();
    _mostrarElegido();
  }

  @override
  void didUpdateWidget(TiraDias old) {
    super.didUpdateWidget(old);
    if (old.dias.first != widget.dias.first) _mostrarElegido();
  }

  void _mostrarElegido() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _claveElegido.currentContext;
      if (mounted && ctx != null) {
        Scrollable.ensureVisible(ctx, alignment: 0.5);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sel = widget.seleccionado;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final dia in widget.dias) ...[
            if (dia != widget.dias.first) const SizedBox(width: 8),
            InkWell(
              key: sel != null && mismoDia(dia, sel) ? _claveElegido : null,
              borderRadius: BorderRadius.circular(14),
              onTap: () => widget.onSeleccionar(dia),
              child: CajaFecha(
                fecha: dia,
                resaltada: sel != null && mismoDia(dia, sel),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
