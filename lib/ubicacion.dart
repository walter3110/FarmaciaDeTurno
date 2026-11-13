import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';

/// Ubicación del usuario. Si niega el permiso, [posicion] queda en null y la
/// app sigue funcionando sin mostrar distancias.
class Ubicacion extends ChangeNotifier {
  Ubicacion._();
  static final instancia = Ubicacion._();

  Position? posicion;
  StreamSubscription<Position>? _sub;
  bool _iniciado = false;

  Future<void> iniciar() async {
    if (_iniciado) return;
    _iniciado = true;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        return;
      }
      posicion = await Geolocator.getLastKnownPosition();
      if (posicion != null) notifyListeners();
      _sub =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              distanceFilter: 50,
            ),
          ).listen((p) {
            posicion = p;
            notifyListeners();
          }, onError: (_) {});
    } catch (_) {
      // Sin ubicación: no pasa nada.
    }
  }

  /// Distancia en metros hasta la farmacia, o null si no se puede calcular.
  double? distanciaA(Farmacia f) {
    final p = posicion;
    if (p == null || !f.tieneUbicacion) return null;
    return Geolocator.distanceBetween(p.latitude, p.longitude, f.lat!, f.lng!);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

/// "350 m" o "1,2 km"
String textoDistancia(double metros) {
  if (metros < 1000) return '${(metros / 10).round() * 10} m';
  return '${(metros / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}
