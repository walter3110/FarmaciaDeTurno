import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'gestion.dart';
import 'models.dart';
import 'turno_logic.dart';

/// Localidad a la que se migran los datos viejos (de cuando la app era solo
/// de Claypole).
const kLocalidadInicial = Localidad(
  id: 'claypole',
  nombre: 'Claypole',
  orden: 1,
  activa: true,
);

/// Localidad donde se cargan los datos de ejemplo. Está inactiva para que el
/// público nunca la vea.
const kLocalidadEjemplo = Localidad(
  id: 'ejemplo',
  nombre: 'Localidad de ejemplo',
  orden: 999,
  activa: false,
);

/// Resultado de "Migrar datos a localidades".
class ResultadoMigracion {
  const ResultadoMigracion({
    required this.turnosCopiados,
    required this.farmaciasActualizadas,
  });

  final int turnosCopiados;
  final int farmaciasActualizadas;
}

/// Acceso a Firestore y Storage. Toda la app pasa por acá.
class Repo {
  Repo._();
  static final instancia = Repo._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _farmacias =>
      _db.collection('farmacias');
  CollectionReference<Map<String, dynamic>> get _localidades =>
      _db.collection('localidades');
  CollectionReference<Map<String, dynamic>> _turnos(String localidadId) =>
      _localidades.doc(localidadId).collection('turnos');

  /// Colección de antes de las localidades. Solo se lee para migrar.
  CollectionReference<Map<String, dynamic>> get _turnosViejos =>
      _db.collection('turnos');
  DocumentReference<Map<String, dynamic>> get _config =>
      _db.collection('config').doc('general');

