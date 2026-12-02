import 'package:material_ui/material_ui.dart';

import '../datos.dart';
import '../theme.dart';
import '../widgets.dart';
import 'calendario_screen.dart';
import 'detalle_screen.dart';
import 'hoy_screen.dart';
import 'localidad_screen.dart';

/// Barra inferior: Hoy · Mapa · Calendario.
class InicioShell extends StatefulWidget {
  const InicioShell({super.key});

  @override
  State<InicioShell> createState() => _InicioShellState();
}

class _InicioShellState extends State<InicioShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final datos = DatosScope.of(context);
    // Primera apertura sin internet y sin nada guardado.
    if (datos.faltaPrimeraDescarga) {
      return Scaffold(
        body: SafeArea(
          child: EstadoMensaje(
            icono: Icons.wifi_off,
            titulo:
                'Necesitás internet la primera vez para descargar los '
                'turnos',
            texto:
                'Conectate a una red wifi o a los datos del celular. '
                'Después la app funciona también sin conexión.',
            accion: datos.reintentar,
          ),
        ),
      );
    }
    // Primera apertura con varias localidades: "¿Dónde estás?".
    if (datos.necesitaElegirLocalidad) return const ElegirLocalidadScreen();
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HoyScreen(onVerMapa: () => setState(() => _tab = 1)),
          const MapaHoyScreen(),
          const CalendarioScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.borde)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Hoy',
            ),
            NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map),
              label: 'Mapa',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Calendario',
            ),
          ],
        ),
      ),
    );
  }
}
