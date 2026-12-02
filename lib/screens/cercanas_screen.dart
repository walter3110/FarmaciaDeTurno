import 'package:material_ui/material_ui.dart';

import '../acciones.dart';
import '../cercania.dart';
import '../datos.dart';
import '../horario.dart';
import '../models.dart';
import '../turno_logic.dart';
import '../theme.dart';
import '../ubicacion.dart';
import '../widgets.dart';

/// "Farmacias cerca mío": todas las farmacias ordenadas por distancia, para
/// usar a cualquier hora. Con el horario de atención que carga el admin
/// marca cuáles están abiertas; la de turno siempre figura abierta.
class CercanasScreen extends StatefulWidget {
  const CercanasScreen({super.key});

  @override
  State<CercanasScreen> createState() => _CercanasScreenState();
}

class _CercanasScreenState extends State<CercanasScreen> {
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    Ubicacion.instancia.reintentar();
    // Al volver de Ajustes (después de prender el GPS o dar el permiso).
    _ciclo = AppLifecycleListener(
      onResume: () => Ubicacion.instancia.reintentar(),
    );
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Farmacias cerca mío',
          style: TextStyle(
            color: AppColors.petroleo,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: AppColors.fondo,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.petroleo,
      ),
      body: ListenableBuilder(
        listenable: Ubicacion.instancia,
        builder: (context, _) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kAnchoMaximo),
            child: _Cuerpo(datos: DatosScope.of(context)),
          ),
        ),
      ),
    );
  }
}

class _Cuerpo extends StatefulWidget {
  const _Cuerpo({required this.datos});

  final DatosApp datos;

  @override
  State<_Cuerpo> createState() => _CuerpoState();
}

class _CuerpoState extends State<_Cuerpo> {
  // Arranca mostrando TODAS las farmacias cargadas: si todavía no tienen
  // horario, con "solo abiertas" quedaría únicamente la de turno.
  bool _soloAbiertas = false;

  @override
  Widget build(BuildContext context) {
    final datos = widget.datos;
    final ub = Ubicacion.instancia;
    final punto = ub.punto;

    if (punto == null) {
      return switch (ub.estado) {
        EstadoUbicacion.gpsApagado => EstadoMensaje(
          icono: Icons.location_off_outlined,
          titulo: 'Tu ubicación está apagada',
          texto:
              'Prendé la ubicación del celular para ver las farmacias '
              'más cercanas.',
          accion: ub.abrirAjustes,
          textoAccion: 'Prender ubicación',
        ),
        EstadoUbicacion.sinPermiso => EstadoMensaje(
          icono: Icons.location_disabled_outlined,
          titulo: 'Necesitamos tu ubicación',
          texto:
              'Solo se usa en tu celular para calcular la distancia. '
              'No se guarda ni se envía.',
          accion: ub.reintentar,
          textoAccion: 'Permitir ubicación',
        ),
        EstadoUbicacion.bloqueado => EstadoMensaje(
          icono: Icons.location_disabled_outlined,
          titulo: 'La ubicación está bloqueada para la app',
          texto:
              'Entrá a Ajustes > Permisos > Ubicación y elegí '
              '"Permitir solo con la app en uso".',
          accion: ub.abrirAjustes,
          textoAccion: 'Abrir Ajustes',
        ),
        _ => const EstadoMensaje(
          icono: Icons.my_location,
          titulo: 'Buscando tu ubicación...',
          texto: 'Puede tardar unos segundos.',
        ),
      };
    }

    if (!datos.farmaciasCargadas) {
      return const Center(child: CircularProgressIndicator());
    }
    if (datos.farmacias.isEmpty) {
      return const EstadoMensaje(
        icono: Icons.storefront_outlined,
        titulo: 'Todavía no hay farmacias cargadas',
      );
    }

    final ahora = datos.horaActual();
    final deTurnoIds = {for (final f in datos.farmaciasHoy) f.id};
    final todas = [
      for (final c in ordenarPorDistancia(
        datos.farmacias.values,
        punto.lat,
        punto.lng,
      ))
        (
          cercana: c,
          deTurno: deTurnoIds.contains(c.farmacia.id),
          estado: estadoHorario(c.farmacia.horario, ahora),
        ),
    ];
    bool abierta(
      ({FarmaciaCercana cercana, bool deTurno, EstadoHorario estado}) e,
    ) => e.deTurno || e.estado.apertura == Apertura.abierta;
    // Primero las abiertas y después el resto; cada grupo por distancia.
    final abiertas = todas.where(abierta).toList();
    final visibles = _soloAbiertas
        ? abiertas
        : [...abiertas, ...todas.where((e) => !abierta(e))];
    final ocultas = todas.length - visibles.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const _AvisoHorario(),
        const SizedBox(height: 6),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Solo abiertas ahora',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          value: _soloAbiertas,
          onChanged: (v) => setState(() => _soloAbiertas = v),
        ),
        const SizedBox(height: 4),
        if (visibles.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'No encontramos farmacias abiertas con horario cargado.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secundario),
            ),
          ),
        for (final e in visibles) ...[
          _FilaCercana(
            cercana: e.cercana,
            deTurno: e.deTurno,
            estado: e.estado,
            ahora: ahora,
          ),
          const SizedBox(height: 10),
        ],
        if (_soloAbiertas && ocultas > 0)
          Center(
            child: TextButton(
              onPressed: () => setState(() => _soloAbiertas = false),
              child: Text(
                ocultas == 1
                    ? 'Ver 1 farmacia cerrada o sin horario'
                    : 'Ver $ocultas farmacias cerradas o sin horario',
              ),
            ),
          ),
      ],
    );
  }
}

