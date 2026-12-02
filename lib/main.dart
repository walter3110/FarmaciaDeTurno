import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'datos.dart';
import 'firebase_options.dart';
import 'screens/calendario_screen.dart';
import 'screens/hoy_screen.dart';
import 'screens/localidad_screen.dart';
import 'screens/detalle_screen.dart';
import 'theme.dart';
import 'ubicacion.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Object? errorFirebase;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    errorFirebase = e;
  }
  runApp(FarmaciasDeTurnoApp(errorFirebase: errorFirebase));
}

class FarmaciasDeTurnoApp extends StatefulWidget {
  const FarmaciasDeTurnoApp({super.key, this.errorFirebase});

  final Object? errorFirebase;

  @override
  State<FarmaciasDeTurnoApp> createState() => _FarmaciasDeTurnoAppState();
}

class _FarmaciasDeTurnoAppState extends State<FarmaciasDeTurnoApp> {
  DatosApp? _datos;

  @override
  void initState() {
    super.initState();
    if (widget.errorFirebase == null) {
      _datos = DatosApp();
      Ubicacion.instancia.iniciar();
    }
  }

  @override
  void dispose() {
    _datos?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final datos = _datos;
    return MaterialApp(
      title: 'Farmacias de Turno Alte. Brown',
      debugShowCheckedModeBanner: false,
      theme: construirTema(),
      // DatosScope arriba del Navigator: así todas las pantallas lo ven.
      builder: datos == null
          ? null
          : (context, child) => DatosScope(datos: datos, child: child!),
      home: datos != null
          ? const InicioShell()
          : Scaffold(
              body: EstadoMensaje(
                icono: Icons.settings_outlined,
                titulo: 'Falta configurar Firebase',
                texto:
                    'Corré "flutterfire configure" en la carpeta del '
                    'proyecto y volvé a abrir la app.\n\n${widget.errorFirebase}',
              ),
            ),
    );
  }
}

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
