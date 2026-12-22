import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'admin_theme.dart';
import 'panel_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.alIngresar});

  /// Qué hacer al entrar. Si es null, abre el panel en lugar del login (app).
  /// En el panel web la pantalla cambia sola al detectar la sesión.
  final VoidCallback? alIngresar;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _clave = TextEditingController();
  bool _cargando = false;
  bool _ocultar = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _clave.text,
      );
      if (!mounted) return;
      if (widget.alIngresar != null) {
        widget.alIngresar!();
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const PanelScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(
        () => _error = switch (e.code) {
          'invalid-email' => 'El email no es válido.',
          'user-disabled' => 'Este usuario está deshabilitado.',
          'network-request-failed' => 'Sin conexión. Probá de nuevo.',
          'too-many-requests' => 'Demasiados intentos. Esperá unos minutos.',
          _ => 'Email o contraseña incorrectos.',
        },
      );
    } catch (e) {
      setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: adminAppBar('Administrador'),
      body: AnchoAdmin(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Ingresá con tu cuenta de administrador',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _clave,
              obscureText: _ocultar,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _entrar(),
              decoration: InputDecoration(
                labelText: 'Contraseña',
                suffixIcon: IconButton(
                  tooltip: _ocultar ? 'Mostrar' : 'Ocultar',
                  icon: Icon(
                    _ocultar ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _ocultar = !_ocultar),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.adminOscuro,
              ),
              onPressed: _cargando ? null : _entrar,
              child: _cargando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Ingresar'),
            ),
          ],
        ),
      ),
    );
  }
}
