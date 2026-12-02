import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'datos.dart';
import 'firebase_options.dart';
import 'screens/inicio_shell.dart';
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
    // Caché offline explícita y sin límite: los turnos descargados quedan en
    // el celular y la app funciona sin internet. Tiene que ir antes de
    // cualquier otro uso de Firestore.
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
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