  Query<Map<String, dynamic>> _rango(
    String localidadId,
    DateTime desde,
    DateTime hasta,
  ) =>
      _turnos(localidadId)
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: idDeFecha(desde))
          .where(FieldPath.documentId, isLessThanOrEqualTo: idDeFecha(hasta))
          .orderBy(FieldPath.documentId);

  // ---------- Lectura (tiempo real) ----------

  /// Todas las farmacias (de todas las localidades).
  Stream<QuerySnapshot<Map<String, dynamic>>> farmacias() =>
      _farmacias.orderBy('nombre').snapshots(includeMetadataChanges: true);

  /// Todas las localidades, ordenadas por `orden` (activas e inactivas).
  Stream<QuerySnapshot<Map<String, dynamic>>> localidades() =>
      _localidades.orderBy('orden').snapshots(includeMetadataChanges: true);

  /// Turnos de [localidadId] entre [desde] y [hasta] (ambos incluidos),
  /// ordenados por fecha. Funciona porque el ID es la fecha yyyy-MM-dd.
  Stream<QuerySnapshot<Map<String, dynamic>>> turnosEntre(
    String localidadId,
    DateTime desde,
    DateTime hasta,
  ) =>
      _rango(localidadId, desde, hasta).snapshots(includeMetadataChanges: true);

  /// Un solo turno en tiempo real (panel: "De turno hoy").
  Stream<Turno?> turnoEnVivo(String localidadId, DateTime fecha) =>
      _turnos(localidadId)
          .doc(idDeFecha(fecha))
          .snapshots()
          .map((d) => d.exists ? Turno.fromDoc(d) : null);

  Stream<HoraCambio> horaCambio() => _config.snapshots().map(
    (d) => HoraCambio.parse(d.data()?['horaCambio'] as String?),
  );

  Future<Turno?> turnoDe(String localidadId, DateTime fecha) async {
    final d = await _turnos(localidadId).doc(idDeFecha(fecha)).get();
    return d.exists ? Turno.fromDoc(d) : null;
  }

  Future<Map<String, Turno>> turnosDelMes(
    String localidadId,
    DateTime mes,
  ) async {
    final q = await _rango(
      localidadId,
      DateTime(mes.year, mes.month, 1),
      DateTime(mes.year, mes.month + 1, 0),
    ).get();
    return {for (final d in q.docs) d.id: Turno.fromDoc(d)};
  }

  // ---------- Escritura (solo admin, lo controlan las reglas) ----------

  String nuevoIdFarmacia() => _farmacias.doc().id;

  Future<void> guardarFarmacia(Farmacia f) =>
      _farmacias.doc(f.id).set(f.toMap());

  Future<void> borrarFarmacia(String id) => _farmacias.doc(id).delete();

  Future<bool> existeLocalidad(String id) async =>
      (await _localidades.doc(id).get()).exists;

  /// Crea o actualiza la localidad. `merge` para no tocar la subcolección.
  Future<void> guardarLocalidad(Localidad l) =>
      _localidades.doc(l.id).set(l.toMap(), SetOptions(merge: true));

  /// Sube la foto del frente y devuelve su URL pública.
  Future<String> subirFotoFrente(String farmaciaId, Uint8List bytes) async {
    final ref = FirebaseStorage.instance.ref(
      'farmacias/$farmaciaId/frente.jpg',
    );
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    final url = await ref.getDownloadURL();
    // Cambia la URL para que los celulares no muestren la foto vieja en caché.
    return '$url&v=${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> guardarTurno(String localidadId, Turno t) =>
      _turnos(localidadId).doc(t.id).set(t.toMap());

  /// Guarda varios turnos de una sola vez (pantalla "Cargar mes").
  /// Los días con la lista vacía se borran.
  Future<void> guardarMes(
    String localidadId,
    Map<DateTime, List<String>> asignaciones,
  ) async {
    final batch = _db.batch();
    asignaciones.forEach((fecha, ids) {
      final ref = _turnos(localidadId).doc(idDeFecha(fecha));
      if (ids.isEmpty) {
        batch.delete(ref);
      } else {
        // merge: conserva el aviso si ya había uno
        batch.set(ref, {'farmaciaIds': ids}, SetOptions(merge: true));
      }
    });
    await batch.commit();
  }

  // ---------- Migración a localidades ----------

  /// true si hay turnos en la colección vieja y todavía no existe
  /// localidades/claypole.
  Future<bool> hayQueMigrar() async {
    final viejos = await _turnosViejos.limit(1).get();
    if (viejos.docs.isEmpty) return false;
    return !await existeLocalidad(kLocalidadInicial.id);
  }

  /// Copia los datos viejos a la estructura por localidades. NO borra nada:
  /// la colección vieja `turnos` queda para verificar y borrarla a mano.
  Future<ResultadoMigracion> migrarALocalidades() async {
    const tamanoLote = 400; // Firestore admite hasta 500 escrituras por lote
    final escrituras = <void Function(WriteBatch)>[];

    // 1. Localidad Claypole.
    escrituras.add(
      (b) => b.set(
        _localidades.doc(kLocalidadInicial.id),
        kLocalidadInicial.toMap(),
        SetOptions(merge: true),
      ),
    );

    // 2. Farmacias sin localidad -> claypole.
    final farmacias = await _farmacias.get();
    var farmaciasActualizadas = 0;
    for (final d in farmacias.docs) {
      final loc = d.data()['localidadId'];
      if (loc is String && loc.isNotEmpty) continue;
      farmaciasActualizadas++;
      escrituras.add(
        (b) => b.update(d.reference, {'localidadId': kLocalidadInicial.id}),
      );
    }

    // 3. turnos/{fecha} -> localidades/claypole/turnos/{fecha}.
    final viejos = await _turnosViejos.get();
    for (final d in viejos.docs) {
      escrituras.add(
        (b) => b.set(
          _turnos(kLocalidadInicial.id).doc(d.id),
          turnoMigrado(d.data()),
        ),
      );
    }

    for (var i = 0; i < escrituras.length; i += tamanoLote) {
      final lote = _db.batch();
      for (final e in escrituras.skip(i).take(tamanoLote)) {
        e(lote);
      }
      await lote.commit();
    }
    return ResultadoMigracion(
      turnosCopiados: viejos.docs.length,
      farmaciasActualizadas: farmaciasActualizadas,
    );
  }

  // ---------- Gestión comercial (privada: solo admin) ----------

  CollectionReference<Map<String, dynamic>> get _gestion =>
      _db.collection('gestion');

  /// Todas las fichas comerciales, por farmaciaId. Son pocas: se traen todas.
  Stream<Map<String, FichaComercial>> fichasComerciales() =>
      _gestion.snapshots().map(
        (q) => {
          for (final d in q.docs)
            d.id: FichaComercial.desdeMapa(d.id, d.data()),
        },
      );

  Stream<FichaComercial> fichaComercial(String farmaciaId) => _gestion
      .doc(farmaciaId)
      .snapshots()
      .map((d) => FichaComercial.desdeMapa(farmaciaId, d.data() ?? {}));

  /// Historial de visitas, de la más nueva a la más vieja.
  Stream<List<Visita>> visitas(String farmaciaId) => _gestion
      .doc(farmaciaId)
      .collection('visitas')
      .orderBy('fecha', descending: true)
      .snapshots()
      .map((q) => [for (final d in q.docs) Visita.desdeMapa(d.data())]);

  Future<void> guardarFicha(FichaComercial f) =>
      _gestion.doc(f.farmaciaId).set(f.toMap(), SetOptions(merge: true));

  /// Guarda la visita y actualiza la ficha (estado, última y próxima visita)
  /// de una sola vez.
  Future<void> registrarVisita(FichaComercial ficha, Visita v) async {
    final batch = _db.batch();
    final ref = _gestion.doc(ficha.farmaciaId);
    batch.set(ref.collection('visitas').doc(), {
      ...v.toMap(),
      'creada': FieldValue.serverTimestamp(),
    });
    batch.set(ref, ficha.toMap(), SetOptions(merge: true));
    await batch.commit();
  }

  // ---------- Datos de ejemplo ----------

  /// Carga datos de prueba claramente ficticios en una localidad aparte e
  /// inactiva, para no pisar nunca los turnos reales.
  Future<void> cargarDatosDeEjemplo() async {
    final batch = _db.batch();
    final loc = kLocalidadEjemplo.id;
    batch.set(
      _localidades.doc(loc),
      kLocalidadEjemplo.toMap(),
      SetOptions(merge: true),
    );
    final ejemplos = [
      Farmacia(
        id: 'ejemplo-1',
        localidadId: loc,
        nombre: 'Farmacia Ejemplo 1',
        direccion: 'Calle Ficticia 100',
        telefono: '1100000001',
        whatsapp: '5491100000001',
        lat: -34.8000,
        lng: -58.3350,
        destacada: true,
        servicios: const ['Vacunación', 'Obras sociales', 'Perfumería'],
        horario: _horarioEjemplo,
      ),
      Farmacia(
        id: 'ejemplo-2',
        localidadId: loc,
        nombre: 'Farmacia Ejemplo 2',
        direccion: 'Avenida Inventada 200',
        telefono: '1100000002',
        lat: -34.8030,
        lng: -58.3300,
        horario: _horarioEjemplo,
      ),
      Farmacia(
        id: 'ejemplo-3',
        localidadId: loc,
        nombre: 'Farmacia Ejemplo 3 (sin coordenadas)',
        direccion: 'Pasaje de Prueba 300',
        telefono: '1100000003',
      ),
    ];
    for (final f in ejemplos) {
      batch.set(_farmacias.doc(f.id), f.toMap());
    }

    // Turnos rotativos desde el mes actual hasta fin del mes siguiente.
    // Los domingos hay dos farmacias de turno, para probar ese caso.
    final hoy = DateTime.now();
    final desde = DateTime(hoy.year, hoy.month, 1);
    final hasta = DateTime(hoy.year, hoy.month + 2, 0);
    var i = 0;
    for (
      var d = desde;
      !d.isAfter(hasta);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final ids = [ejemplos[i % ejemplos.length].id];
      if (d.weekday == DateTime.sunday) {
        ids.add(ejemplos[(i + 1) % ejemplos.length].id);
      }
      batch.set(_turnos(loc).doc(idDeFecha(d)), {
        'farmaciaIds': ids,
        'aviso': '',
      });
      i++;
    }
    await batch.commit();
  }
}

/// Horario ficticio para las farmacias de ejemplo (la 3 queda sin horario).
const _horarioEjemplo = {
  'lun': '08:30-13:00, 16:30-20:30',
  'mar': '08:30-13:00, 16:30-20:30',
  'mie': '08:30-13:00, 16:30-20:30',
  'jue': '08:30-13:00, 16:30-20:30',
  'vie': '08:30-13:00, 16:30-20:30',
  'sab': '09:00-13:00',
  'dom': '',
};
