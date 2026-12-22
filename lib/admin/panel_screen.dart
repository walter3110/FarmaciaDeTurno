import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets.dart';
import 'admin_theme.dart';
import 'cambiar_turno_screen.dart';
import 'cargar_mes_screen.dart';
import 'editar_farmacia_screen.dart';
import 'gestion_screen.dart';
import 'localidad_admin.dart';
import 'localidades_screen.dart';
import 'mapa_farmacias_screen.dart';

class PanelScreen extends StatefulWidget {
  const PanelScreen({super.key, this.esInicio = false});

  /// true en el panel web, donde el panel es la página principal: al cerrar
  /// sesión no se vuelve atrás (aparece solo el login).
  final bool esInicio;

  @override
  State<PanelScreen> createState() => _PanelScreenState();
}

class _PanelScreenState extends State<PanelScreen> {
  late Future<bool> _hayQueMigrar = Repo.instancia.hayQueMigrar();
  bool _migrando = false;

  Future<void> _cerrarSesion() async {
    await FirebaseAuth.instance.signOut();
    if (mounted && !widget.esInicio) Navigator.of(context).pop();
  }

  Future<void> _datosDeEjemplo() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Cargar datos de ejemplo'),
        content: const Text(
          'Se crea la "Localidad de ejemplo" (inactiva: el público no la ve) '
          'con 3 farmacias ficticias y turnos rotativos para este mes y el '
          'que viene. Los domingos hay dos farmacias de turno.\n\n'
          'No toca las localidades ni los turnos reales.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Cargar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await Repo.instancia.cargarDatosDeEjemplo();
      LocalidadAdmin.instancia.value = kLocalidadEjemplo.id;
      if (mounted) {
        avisar(
          context,
          'Datos de ejemplo cargados en "${kLocalidadEjemplo.nombre}"',
        );
      }
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  Future<void> _migrar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Migrar datos a localidades'),
        content: const Text(
          'Se crea la localidad Claypole, se le asigna a las farmacias que no '
          'tienen localidad y se copian todos los turnos a Claypole.\n\n'
          'No se borra nada: los turnos viejos quedan como estaban.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Migrar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _migrando = true);
    try {
      final r = await Repo.instancia.migrarALocalidades();
      LocalidadAdmin.instancia.value = kLocalidadInicial.id;
      if (!mounted) return;
      setState(() => _hayQueMigrar = Future.value(false));
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Migración terminada'),
          content: Text(
            'Se copiaron ${r.turnosCopiados} turnos a Claypole y se asignó la '
            'localidad a ${r.farmaciasActualizadas} farmacias.\n\n'
            'Revisá en la app (Hoy y Calendario) que los turnos se vean bien, '
            'por ejemplo los de diciembre.\n\n'
            'La colección vieja "turnos" NO se borró. Cuando estés seguro de '
            'que todo está bien, borrala a mano desde la consola de Firebase '
            '(Firestore Database > turnos > Eliminar colección).',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) avisar(context, mensajeDeError(e), error: true);
    } finally {
      if (mounted) setState(() => _migrando = false);
    }
  }

  void _ir(Widget pantalla) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => pantalla));

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    return ValueListenableBuilder(
      valueListenable: LocalidadAdmin.instancia,
      builder: (context, _, _) => _construir(datos),
    );
  }

  Widget _construir(DatosApp datos) {
    final loc = LocalidadAdmin.instancia.actual(datos);
    final idsLocalidades = {for (final l in datos.localidades) l.id};
    final farmacias = [
      for (final f in datos.farmacias.values)
        if (loc != null && f.localidadId == loc.id) f,
    ];
    final sinLocalidad = [
      for (final f in datos.farmacias.values)
        if (!idsLocalidades.contains(f.localidadId)) f,
    ];

    return Scaffold(
      appBar: adminAppBar(
        'Panel',
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Más opciones',
            onSelected: (v) {
              if (v == 'gestion') _ir(const GestionScreen());
              if (v == 'mapa') _ir(const MapaFarmaciasScreen());
              if (v == 'localidades') _ir(const LocalidadesScreen());
              if (v == 'ejemplo') _datosDeEjemplo();
              if (v == 'salir') _cerrarSesion();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'gestion', child: Text('Gestión comercial')),
              PopupMenuItem(value: 'mapa', child: Text('Mapa de farmacias')),
              PopupMenuItem(value: 'localidades', child: Text('Localidades')),
              PopupMenuItem(
                value: 'ejemplo',
                child: Text('Cargar datos de ejemplo'),
              ),
              PopupMenuItem(value: 'salir', child: Text('Cerrar sesión')),
            ],
          ),
        ],
      ),
      body: AnchoAdmin(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FutureBuilder<bool>(
              future: _hayQueMigrar,
              builder: (context, snap) => snap.data == true
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _TarjetaMigracion(
                        migrando: _migrando,
                        onMigrar: _migrar,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            _SelectorLocalidadAdmin(datos: datos, actual: loc),
            const SizedBox(height: 16),
            if (loc == null)
              const Tarjeta(
                child: Text(
                  'Todavía no hay localidades. Si venís de la versión anterior, '
                  'tocá "Migrar datos a localidades". Si no, creá una desde el '
                  'menú > Localidades.',
                  style: TextStyle(color: AppColors.secundario),
                ),
              )
            else ...[
              _TarjetaDeTurnoHoy(
                localidad: loc,
                fecha: datos.fechaVigente,
                farmacias: datos.farmacias,
                onCambiar: () => _ir(const CambiarTurnoScreen()),
                onCargarMes: () => _ir(const CargarMesScreen()),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _ir(const MapaFarmaciasScreen()),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Mapa de farmacias y turnos'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _ir(const GestionScreen()),
                icon: const Icon(Icons.event_note),
                label: const Text('Gestión comercial: estados y visitas'),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Farmacias de ${loc.nombre}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.adminOscuro,
                    ),
                    onPressed: () => _ir(const EditarFarmaciaScreen()),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!datos.farmaciasCargadas)
                const Center(child: CircularProgressIndicator())
              else if (farmacias.isEmpty)
                const Tarjeta(
                  child: Text(
                    'Todavía no hay farmacias en esta localidad. Tocá "Agregar" '
                    'para cargar la primera.',
                    style: TextStyle(color: AppColors.secundario),
                  ),
                )
              else
                for (final f in farmacias) ...[
                  _FilaFarmacia(
                    farmacia: f,
                    onTap: () => _ir(EditarFarmaciaScreen(farmacia: f)),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
            if (sinLocalidad.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'Farmacias sin localidad',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4, bottom: 10),
                child: Text(
                  'No aparecen en la app hasta que les asignes una localidad.',
                  style: TextStyle(color: AppColors.secundario),
                ),
              ),
              for (final f in sinLocalidad) ...[
                _FilaFarmacia(
                  farmacia: f,
                  onTap: () => _ir(EditarFarmaciaScreen(farmacia: f)),
                ),
                const SizedBox(height: 10),
              ],
            ],
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _cerrarSesion,
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaMigracion extends StatelessWidget {
  const _TarjetaMigracion({required this.migrando, required this.onMigrar});

  final bool migrando;
  final VoidCallback onMigrar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.aviso,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF2C66D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hay datos de la versión anterior',
            style: TextStyle(
              color: AppColors.avisoTexto,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Los turnos todavía están en el formato de antes (solo Claypole). '
            'Pasalos a la estructura por localidades para que la app los '
            'muestre.',
            style: TextStyle(color: AppColors.avisoTexto),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.adminOscuro,
            ),
            onPressed: migrando ? null : onMigrar,
            child: migrando
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Text('Migrar datos a localidades'),
          ),
        ],
      ),
    );
  }
}

