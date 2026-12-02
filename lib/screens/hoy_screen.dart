import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../acciones.dart';
import '../admin/login_screen.dart';
import '../admin/panel_screen.dart';
import '../datos.dart';
import '../models.dart';
import '../theme.dart';
import '../turno_logic.dart';
import '../ubicacion.dart';
import '../widgets.dart';
import 'cercanas_screen.dart';
import 'cuenta_regresiva.dart';
import 'detalle_screen.dart';
import 'localidad_screen.dart';

class HoyScreen extends StatelessWidget {
  const HoyScreen({super.key, required this.onVerMapa});

  final VoidCallback onVerMapa;

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);

    return ListenableBuilder(
      listenable: Ubicacion.instancia,
      builder: (context, _) => SingleChildScrollView(
        child: Column(
          children: [
            _Encabezado(
              ahora: datos.ahora,
              localidad: datos.localidad?.nombre,
              varias: datos.farmaciasHoy.length > 1,
              puedeCambiar: datos.localidadesActivas.length > 1,
            ),
            // La tarjeta sube y se superpone al encabezado.
            Transform.translate(
              offset: const Offset(0, -_superposicion),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: kAnchoMaximo),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                    child: _Contenido(datos: datos, onVerMapa: onVerMapa),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cuánto se mete la tarjeta principal dentro del encabezado.
const double _superposicion = 48;

class _Encabezado extends StatelessWidget {
  const _Encabezado({
    required this.ahora,
    required this.localidad,
    required this.varias,
    required this.puedeCambiar,
  });

  final DateTime ahora;
  final String? localidad;
  final bool varias;
  final bool puedeCambiar;

  void _abrirAdmin(BuildContext context) {
    final logueado = FirebaseAuth.instance.currentUser != null;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => logueado ? const PanelScreen() : const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.verdeAgua, AppColors.fondo],
        ),
      ),
      // Sin alto fijo: se adapta si el celular usa letra grande.
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 18,
        20,
        _superposicion + 20,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kAnchoMaximo - 40),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Mantener presionado abre el login de administrador (oculto).
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: () => _abrirAdmin(context),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.verde,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                alignment: Alignment.center,
                                child: const CruzFarmacia(tamano: 20),
                              ),
                              const SizedBox(width: 10),
                              const Flexible(
                                child: Text(
                                  'Farmacias de Turno',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.petroleo,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Si no entran en una línea, "Cerca mío" pasa abajo en lugar
                // de cortar el nombre de la localidad.
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _SelectorLocalidad(
                      nombre: localidad,
                      puedeCambiar: puedeCambiar,
                    ),
                    const BotonCercaMio(),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  fechaLarga(ahora),
                  style: const TextStyle(
                    color: AppColors.secundario,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  varias ? 'Farmacias de turno hoy' : 'Farmacia de turno hoy',
                  style: const TextStyle(
                    color: AppColors.petroleo,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.datos, required this.onVerMapa});

  final DatosApp datos;
  final VoidCallback onVerMapa;

  @override
  Widget build(BuildContext context) {
    if (datos.cargando) {
      return const Tarjeta(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (datos.error != null && datos.farmacias.isEmpty) {
      return Tarjeta(
        child: EstadoMensaje(
          icono: Icons.wifi_off,
          titulo: 'No pudimos cargar los turnos',
          texto: 'Revisá tu conexión a internet y probá de nuevo.',
          accion: datos.reintentar,
        ),
      );
    }

    if (datos.sinLocalidades) {
      return const Tarjeta(
        child: EstadoMensaje(
          icono: Icons.location_city_outlined,
          titulo: 'Todavía no hay localidades cargadas',
          texto: 'Volvé a mirar en un rato.',
        ),
      );
    }

    final turno = datos.turnoHoy;
    // Con varias farmacias de turno, primero la más cercana.
    final farmacias = [...datos.farmaciasHoy];
    final ub = Ubicacion.instancia;
    farmacias.sort((a, b) {
      final da = ub.distanciaA(a), db = ub.distanciaA(b);
      if (da == null || db == null) return 0;
      return da.compareTo(db);
    });
    final proximos = datos.proximos(3);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sin internet: aviso discreto arriba de todo.
        if (datos.sinConexion) ...[
          const FranjaSinConexion(),
          const SizedBox(height: 12),
        ],
        if (turno != null && turno.aviso.trim().isNotEmpty) ...[
          BannerAviso(texto: turno.aviso.trim()),
          const SizedBox(height: 12),
        ],
        if (turno == null || farmacias.isEmpty)
          Tarjeta(
            child: EstadoMensaje(
              icono: Icons.event_busy,
              titulo: 'Todavía no está cargado el turno de hoy',
              texto: datos.sinConexion
                  ? 'Estás sin conexión. Cuando vuelva internet se actualiza solo.'
                  : 'Volvé a mirar en un rato.',
            ),
          )
        else
          for (final f in farmacias) ...[
            if (f != farmacias.first) const SizedBox(height: 12),
            _TarjetaTurno(
              farmacia: f,
              turno: turno,
              ahora: datos.ahora,
              horaCambio: datos.horaCambio,
              onVerMapa: onVerMapa,
            ),
          ],
        const SizedBox(height: 14),
        const CuentaRegresiva(),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const CercanasScreen())),
            icon: const Icon(Icons.near_me_outlined),
            label: const Text('Farmacias cerca mío'),
          ),
        ),
        const SizedBox(height: 26),
        const Text(
          'Próximos turnos',
          style: TextStyle(
            color: AppColors.petroleo,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (proximos.isEmpty)
          const Text(
            'Todavía no están cargados los próximos días.',
            style: TextStyle(color: AppColors.secundario),
          )
        else
          for (final t in proximos) ...[
            _FilaProximo(turno: t, farmacias: datos.farmaciasDe(t)),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _TarjetaTurno extends StatelessWidget {
  const _TarjetaTurno({
    required this.farmacia,
    required this.turno,
    required this.ahora,
    required this.horaCambio,
    required this.onVerMapa,
  });

  final Farmacia farmacia;
  final Turno turno;
  final DateTime ahora;
  final HoraCambio horaCambio;
  final VoidCallback onVerMapa;

  @override
  Widget build(BuildContext context) {
    final distancia = Ubicacion.instancia.distanciaA(farmacia);
    var linea = 'De turno ${textoHastaCuando(ahora, horaCambio)}';
    if (distancia != null) linea += ' · a ${textoDistancia(distancia)}';

    return Material(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.borde),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: farmacia.tieneUbicacion ? onVerMapa : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (farmacia.muestraFoto) ...[
                FotoFrente(url: farmacia.fotoUrl!, alto: 150),
                const SizedBox(height: 14),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  const ChipEstado.deTurno(),
                  if (farmacia.destacada) const ChipEstado.destacada(),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                farmacia.nombre,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                farmacia.direccion,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.secundario,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.schedule, size: 16, color: AppColors.verde),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      linea,
                      style: const TextStyle(
                        color: AppColors.verde,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => comoLlegar(context, farmacia),
                      icon: const Icon(Icons.directions),
                      label: const Text('Cómo llegar'),
                    ),
                  ),
                  if (farmacia.telefono.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => llamar(context, farmacia),
                        icon: const Icon(Icons.call),
                        label: const Text('Llamar'),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => compartirTurno(
                    context,
                    fecha: turno.fecha,
                    farmacias: DatosScope.of(context).farmaciasDe(turno),
                  ),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Compartir'),
                ),
              ),
              const SizedBox(height: 12),
              AvisoConfirmar(hayTelefono: farmacia.telefono.isNotEmpty),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaProximo extends StatelessWidget {
  const _FilaProximo({required this.turno, required this.farmacias});

  final Turno turno;
  final List<Farmacia> farmacias;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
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
          CajaFecha(fecha: turno.fecha),
          const SizedBox(width: 14),
          Expanded(child: ListaNombresFarmacias(farmacias: farmacias)),
          const Icon(Icons.chevron_right, color: AppColors.secundario),
        ],
      ),
    );
  }
}

/// Nombre y dirección de cada farmacia de un día (una debajo de la otra).
class ListaNombresFarmacias extends StatelessWidget {
  const ListaNombresFarmacias({super.key, required this.farmacias});

  final List<Farmacia> farmacias;

  @override
  Widget build(BuildContext context) {
    if (farmacias.isEmpty) {
      return const Text(
        'Farmacia no encontrada',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final f in farmacias) ...[
          if (f != farmacias.first) const SizedBox(height: 6),
          Text(
            f.nombre,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
          ),
          Text(
            f.direccion,
            style: const TextStyle(color: AppColors.secundario),
          ),
        ],
      ],
    );
  }
}

