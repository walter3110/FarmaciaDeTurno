import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'repo.dart';
import 'turno_logic.dart';

/// Estado compartido por las pantallas públicas: farmacias, hora de cambio y
/// los turnos de los próximos días, todo en tiempo real.
class DatosApp extends ChangeNotifier {
  DatosApp({DateTime Function()? reloj}) : _reloj = reloj ?? DateTime.now {
    _ahora = _reloj();
    _escucharFarmacias();
    _escucharConfig();
    _escucharVentana();
    // Revisa cada 30 s si cambió el turno (por ejemplo, a las 8:30).
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _tic());
  }

  final DateTime Function() _reloj;
  late DateTime _ahora;
  Timer? _timer;

  StreamSubscription? _subFarmacias, _subConfig, _subTurnos;
  DateTime? _ventanaDesde;

  Map<String, Farmacia> farmacias = {};
  bool farmaciasCargadas = false;
  HoraCambio horaCambio = HoraCambio.porDefecto;
  final Map<String, Turno> _turnos = {};
  bool turnosCargados = false;

  /// true si los datos vienen solo de la caché porque no hay internet.
  bool sinConexion = false;
  Object? error;

  DateTime get ahora => _ahora;
  DateTime get fechaVigente => fechaTurnoVigente(_ahora, horaCambio);
  bool get cargando => !farmaciasCargadas || !turnosCargados;

  Turno? get turnoHoy => _turnos[idDeFecha(fechaVigente)];
  Farmacia? get farmaciaHoy =>
      turnoHoy == null ? null : farmacias[turnoHoy!.farmaciaId];

  /// Los [n] turnos siguientes al vigente que estén cargados.
  List<Turno> proximos([int n = 3]) {
    final res = <Turno>[];
    final v = fechaVigente;
    for (var i = 1; i <= n; i++) {
      final t = _turnos[idDeFecha(DateTime(v.year, v.month, v.day + i))];
      if (t != null) res.add(t);
    }
    return res;
  }

  void _tic() {
    final antes = fechaVigente;
    _ahora = _reloj();
    if (!mismoDia(antes, fechaVigente)) _escucharVentana();
    notifyListeners();
  }

  /// Fuerza a reintentar las suscripciones (botón "Reintentar").
  void reintentar() {
    error = null;
    _escucharFarmacias();
    _escucharConfig();
    _ventanaDesde = null;
    _escucharVentana();
    notifyListeners();
  }

  void _escucharFarmacias() {
    _subFarmacias?.cancel();
    _subFarmacias = Repo.instancia.farmacias().listen((q) {
      farmacias = {for (final d in q.docs) d.id: Farmacia.fromDoc(d)};
      farmaciasCargadas = true;
      _actualizarConexion(q);
      notifyListeners();
    }, onError: _onError);
  }

  void _escucharConfig() {
    _subConfig?.cancel();
    _subConfig = Repo.instancia.horaCambio().listen(
      (h) {
        final antes = fechaVigente;
        horaCambio = h;
        if (!mismoDia(antes, fechaVigente)) _escucharVentana();
        notifyListeners();
      },
      onError: (_) {
        /* si falla, queda 08:30 */
      },
    );
  }

  void _escucharVentana() {
    // Del día anterior a 5 días después: cubre el vigente y los próximos.
    final hoy = DateTime(_ahora.year, _ahora.month, _ahora.day);
    final desde = DateTime(hoy.year, hoy.month, hoy.day - 1);
    if (_ventanaDesde != null && mismoDia(_ventanaDesde!, desde)) return;
    _ventanaDesde = desde;
    final hasta = DateTime(hoy.year, hoy.month, hoy.day + 5);
    _subTurnos?.cancel();
    _subTurnos = Repo.instancia.turnosEntre(desde, hasta).listen((q) {
      _turnos
        ..clear()
        ..addEntries(q.docs.map((d) => MapEntry(d.id, Turno.fromDoc(d))));
      turnosCargados = true;
      _actualizarConexion(q);
      notifyListeners();
    }, onError: _onError);
  }

  void _actualizarConexion(QuerySnapshot q) {
    error = null;
    sinConexion = q.metadata.isFromCache;
  }

  void _onError(Object e) {
    error = e;
    farmaciasCargadas = true;
    turnosCargados = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subFarmacias?.cancel();
    _subConfig?.cancel();
    _subTurnos?.cancel();
    super.dispose();
  }
}

/// Pone [DatosApp] a disposición de todo el árbol de widgets.
class DatosScope extends InheritedNotifier<DatosApp> {
  const DatosScope({super.key, required DatosApp datos, required super.child})
    : super(notifier: datos);

  static DatosApp of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DatosScope>()!.notifier!;
}
