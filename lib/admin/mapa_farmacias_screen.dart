import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../models.dart';
import '../repo.dart';
import '../resumen_turnos.dart';
import '../screens/calendario_screen.dart' show TiraDias;
import '../screens/detalle_screen.dart' show kUserAgentPackage;
import '../theme.dart';
import '../turno_logic.dart';
import '../widgets.dart';
import 'admin_theme.dart';
import 'localidad_admin.dart';

/// Panel > "Mapa de farmacias": dónde está cada farmacia de la localidad y
/// cómo se reparten los turnos del mes. Tocando un día se ven las de turno
/// ese día; sin día elegido, cada pin muestra cuántos turnos tiene en el mes.
class MapaFarmaciasScreen extends StatefulWidget {
  const MapaFarmaciasScreen({super.key});

  @override
  State<MapaFarmaciasScreen> createState() => _MapaFarmaciasScreenState();
}

class _MapaFarmaciasScreenState extends State<MapaFarmaciasScreen> {
  late DateTime _mes;
  DateTime? _dia; // null = todo el mes
  String? _elegida; // farmacia tocada
  Localidad? _localidad;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;
  final _mapa = MapController();

  @override
  void initState() {
    super.initState();
    final hoy = soloFecha(fechaTurnoVigente(ahoraArgentina()));
    _mes = DateTime(hoy.year, hoy.month);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_localidad == null) {
      _localidad = LocalidadAdmin.instancia.actual(DatosScope.of(context));
      _crearStream();
    }
  }

  void _crearStream() {
    final loc = _localidad;
    _stream = loc == null
        ? null
        : Repo.instancia.turnosEntre(
            loc.id,
            DateTime(_mes.year, _mes.month, 1),
            DateTime(_mes.year, _mes.month + 1, 0),
          );
  }

  void _cambiarMes(int delta) => setState(() {
    _mes = DateTime(_mes.year, _mes.month + delta);
    _dia = null;
    _crearStream();
  });

  void _elegirFarmacia(Farmacia f) {
    setState(() => _elegida = f.id);
    if (f.tieneUbicacion) {
      try {
        _mapa.move(LatLng(f.lat!, f.lng!), 16);
      } catch (_) {
        // El mapa todavía no está listo: no pasa nada.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    final loc = _localidad;
    if (loc == null) {
      return Scaffold(
        appBar: adminAppBar('Mapa de farmacias'),
        body: const EstadoMensaje(
          icono: Icons.location_city_outlined,
          titulo: 'Todavía no hay localidades',
        ),
      );
    }
    final farmacias = [
      for (final f in datos.farmacias.values)
        if (f.localidadId == loc.id) f,
    ]..sort((a, b) => a.nombre.compareTo(b.nombre));
    final dias = [
      for (var d = 1; d <= DateTime(_mes.year, _mes.month + 1, 0).day; d++)
        DateTime(_mes.year, _mes.month, d),
    ];

    return Scaffold(
      appBar: adminAppBar('Mapa de farmacias · ${loc.nombre}'),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snap) {
          final turnos = [
            for (final d in snap.data?.docs ?? const []) Turno.fromDoc(d),
          ];
          return MapaFarmaciasContenido(
            mes: _mes,
            dias: dias,
            dia: _dia,
            elegida: _elegida,
            farmacias: farmacias,
            turnos: turnos,
            cargando: !snap.hasData && !snap.hasError,
            mapa: _mapa,
            onCambiarMes: _cambiarMes,
            onElegirDia: (d) => setState(
              () => _dia = _dia != null && mismoDia(_dia!, d) ? null : d,
            ),
            onTodoElMes: () => setState(() => _dia = null),
            onElegirFarmacia: _elegirFarmacia,
          );
        },
      ),
    );
  }
}

/// El contenido de la pantalla, separado para poder probarlo sin Firebase.
class MapaFarmaciasContenido extends StatelessWidget {
  const MapaFarmaciasContenido({
    super.key,
    required this.mes,
    required this.dias,
    required this.dia,
    required this.elegida,
    required this.farmacias,
    required this.turnos,
    required this.onCambiarMes,
    required this.onElegirDia,
    required this.onTodoElMes,
    required this.onElegirFarmacia,
    this.cargando = false,
    this.mapa,
    this.mostrarMapa = true,
  });

  final DateTime mes;
  final List<DateTime> dias;
  final DateTime? dia;
  final String? elegida;
  final List<Farmacia> farmacias;
  final List<Turno> turnos;
  final bool cargando;
  final MapController? mapa;

