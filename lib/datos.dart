import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'preferencias.dart';
import 'repo.dart';
import 'turno_logic.dart';

/// Estado compartido por las pantallas públicas: localidades, farmacias,
/// hora de cambio y los turnos de la localidad elegida, todo en tiempo real.
class DatosApp extends ChangeNotifier {
  DatosApp({DateTime Function()? reloj, Preferencias? preferencias})
    : _reloj = reloj ?? ahoraArgentina,
      _prefs = preferencias ?? PreferenciasDelCelular(),
      _fijo = false {
    _ahora = _reloj();
    _iniciar();
    // Revisa cada 30 s si cambió el turno (por ejemplo, a las 8:00).
    // El reloj de cuenta regresiva además llama a actualizarAhora() en el
    // segundo exacto del cambio.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _tic());
  }

  /// Solo para tests y capturas: datos fijos, sin conectarse a Firebase.
  @visibleForTesting
  DatosApp.fijo({
    required DateTime Function() reloj,
    Map<String, Farmacia> farmacias = const {},
    List<Turno> turnos = const [],
    List<Localidad> localidades = const [
      Localidad(id: 'prueba', nombre: 'Localidad Prueba', orden: 1),
    ],
    String? localidadId = 'prueba',
    this.horaCambio = HoraCambio.porDefecto,
    this.sinConexion = false,
    this.ultimaSincronizacion,
  }) : _reloj = reloj, // ignore: prefer_initializing_formals
       _prefs = PreferenciasEnMemoria(),
       _fijo = true {
    _ahora = _reloj();
    this.farmacias = Map.of(farmacias);
    this.localidades = List.of(localidades);
    _localidadId = localidadId;
    for (final t in turnos) {
      _turnos[t.id] = t;
    }
    farmaciasCargadas = true;
    turnosCargados = true;
    localidadesCargadas = true;
    _prefsLeidas = true;
  }

  final DateTime Function() _reloj;
  final Preferencias _prefs;
  final bool _fijo;
  late DateTime _ahora;
  Timer? _timer;

  StreamSubscription? _subFarmacias, _subConfig, _subTurnos, _subLocalidades;
  String? _ventanaClave;

  /// Todas las farmacias de todas las localidades.
  Map<String, Farmacia> farmacias = {};
  bool farmaciasCargadas = false;

  /// Todas las localidades (activas e inactivas), ordenadas por `orden`.
  List<Localidad> localidades = [];
  bool localidadesCargadas = false;
  String? _localidadId;
  bool _prefsLeidas = false;

  HoraCambio horaCambio = HoraCambio.porDefecto;
  final Map<String, Turno> _turnos = {};
  bool turnosCargados = false;

  /// true si los datos vienen solo de la caché porque no hay internet.
  bool sinConexion = false;

  /// Última vez que llegaron datos del servidor (no de la caché).
  DateTime? ultimaSincronizacion;
  Object? error;

  // ---------- Localidad ----------

  List<Localidad> get localidadesActivas =>
      localidades.where((l) => l.activa).toList();

  String? get localidadId => _localidadId;

  Localidad? get localidad {
    for (final l in localidades) {
      if (l.id == _localidadId) return l;
    }
    return null;
  }

  /// Hay varias localidades activas y el usuario todavía no eligió una.
  bool get necesitaElegirLocalidad =>
      localidadesCargadas &&
      _prefsLeidas &&
      _localidadId == null &&
      localidadesActivas.length > 1;

  /// No hay ninguna localidad activa cargada (por ejemplo, antes de migrar).
  bool get sinLocalidades =>
      localidadesCargadas && _prefsLeidas && localidadesActivas.isEmpty;

  /// Primera apertura sin internet: nunca se sincronizó y la caché está vacía.
  bool get faltaPrimeraDescarga =>
      sinConexion &&
      ultimaSincronizacion == null &&
      localidadesCargadas &&
      localidades.isEmpty;

  Future<void> elegirLocalidad(String id) async {
    if (_localidadId == id) return;
    _localidadId = id;
    _turnos.clear();
    turnosCargados = false;
    _ventanaClave = null;
    _escucharVentana();
    notifyListeners();
    if (!_fijo) await _prefs.guardar(kPrefLocalidad, id);
  }

  /// Usa la guardada si sigue activa; si hay una sola activa, esa.
  void _resolverLocalidad() {
    if (!localidadesCargadas || !_prefsLeidas) return;
    final activas = localidadesActivas;
    if (_localidadId != null && !activas.any((l) => l.id == _localidadId)) {
      _localidadId = null;
      _turnos.clear();
      turnosCargados = false;
      _ventanaClave = null;
    }
    if (_localidadId == null && activas.length == 1) {
      elegirLocalidad(activas.first.id);
    }
  }

  /// Farmacias de la localidad elegida.
  List<Farmacia> get farmaciasDeLocalidad => [
    for (final f in farmacias.values)
      if (f.localidadId == _localidadId) f,
  ];

  // ---------- Turnos ----------

  /// Hora actual de Argentina (ver [ahoraArgentina]).
  DateTime get ahora => _ahora;

  /// Fecha del turno vigente, como fecha local sin hora.
  DateTime get fechaVigente => soloFecha(fechaTurnoVigente(_ahora, horaCambio));
  bool get cargando =>
      !localidadesCargadas ||
      !farmaciasCargadas ||
      (_localidadId != null && !turnosCargados);

