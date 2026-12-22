// Panel de administración en la web (para usarlo desde la PC).
//
// Es la misma app, pero arranca directo en el panel. Se compila con:
//
//     flutter build web -t lib/main_panel.dart
//
// y se publica en Firebase Hosting (ver README, "Panel web"). Cualquiera puede
// abrir la página, pero solo el admin puede guardar: lo controlan las mismas
// reglas de Firestore que la app.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'admin/login_screen.dart';
import 'admin/panel_screen.dart';
import 'datos.dart';
import 'firebase_options.dart';
import 'theme.dart';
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
  runApp(PanelWebApp(errorFirebase: errorFirebase));
}

class PanelWebApp extends StatefulWidget {
  const PanelWebApp({super.key, this.errorFirebase});

  final Object? errorFirebase;

  @override
  State<PanelWebApp> createState() => _PanelWebAppState();
}

class _PanelWebAppState extends State<PanelWebApp> {
  DatosApp? _datos;

  @override
  void initState() {
    super.initState();
    if (widget.errorFirebase == null) _datos = DatosApp();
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
      title: 'Panel · Farmacias de Turno',
      debugShowCheckedModeBanner: false,
      theme: construirTema(),
      builder: datos == null
          ? null
          : (context, child) => DatosScope(datos: datos, child: child!),
      home: datos == null
          ? Scaffold(
              body: EstadoMensaje(
                icono: Icons.settings_outlined,
                titulo: 'Falta configurar Firebase para la web',
                texto:
                    'Corré "flutterfire configure" marcando android y web, '
                    'y volvé a compilar.\n\n${widget.errorFirebase}',
              ),
            )
          : StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                // Con sesión: el panel. Sin sesión: el login. Al entrar o
                // salir, la pantalla cambia sola.
                return snap.data == null
                    ? LoginScreen(alIngresar: () {})
                    : const PanelScreen(esInicio: true);
              },
            ),
    );
  }
}