class _AvisoHorario extends StatelessWidget {
  const _AvisoHorario();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.verdeAgua,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AppColors.petroleo, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Los horarios son orientativos: feriados o cambios de último '
              'momento pueden no estar cargados. Te recomendamos llamar antes '
              'para confirmar que esté abierta.',
              style: TextStyle(color: AppColors.petroleo, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaCercana extends StatelessWidget {
  const _FilaCercana({
    required this.cercana,
    required this.deTurno,
    required this.estado,
    required this.ahora,
  });

  final FarmaciaCercana cercana;
  final bool deTurno;
  final EstadoHorario estado;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final f = cercana.farmacia;
    final metros = cercana.metros;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: deTurno ? AppColors.verde : Colors.transparent,
          width: 2,
        ),
      ),
      child: Tarjeta(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    f.nombre,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  metros == null ? 'Sin ubicación' : textoDistancia(metros),
                  style: TextStyle(
                    color: metros == null
                        ? AppColors.secundario
                        : AppColors.verde,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _ChipApertura(deTurno: deTurno, estado: estado, ahora: ahora),
            const SizedBox(height: 4),
            Text(
              f.direccion,
              style: const TextStyle(color: AppColors.secundario),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => comoLlegar(context, f),
                    icon: const Icon(Icons.directions),
                    label: const Text('Cómo llegar'),
                  ),
                ),
                if (f.telefono.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => llamar(context, f),
                      icon: const Icon(Icons.call),
                      label: const Text('Llamar'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipApertura extends StatelessWidget {
  const _ChipApertura({
    required this.deTurno,
    required this.estado,
    required this.ahora,
  });

  final bool deTurno;
  final EstadoHorario estado;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    if (deTurno) {
      return const ChipEstado(
        texto: 'DE TURNO · 24 horas',
        fondo: AppColors.verde,
        color: Colors.white,
      );
    }
    const gris = Color(0xFFECEFED);
    final c = estado.cambia;
    return switch (estado.apertura) {
      Apertura.abierta => ChipEstado.deTurno(
        texto: c == null ? 'Abierta' : 'Abierta · cierra ${_hora(c)}',
      ),
      Apertura.cerrada => ChipEstado(
        texto: c == null ? 'Cerrada' : 'Cerrada · abre ${_cuando(c)}',
        fondo: gris,
        color: AppColors.secundario,
      ),
      Apertura.sinDatos => const ChipEstado(
        texto: 'Horario sin cargar',
        fondo: gris,
        color: AppColors.secundario,
      ),
    };
  }

  String _hora(DateTime f) => textoMinutos(f.hour * 60 + f.minute);

  /// "16:30", "mañana 08:30" o "lun 08:30".
  String _cuando(DateTime f) {
    if (mismoDia(f, ahora)) return _hora(f);
    final manana = DateTime.utc(ahora.year, ahora.month, ahora.day + 1);
    if (mismoDia(f, manana)) return 'mañana ${_hora(f)}';
    return '${diaCortoMinuscula(f)} ${_hora(f)}';
  }
}
