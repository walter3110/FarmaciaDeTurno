import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../acciones.dart';
import '../datos.dart';
import '../models.dart';
import '../theme.dart';
import '../turno_logic.dart';
import '../ubicacion.dart';
import '../widgets.dart';

/// Debe coincidir con el applicationId de Android (política de tiles de OSM).
const kUserAgentPackage = 'com.turnosclaypole.turnos_claypole';

/// Pestaña "Mapa": detalle de la farmacia de turno de hoy.
class MapaHoyScreen extends StatelessWidget {
  const MapaHoyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    if (datos.cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (datos.error != null && datos.farmacias.isEmpty) {
      return EstadoMensaje(
        icono: Icons.wifi_off,
        titulo: 'No pudimos cargar los turnos',
        texto: 'Revisá tu conexión a internet y probá de nuevo.',
        accion: datos.reintentar,
      );
    }
    final turno = datos.turnoHoy;
    final farmacia = datos.farmaciaHoy;
    if (turno == null || farmacia == null) {
      return const SafeArea(
        child: EstadoMensaje(
          icono: Icons.event_busy,
          titulo: 'Todavía no está cargado el turno de hoy',
        ),
      );
    }
    return DetalleFarmacia(
      key: ValueKey('${farmacia.id}-${turno.id}'),
      farmacia: farmacia,
      turno: turno,
    );
  }
}

/// Pantalla de detalle con botón "volver" (desde Calendario o Próximos).
class DetalleScreen extends StatelessWidget {
  const DetalleScreen({super.key, required this.farmacia, required this.turno});

  final Farmacia farmacia;
  final Turno turno;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DetalleFarmacia(farmacia: farmacia, turno: turno, conVolver: true),
    );
  }
}

/// Mapa a pantalla completa + hoja inferior con los datos de la farmacia.
class DetalleFarmacia extends StatelessWidget {
  const DetalleFarmacia({
    super.key,
    required this.farmacia,
    required this.turno,
    this.conVolver = false,
  });

  final Farmacia farmacia;
  final Turno turno;
  final bool conVolver;

  @override
  Widget build(BuildContext context) {
    final botonVolver = conVolver
        ? Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            left: 12,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              elevation: 2,
              child: IconButton(
                tooltip: 'Volver',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          )
        : null;

    if (!farmacia.tieneUbicacion) {
      // Sin coordenadas: ocultamos el mapa.
      return Container(
        color: AppColors.fondo,
        child: Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.paddingOf(context).top + (conVolver ? 64 : 16),
                16,
                24,
              ),
              children: [
                Tarjeta(
                  child: _ContenidoHoja(farmacia: farmacia, turno: turno),
                ),
              ],
            ),
            ?botonVolver,
          ],
        ),
      );
    }

    return Stack(
      children: [
        Positioned.fill(child: _Mapa(farmacia: farmacia)),
        ?botonVolver,
        DraggableScrollableSheet(
          initialChildSize: 0.46,
          minChildSize: 0.22,
          maxChildSize: 0.92,
          builder: (context, scroll) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 12)],
            ),
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.borde,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                _ContenidoHoja(farmacia: farmacia, turno: turno),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Mapa extends StatelessWidget {
  const _Mapa({required this.farmacia});

  final Farmacia farmacia;

  @override
  Widget build(BuildContext context) {
    final punto = LatLng(farmacia.lat!, farmacia.lng!);
    return ListenableBuilder(
      listenable: Ubicacion.instancia,
      builder: (context, _) {
        final pos = Ubicacion.instancia.posicion;
        return FlutterMap(
          options: MapOptions(
            initialCenter: punto,
            initialZoom: 15.5,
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
                if (pos != null)
                  Marker(
                    point: LatLng(pos.latitude, pos.longitude),
                    width: 22,
                    height: 22,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A73E8),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 4),
                        ],
                      ),
                    ),
                  ),
                Marker(
                  point: punto,
                  width: 96,
                  height: 92,
                  alignment: Alignment.topCenter,
                  child: const _PinDeTurno(),
                ),
              ],
            ),
            const SimpleAttributionWidget(
              source: Text('OpenStreetMap'),
              alignment: Alignment.topRight,
            ),
          ],
        );
      },
    );
  }
}