  /// En los tests no se dibuja el mapa (descarga imágenes de internet).
  final bool mostrarMapa;
  final ValueChanged<int> onCambiarMes;
  final ValueChanged<DateTime> onElegirDia;
  final VoidCallback onTodoElMes;
  final ValueChanged<Farmacia> onElegirFarmacia;

  @override
  Widget build(BuildContext context) {
    final porFarmacia = turnosPorFarmacia(turnos);
    final deTurnoEseDia = <String>{
      if (dia != null)
        for (final t in turnos)
          if (mismoDia(t.fecha, dia!)) ...t.farmaciaIds,
    };
    final faltan = diasSinTurno(mes, turnos).length;
    final conUbicacion = farmacias.where((f) => f.tieneUbicacion).toList();

    final controles = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Mes anterior',
                onPressed: () => onCambiarMes(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      mesAnio(mes),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      cargando
                          ? 'Cargando turnos...'
                          : faltan == 0
                          ? 'Todos los días tienen turno cargado'
                          : 'Faltan cargar $faltan días',
                      style: TextStyle(
                        color: faltan == 0 || cargando
                            ? AppColors.secundario
                            : AppColors.avisoTexto,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Mes siguiente',
                onPressed: () => onCambiarMes(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        TiraDias(dias: dias, seleccionado: dia, onSeleccionar: onElegirDia),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  dia == null
                      ? 'Todo el mes: el número de cada pin es la cantidad de turnos.'
                      : 'De turno el ${fechaLarga(dia!).toLowerCase()}: '
                            '${deTurnoEseDia.isEmpty ? 'ninguna cargada' : '${deTurnoEseDia.length}'}.',
                  style: const TextStyle(color: AppColors.secundario),
                ),
              ),
              if (dia != null)
                TextButton(
                  onPressed: onTodoElMes,
                  child: const Text('Ver todo el mes'),
                ),
            ],
          ),
        ),
      ],
    );

    final lista = _ListaFarmacias(
      farmacias: farmacias,
      porFarmacia: porFarmacia,
      deTurnoEseDia: deTurnoEseDia,
      diaElegido: dia != null,
      elegida: elegida,
      onElegir: onElegirFarmacia,
    );

    final Widget zonaMapa;
    if (!mostrarMapa) {
      zonaMapa = const SizedBox.shrink();
    } else if (conUbicacion.isEmpty) {
      zonaMapa = const EstadoMensaje(
        icono: Icons.location_off_outlined,
        titulo: 'Ninguna farmacia tiene coordenadas',
        texto: 'Cargalas en Editar farmacia para verlas en el mapa.',
      );
    } else {
      zonaMapa = _Mapa(
        controlador: mapa,
        farmacias: conUbicacion,
        porFarmacia: porFarmacia,
        deTurnoEseDia: deTurnoEseDia,
        diaElegido: dia != null,
        elegida: elegida,
        onElegir: onElegirFarmacia,
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final ancho = c.maxWidth >= 900;
        if (ancho) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    controles,
                    Expanded(child: zonaMapa),
                  ],
                ),
              ),
              const VerticalDivider(width: 1),
              SizedBox(width: 400, child: lista),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            controles,
            if (mostrarMapa) Expanded(flex: 3, child: zonaMapa),
            const Divider(height: 1),
            Expanded(flex: 2, child: lista),
          ],
        );
      },
    );
  }
}

class _Mapa extends StatelessWidget {
  const _Mapa({
    required this.controlador,
    required this.farmacias,
    required this.porFarmacia,
    required this.deTurnoEseDia,
    required this.diaElegido,
    required this.elegida,
    required this.onElegir,
  });

  final MapController? controlador;
  final List<Farmacia> farmacias; // todas con coordenadas
  final Map<String, List<DateTime>> porFarmacia;
  final Set<String> deTurnoEseDia;
  final bool diaElegido;
  final String? elegida;
  final ValueChanged<Farmacia> onElegir;

  @override
  Widget build(BuildContext context) {
    final puntos = [for (final f in farmacias) LatLng(f.lat!, f.lng!)];
    // Las de turno se dibujan al final, para que queden encima.
    final ordenadas = [...farmacias]
      ..sort(
        (a, b) => (deTurnoEseDia.contains(a.id) ? 1 : 0).compareTo(
          deTurnoEseDia.contains(b.id) ? 1 : 0,
        ),
      );
    return FlutterMap(
      mapController: controlador,
      options: MapOptions(
        initialCenter: puntos.first,
        initialZoom: 15,
        initialCameraFit: puntos.length > 1
            ? CameraFit.coordinates(
                coordinates: puntos,
                padding: const EdgeInsets.all(60),
                maxZoom: 16,
              )
            : null,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: kUserAgentPackage,
        ),
        MarkerLayer(
          markers: [
            for (final f in ordenadas)
              Marker(
                point: LatLng(f.lat!, f.lng!),
                width: 48,
                height: 48,
                child: GestureDetector(
                  onTap: () => onElegir(f),
                  child: _Pin(
                    deTurno: deTurnoEseDia.contains(f.id),
                    diaElegido: diaElegido,
                    cantidad: porFarmacia[f.id]?.length ?? 0,
                    elegida: f.id == elegida,
                  ),
                ),
              ),
          ],
        ),
        const SimpleAttributionWidget(
          source: Text('OpenStreetMap'),
          alignment: Alignment.bottomLeft,
        ),
      ],
    );
  }
}

