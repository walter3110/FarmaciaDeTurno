import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';

/// En qué situación está la ubicación del usuario.
enum EstadoUbicacion {
  /// Todavía pidiendo permiso o esperando la primera posición.
  buscando,

  /// El GPS del celular está apagado.
  gpsApagado,

  /// El usuario dijo que no (se puede volver a preguntar).
  sinPermiso,

  /// El usuario dijo "no volver a preguntar": hay que ir a Ajustes.
  bloqueado,

  /// Hay posición.
  lista,
}

/// Ubicación del usuario. Si niega el permiso, [posicion] queda en null y la
/// app sigue funcionando sin mostrar distancias.
class Ubicacion extends ChangeNotifier {
  Ubicacion._();
  static final instancia = Ubicacion._();

  Position? posicion;
  EstadoUbicacion estado = EstadoUbicacion.buscando;
  StreamSubscription<Position>? _sub;
  bool _iniciado = false;

  void _cambiar(EstadoUbicacion e) {
    estado = e;
    notifyListeners();
  }

  Future<void> iniciar() async {
    if (_iniciado) return;
    _iniciado = true;
    _cambiar(EstadoUbicacion.buscando);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _iniciado = false; // para poder reintentar cuando lo prenda
        return _cambiar(EstadoUbicacion.gpsApagado);
      }
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied) {
        _iniciado = false;
        return _cambiar(EstadoUbicacion.sinPermiso);
      }
      if (permiso == LocationPermission.deniedForever) {
        _iniciado = false;
        return _cambiar(EstadoUbicacion.bloqueado);
      }
      posicion = await Geolocator.getLastKnownPosition();
      if (posicion != null) _cambiar(EstadoUbicacion.lista);
      _sub?.cancel();
      _sub =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              distanceFilter: 50,
            ),
          ).listen((p) {
            posicion = p;
            _cambiar(EstadoUbicacion.lista);
          }, onError: (_) {});
    } catch (_) {
      // Sin ubicación: la app funciona igual.
      _iniciado = false;
      if (posicion == null) _cambiar(EstadoUbicacion.sinPermiso);
    }
  }

  ({double lat, double lng})? _puntoPrueba;

  /// Coordenadas actuales del usuario, o null si no hay.
  ({double lat, double lng})? get punto {
    if (_puntoPrueba != null) return _puntoPrueba;
    final p = posicion;
    return p == null ? null : (lat: p.latitude, lng: p.longitude);
  }

  /// Solo para tests y capturas: simula estar en un lugar.
  @visibleForTesting
  void fijarParaPruebas(double? lat, double? lng) {
    _puntoPrueba = lat == null || lng == null ? null : (lat: lat, lng: lng);
    estado = _puntoPrueba == null
        ? EstadoUbicacion.sinPermiso
        : EstadoUbicacion.lista;
    notifyListeners();
  }

  /// Vuelve a intentar (por ejemplo, después de prender el GPS).
  Future<void> reintentar() {
    if (estado == EstadoUbicacion.lista) return Future.value();
    _iniciado = false;
    return iniciar();
  }

  /// Abre los ajustes del celular que hacen falta según el problema.
  Future<void> abrirAjustes() async {
    try {
      if (estado == EstadoUbicacion.gpsApagado) {
        await Geolocator.openLocationSettings();
      } else {
        await Geolocator.openAppSettings();
      }
    } catch (_) {}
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