  Turno? turnoDe(DateTime fecha) => _turnos[idDeFecha(fecha)];
  Turno? get turnoHoy => turnoDe(fechaVigente);

  /// Farmacias de un turno (se saltean los IDs que ya no existen).
  List<Farmacia> farmaciasDe(Turno? t) => [
    for (final id in t?.farmaciaIds ?? const <String>[])
      if (farmacias[id] != null) farmacias[id]!,
  ];

  List<Farmacia> get farmaciasHoy => farmaciasDe(turnoHoy);

  /// Los [n] turnos siguientes al vigente que estén cargados.
  List<Turno> proximos([int n = 3]) {
    final res = <Turno>[];
    final v = fechaVigente;
    for (var i = 1; i <= n; i++) {
      final t = turnoDe(DateTime(v.year, v.month, v.day + i));
      if (t != null) res.add(t);
    }
    return res;
  }

  /// Lee el reloj en este momento (hora de Argentina). Lo usa la cuenta
  /// regresiva para actualizarse cada segundo con el mismo reloj que la app.
  DateTime horaActual() => _reloj();

  /// Vuelve a leer la hora y, si cambió el turno, actualiza todo.
  void actualizarAhora() => _tic();

  void _tic() {
    final antes = fechaVigente;
    _ahora = _reloj();
    if (!_fijo && !mismoDia(antes, fechaVigente)) _escucharVentana();
    notifyListeners();
  }

  // ---------- Suscripciones ----------

  Future<void> _iniciar() async {
    _escucharLocalidades();
    _escucharFarmacias();
    _escucharConfig();
    try {
      _localidadId = await _prefs.leer(kPrefLocalidad);
      final sync = await _prefs.leer(kPrefUltimaSync);
      ultimaSincronizacion = sync == null ? null : DateTime.tryParse(sync);
    } catch (_) {
      // Sin preferencias guardadas: se elige de nuevo.
    }
    _prefsLeidas = true;
    _resolverLocalidad();
    _escucharVentana();
    notifyListeners();
  }

  /// Fuerza a reintentar las suscripciones (botón "Reintentar").
  void reintentar() {
    if (_fijo) return;
    error = null;
    _escucharLocalidades();
    _escucharFarmacias();
    _escucharConfig();
    _ventanaClave = null;
    _escucharVentana();
    notifyListeners();
  }

  void _escucharLocalidades() {
    _subLocalidades?.cancel();
    _subLocalidades = Repo.instancia.localidades().listen((q) {
      localidades = [for (final d in q.docs) Localidad.fromDoc(d)];
      localidadesCargadas = true;
      _actualizarConexion(q);
      _resolverLocalidad();
      notifyListeners();
    }, onError: _onError);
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
        /* si falla, queda la hora por defecto */
      },
    );
  }

  /// Escucha los turnos del mes actual y del siguiente completos (más el día
  /// anterior). Así quedan en la caché del celular para usar sin internet.
  void _escucharVentana() {
    if (_fijo || !_prefsLeidas) return;
    final loc = _localidadId;
    if (loc == null) {
      _subTurnos?.cancel();
      return;
    }
    final (desde, hasta) = ventanaDeTurnos(_ahora);
    final clave = '$loc ${idDeFecha(desde)}';
    if (_ventanaClave == clave) return;
    _ventanaClave = clave;
    _subTurnos?.cancel();
    _subTurnos = Repo.instancia.turnosEntre(loc, desde, hasta).listen((q) {
      if (_localidadId != loc) return; // cambió de localidad en el medio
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
    if (!sinConexion) {
      final ahora = DateTime.now();
      // No escribir en el celular más de una vez por minuto.
      if (ultimaSincronizacion == null ||
          ahora.difference(ultimaSincronizacion!).inMinutes >= 1) {
        ultimaSincronizacion = ahora;
        _prefs.guardar(kPrefUltimaSync, ahora.toIso8601String());
      }
    }
  }

  void _onError(Object e) {
    error = e;
    farmaciasCargadas = true;
    turnosCargados = true;
    localidadesCargadas = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subFarmacias?.cancel();
    _subConfig?.cancel();
    _subTurnos?.cancel();
    _subLocalidades?.cancel();
    super.dispose();
  }
}

/// Rango de turnos que se mantiene descargado: desde el día anterior (o el
/// 1.º del mes, si es antes) hasta el último día del mes siguiente.
(DateTime, DateTime) ventanaDeTurnos(DateTime ahora) {
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  final ayer = DateTime(hoy.year, hoy.month, hoy.day - 1);
  final primeroDelMes = DateTime(hoy.year, hoy.month, 1);
  final desde = ayer.isBefore(primeroDelMes) ? ayer : primeroDelMes;
  final hasta = DateTime(hoy.year, hoy.month + 2, 0);
  return (desde, hasta);
}

/// Pone [DatosApp] a disposición de todo el árbol de widgets.
class DatosScope extends InheritedNotifier<DatosApp> {
  const DatosScope({super.key, required DatosApp datos, required super.child})
    : super(notifier: datos);

  static DatosApp of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DatosScope>()!.notifier!;
}