/// Pin redondo: con día elegido, verde con cruz si está de turno y gris si
/// no; con todo el mes, el número de turnos.
class _Pin extends StatelessWidget {
  const _Pin({
    required this.deTurno,
    required this.diaElegido,
    required this.cantidad,
    required this.elegida,
  });

  final bool deTurno;
  final bool diaElegido;
  final int cantidad;
  final bool elegida;

  @override
  Widget build(BuildContext context) {
    final destacado = diaElegido ? deTurno : cantidad > 0;
    final tam = diaElegido && !deTurno ? 26.0 : 40.0;
    return Center(
      child: Container(
        width: tam,
        height: tam,
        decoration: BoxDecoration(
          color: destacado ? AppColors.verde : const Color(0xFF9AA9A3),
          shape: BoxShape.circle,
          border: Border.all(
            color: elegida ? AppColors.destacada : Colors.white,
            width: elegida ? 4 : 3,
          ),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
        ),
        alignment: Alignment.center,
        child: diaElegido
            ? (deTurno ? const CruzFarmacia(tamano: 16) : null)
            : Text(
                '$cantidad',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
      ),
    );
  }
}

class _ListaFarmacias extends StatelessWidget {
  const _ListaFarmacias({
    required this.farmacias,
    required this.porFarmacia,
    required this.deTurnoEseDia,
    required this.diaElegido,
    required this.elegida,
    required this.onElegir,
  });

  final List<Farmacia> farmacias;
  final Map<String, List<DateTime>> porFarmacia;
  final Set<String> deTurnoEseDia;
  final bool diaElegido;
  final String? elegida;
  final ValueChanged<Farmacia> onElegir;

  @override
  Widget build(BuildContext context) {
    if (farmacias.isEmpty) {
      return const EstadoMensaje(
        icono: Icons.storefront_outlined,
        titulo: 'Todavía no hay farmacias en esta localidad',
      );
    }
    // Con día elegido, primero las de turno ese día.
    final orden = [...farmacias];
    if (diaElegido) {
      orden.sort(
        (a, b) => (deTurnoEseDia.contains(b.id) ? 1 : 0).compareTo(
          deTurnoEseDia.contains(a.id) ? 1 : 0,
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            'Farmacias (${farmacias.length})',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        for (final f in orden) ...[
          _FilaFarmacia(
            farmacia: f,
            fechas: porFarmacia[f.id] ?? const [],
            deTurno: deTurnoEseDia.contains(f.id),
            elegida: f.id == elegida,
            onTap: () => onElegir(f),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _FilaFarmacia extends StatelessWidget {
  const _FilaFarmacia({
    required this.farmacia,
    required this.fechas,
    required this.deTurno,
    required this.elegida,
    required this.onTap,
  });

  final Farmacia farmacia;
  final List<DateTime> fechas;
  final bool deTurno;
  final bool elegida;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: elegida ? AppColors.destacada : Colors.transparent,
          width: 2,
        ),
      ),
      child: Tarjeta(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    farmacia.nombre,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15.5,
                    ),
                  ),
                ),
                Text(
                  fechas.length == 1 ? '1 turno' : '${fechas.length} turnos',
                  style: const TextStyle(
                    color: AppColors.verde,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Text(
              farmacia.direccion,
              style: const TextStyle(color: AppColors.secundario),
            ),
            const SizedBox(height: 4),
            Text(
              textoDiasDeTurno(fechas),
              style: const TextStyle(fontSize: 13.5),
            ),
            if (deTurno || !farmacia.tieneUbicacion) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (deTurno)
                    const ChipEstado(
                      texto: 'De turno ese día',
                      fondo: AppColors.verde,
                      color: Colors.white,
                    ),
                  if (!farmacia.tieneUbicacion)
                    const ChipEstado(
                      texto: 'Sin coordenadas: no figura en el mapa',
                      fondo: Color(0xFFFFF4DF),
                      color: AppColors.avisoTexto,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