class _SelectorLocalidadAdmin extends StatelessWidget {
  const _SelectorLocalidadAdmin({required this.datos, required this.actual});

  final DatosApp datos;
  final Localidad? actual;

  @override
  Widget build(BuildContext context) {
    if (datos.localidades.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borde),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.location_city_outlined,
            color: AppColors.adminOscuro,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: actual?.id,
                items: [
                  for (final l in datos.localidades)
                    DropdownMenuItem(
                      value: l.id,
                      child: Text(
                        l.activa ? l.nombre : '${l.nombre} (inactiva)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (id) => LocalidadAdmin.instancia.value = id,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaDeTurnoHoy extends StatelessWidget {
  const _TarjetaDeTurnoHoy({
    required this.localidad,
    required this.fecha,
    required this.farmacias,
    required this.onCambiar,
    required this.onCargarMes,
  });

  final Localidad localidad;
  final DateTime fecha;
  final Map<String, Farmacia> farmacias;
  final VoidCallback onCambiar;
  final VoidCallback onCargarMes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.adminOscuro,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'De turno hoy en ${localidad.nombre}',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 4),
          StreamBuilder<Turno?>(
            stream: Repo.instancia.turnoEnVivo(localidad.id, fecha),
            builder: (context, snap) {
              final ids = snap.data?.farmaciaIds ?? const <String>[];
              if (ids.isEmpty) {
                return Text(
                  snap.connectionState == ConnectionState.waiting
                      ? 'Buscando...'
                      : 'Sin turno cargado',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final id in ids) ...[
                    Text(
                      farmacias[id]?.nombre ?? 'Farmacia borrada',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (farmacias[id] != null)
                      Text(
                        farmacias[id]!.direccion,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.adminOscuro,
                  ),
                  onPressed: onCambiar,
                  child: const Text('Cambiar turno'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.transparent,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  onPressed: onCargarMes,
                  child: const Text('Cargar mes'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilaFarmacia extends StatelessWidget {
  const _FilaFarmacia({required this.farmacia, required this.onTap});

  final Farmacia farmacia;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foto = farmacia.fotoUrl ?? '';
    return Tarjeta(
      padding: const EdgeInsets.all(10),
      onTap: onTap,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 56,
              height: 56,
              child: foto.isNotEmpty
                  ? Image.network(
                      foto,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _SinFoto(),
                    )
                  : const _SinFoto(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  farmacia.nombre,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                  ),
                ),
                Text(
                  farmacia.direccion,
                  style: const TextStyle(color: AppColors.secundario),
                ),
              ],
            ),
          ),
          farmacia.destacada
              ? const ChipEstado.destacada()
              : const ChipEstado(
                  texto: 'Básico',
                  fondo: Color(0xFFECEFED),
                  color: AppColors.secundario,
                ),
        ],
      ),
    );
  }
}

class _SinFoto extends StatelessWidget {
  const _SinFoto();

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.verdeClaro,
    alignment: Alignment.center,
    child: const Icon(Icons.storefront, color: AppColors.verde),
  );
}
