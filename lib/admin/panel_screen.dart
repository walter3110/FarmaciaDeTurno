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

class PanelScreen extends StatelessWidget {
  const PanelScreen({super.key});

  Future<void> _cerrarSesion(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _datosDeEjemplo(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Cargar datos de ejemplo'),
        content: const Text(
          'Se crean 3 farmacias ficticias ("Farmacia Ejemplo 1, 2 y 3") y '
          'turnos rotativos para este mes y el que viene. '
          'Los turnos de esos meses que ya estén cargados se reemplazan.\n\n'
          'Usalo solo para probar.',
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
    if (ok != true || !context.mounted) return;
    try {
      await Repo.instancia.cargarDatosDeEjemplo();
      if (context.mounted) avisar(context, 'Datos de ejemplo cargados');
    } catch (e) {
      if (context.mounted) avisar(context, mensajeDeError(e), error: true);
    }
  }

  void _ir(BuildContext context, Widget pantalla) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => pantalla));

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    final farmacias = datos.farmacias.values.toList();
    final hoy = datos.farmaciaHoy;

    return Scaffold(
      appBar: adminAppBar(
        'Panel',
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Más opciones',
            onSelected: (v) {
              if (v == 'ejemplo') _datosDeEjemplo(context);
              if (v == 'salir') _cerrarSesion(context);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'ejemplo',
                child: Text('Cargar datos de ejemplo'),
              ),
              PopupMenuItem(value: 'salir', child: Text('Cerrar sesión')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.adminOscuro,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'De turno hoy',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                ),
                const SizedBox(height: 4),
                Text(
                  hoy?.nombre ?? 'Sin turno cargado',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (hoy != null)
                  Text(
                    hoy.direccion,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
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
                        onPressed: () =>
                            _ir(context, const CambiarTurnoScreen()),
                        child: const Text('Cambiar turno'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        onPressed: () => _ir(context, const CargarMesScreen()),
                        child: const Text('Cargar mes'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Farmacias',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.adminOscuro,
                ),
                onPressed: () => _ir(context, const EditarFarmaciaScreen()),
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
                'Todavía no hay farmacias. Tocá "Agregar" para cargar la primera, '
                'o usá "Cargar datos de ejemplo" del menú para probar.',
                style: TextStyle(color: AppColors.secundario),
              ),
            )
          else
            for (final f in farmacias) ...[
              _FilaFarmacia(
                farmacia: f,
                onTap: () => _ir(context, EditarFarmaciaScreen(farmacia: f)),
              ),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _cerrarSesion(context),
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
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