/// "Claypole ▾": toque para cambiar de localidad.
class _SelectorLocalidad extends StatelessWidget {
  const _SelectorLocalidad({required this.nombre, required this.puedeCambiar});

  final String? nombre;
  final bool puedeCambiar;

  @override
  Widget build(BuildContext context) {
    if (nombre == null && !puedeCambiar) return const SizedBox.shrink();
    return Material(
      color: Colors.white.withValues(alpha: 0.7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: const BorderSide(color: AppColors.borde),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: puedeCambiar
            ? () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ElegirLocalidadScreen(cambiando: true),
                ),
              )
            : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: AppColors.verde,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    nombre ?? 'Elegí tu localidad',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.petroleo,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (puedeCambiar) ...[
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_drop_down, color: AppColors.petroleo),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cajita con día corto y número ("JUE / 12").
class CajaFecha extends StatelessWidget {
  const CajaFecha({super.key, required this.fecha, this.resaltada = false});

  final DateTime fecha;
  final bool resaltada;

  @override
  Widget build(BuildContext context) {
    final fg = resaltada ? Colors.white : AppColors.verde;
    return Container(
      // Tamaño mínimo, no fijo: crece si el celular usa letra grande.
      constraints: const BoxConstraints(minWidth: 52, minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: resaltada ? AppColors.verde : AppColors.verdeClaro,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            diaCorto(fecha),
            style: TextStyle(
              color: fg,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '${fecha.day}',
            style: TextStyle(
              color: fg,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ícono "Cerca mío" del encabezado: abre todas las farmacias cargadas
/// ordenadas por distancia (no solo la de turno).
class BotonCercaMio extends StatelessWidget {
  const BotonCercaMio({super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Farmacias cerca mío',
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: const BorderSide(color: AppColors.borde),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const CercanasScreen())),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.near_me, size: 20, color: AppColors.verde),
                  SizedBox(width: 6),
                  Text(
                    'Cerca mío',
                    style: TextStyle(
                      color: AppColors.petroleo,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