class _PinDeTurno extends StatelessWidget {
  const _PinDeTurno();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
          ),
          child: const Text(
            'De turno',
            style: TextStyle(
              color: AppColors.verde,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.verde,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)],
          ),
          alignment: Alignment.center,
          child: const CruzFarmacia(tamano: 20),
        ),
        CustomPaint(size: const Size(14, 10), painter: _Punta()),
      ],
    );
  }
}

class _Punta extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.verde);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ContenidoHoja extends StatelessWidget {
  const _ContenidoHoja({required this.farmacia, required this.turno});

  final Farmacia farmacia;
  final Turno turno;

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    final hc = datos.horaCambio;
    final vigente = esTurnoVigente(turno.fecha, datos.ahora, hc);
    final fin = finDeTurno(turno.fecha, hc);
    final horario =
        'Desde el ${diaCortoMinuscula(turno.fecha)} ${turno.fecha.day} a las ${hc.texto} h '
        'hasta el ${diaCortoMinuscula(fin)} ${fin.day} a las ${hc.texto} h';

    return ListenableBuilder(
      listenable: Ubicacion.instancia,
      builder: (context, _) {
        final distancia = Ubicacion.instancia.distanciaA(farmacia);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (turno.aviso.trim().isNotEmpty) ...[
              BannerAviso(texto: turno.aviso.trim()),
              const SizedBox(height: 14),
            ],
            if (farmacia.muestraFoto) ...[
              FotoFrente(url: farmacia.fotoUrl!, alto: 160),
              const SizedBox(height: 14),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (vigente) const ChipEstado.deTurno(texto: 'De turno ahora'),
                if (!vigente)
                  ChipEstado(
                    texto: 'Turno del ${fechaLarga(turno.fecha).toLowerCase()}',
                    fondo: const Color(0xFFECEFED),
                    color: AppColors.secundario,
                  ),
                if (farmacia.destacada) const ChipEstado.destacada(),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              farmacia.nombre,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            if (distancia != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'A ${textoDistancia(distancia)} de tu ubicación',
                  style: const TextStyle(color: AppColors.secundario),
                ),
              ),
            const SizedBox(height: 12),
            _Fila(icono: Icons.place_outlined, texto: farmacia.direccion),
            _Fila(icono: Icons.schedule, texto: horario),
            if (farmacia.telefono.isNotEmpty)
              _Fila(icono: Icons.call_outlined, texto: farmacia.telefono),
            if (farmacia.destacada && farmacia.servicios.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Servicios',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in farmacia.servicios)
                    Chip(
                      label: Text(s),
                      backgroundColor: AppColors.fondo,
                      side: const BorderSide(color: AppColors.borde),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => comoLlegar(context, farmacia),
                icon: const Icon(Icons.navigation),
                label: Text(
                  farmacia.tieneUbicacion ? 'Ir ahora' : 'Cómo llegar',
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (farmacia.telefono.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => llamar(context, farmacia),
                      icon: const Icon(Icons.call),
                      label: const Text('Llamar'),
                    ),
                  ),
                if (farmacia.telefono.isNotEmpty &&
                    farmacia.destacada &&
                    farmacia.whatsapp.isNotEmpty)
                  const SizedBox(width: 10),
                if (farmacia.destacada && farmacia.whatsapp.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => abrirWhatsapp(context, farmacia),
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('WhatsApp'),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            AvisoConfirmar(hayTelefono: farmacia.telefono.isNotEmpty),
          ],
        );
      },
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: AppColors.verde),
          const SizedBox(width: 12),
          Expanded(child: Text(texto, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }
}
