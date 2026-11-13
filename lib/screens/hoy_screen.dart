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
import 'detalle_screen.dart';

class HoyScreen extends StatelessWidget {
  const HoyScreen({super.key, required this.onVerMapa});

  final VoidCallback onVerMapa;

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final altoEncabezado = topInset + 210;

    return ListenableBuilder(
      listenable: Ubicacion.instancia,
      builder: (context, _) => SingleChildScrollView(
        child: Stack(
          children: [
            _Encabezado(alto: altoEncabezado, ahora: datos.ahora),
            Padding(
              padding: EdgeInsets.fromLTRB(16, altoEncabezado - 52, 16, 24),
              child: _Contenido(datos: datos, onVerMapa: onVerMapa),
            ),
          ],
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.alto, required this.ahora});

  final double alto;
  final DateTime ahora;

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
      height: alto,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.verde,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 18,
        20,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mantener presionado abre el login de administrador (oculto).
          GestureDetector(
            onLongPress: () => _abrirAdmin(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: const CruzFarmacia(tamano: 20),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Turnos Claypole',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            fechaLarga(ahora),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Farmacia de turno hoy',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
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

    final turno = datos.turnoHoy;
    final farmacia = datos.farmaciaHoy;
    final proximos = datos.proximos(3);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (turno != null && turno.aviso.trim().isNotEmpty) ...[
          BannerAviso(texto: turno.aviso.trim()),
          const SizedBox(height: 12),
        ],
        if (turno == null || farmacia == null)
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
          _TarjetaTurno(
            farmacia: farmacia,
            turno: turno,
            ahora: datos.ahora,
            horaCambio: datos.horaCambio,
            onVerMapa: onVerMapa,
          ),
        if (datos.sinConexion) ...[
          const SizedBox(height: 12),
          const FranjaSinConexion(),
        ],
        const SizedBox(height: 26),
        const Text(
          'Próximos turnos',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (proximos.isEmpty)
          const Text(
            'Todavía no están cargados los próximos días.',
            style: TextStyle(color: AppColors.secundario),
          )
        else
          for (final t in proximos) ...[
            _FilaProximo(turno: t, farmacia: datos.farmacias[t.farmaciaId]),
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
      elevation: 3,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(20),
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
                  const ChipEstado.abierta(),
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
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaProximo extends StatelessWidget {
  const _FilaProximo({required this.turno, required this.farmacia});

  final Turno turno;
  final Farmacia? farmacia;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: farmacia == null
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    DetalleScreen(farmacia: farmacia!, turno: turno),
              ),
            ),
      child: Row(
        children: [
          CajaFecha(fecha: turno.fecha),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  farmacia?.nombre ?? 'Farmacia no encontrada',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                  ),
                ),
                if (farmacia != null)
                  Text(
                    farmacia!.direccion,
                    style: const TextStyle(color: AppColors.secundario),
                  ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.secundario),
        ],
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
      width: 52,
      height: 56,
      decoration: BoxDecoration(
        color: resaltada ? AppColors.verde : AppColors.verdeClaro,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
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
