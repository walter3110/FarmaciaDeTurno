import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'models.dart';
import 'turno_logic.dart';

/// Acceso a Firestore y Storage. Toda la app pasa por acá.
class Repo {
  Repo._();
  static final instancia = Repo._();

  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _farmacias =>
      _db.collection('farmacias');
  CollectionReference<Map<String, dynamic>> get _turnos =>
      _db.collection('turnos');
  DocumentReference<Map<String, dynamic>> get _config =>
      _db.collection('config').doc('general');

  // ---------- Lectura (tiempo real) ----------

  Stream<QuerySnapshot<Map<String, dynamic>>> farmacias() =>
      _farmacias.orderBy('nombre').snapshots(includeMetadataChanges: true);

  /// Turnos entre [desde] y [hasta] (ambos incluidos), ordenados por fecha.
  /// Funciona porque el ID del documento es la fecha en formato yyyy-MM-dd.
  Stream<QuerySnapshot<Map<String, dynamic>>> turnosEntre(
    DateTime desde,
    DateTime hasta,
  ) => _turnos
      .where(FieldPath.documentId, isGreaterThanOrEqualTo: idDeFecha(desde))
      .where(FieldPath.documentId, isLessThanOrEqualTo: idDeFecha(hasta))
      .orderBy(FieldPath.documentId)
      .snapshots(includeMetadataChanges: true);

  Stream<HoraCambio> horaCambio() => _config.snapshots().map(
    (d) => HoraCambio.parse(d.data()?['horaCambio'] as String?),
  );

  Future<Turno?> turnoDe(DateTime fecha) async {
    final d = await _turnos.doc(idDeFecha(fecha)).get();
    return d.exists ? Turno.fromDoc(d) : null;
  }

  Future<Map<String, Turno>> turnosDelMes(DateTime mes) async {
    final desde = DateTime(mes.year, mes.month, 1);
    final hasta = DateTime(mes.year, mes.month + 1, 0);
    final q = await _turnos
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: idDeFecha(desde))
        .where(FieldPath.documentId, isLessThanOrEqualTo: idDeFecha(hasta))
        .get();
    return {for (final d in q.docs) d.id: Turno.fromDoc(d)};
  }

  // ---------- Escritura (solo admin, lo controlan las reglas) ----------

  String nuevoIdFarmacia() => _farmacias.doc().id;

  Future<void> guardarFarmacia(Farmacia f) =>
      _farmacias.doc(f.id).set(f.toMap());

  Future<void> borrarFarmacia(String id) => _farmacias.doc(id).delete();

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

  Future<void> guardarTurno(Turno t) => _turnos.doc(t.id).set(t.toMap());

  /// Guarda varios turnos de una sola vez (pantalla "Cargar mes").
  /// Los días con `null` se borran.
  Future<void> guardarMes(Map<DateTime, String?> asignaciones) async {
    final batch = _db.batch();
    asignaciones.forEach((fecha, farmaciaId) {
      final ref = _turnos.doc(idDeFecha(fecha));
      if (farmaciaId == null) {
        batch.delete(ref);
      } else {
        // merge: conserva el aviso si ya había uno
        batch.set(ref, {'farmaciaId': farmaciaId}, SetOptions(merge: true));
      }
    });
    await batch.commit();
  }

  /// Carga datos de prueba claramente ficticios.
  Future<void> cargarDatosDeEjemplo() async {
    final batch = _db.batch();
    final ejemplos = [
      const Farmacia(
        id: 'ejemplo-1',
        nombre: 'Farmacia Ejemplo 1',
        direccion: 'Calle Ficticia 100',
        telefono: '1100000001',
        whatsapp: '5491100000001',
        lat: -34.8000,
        lng: -58.3350,
        destacada: true,
        servicios: ['Vacunación', 'Obras sociales', 'Perfumería'],
        horario: _horarioEjemplo,
      ),
      const Farmacia(
        id: 'ejemplo-2',
        nombre: 'Farmacia Ejemplo 2',
        direccion: 'Avenida Inventada 200',
        telefono: '1100000002',
        lat: -34.8030,
        lng: -58.3300,
        horario: _horarioEjemplo,
      ),
      const Farmacia(
        id: 'ejemplo-3',
        nombre: 'Farmacia Ejemplo 3 (sin coordenadas)',
        direccion: 'Pasaje de Prueba 300',
        telefono: '1100000003',
      ),
    ];
    for (final f in ejemplos) {
      batch.set(_farmacias.doc(f.id), f.toMap());
    }

    // Turnos rotativos desde el mes actual hasta fin del mes siguiente.
    final hoy = DateTime.now();
    final desde = DateTime(hoy.year, hoy.month, 1);
    final hasta = DateTime(hoy.year, hoy.month + 2, 0);
    var i = 0;
    for (
      var d = desde;
      !d.isAfter(hasta);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      batch.set(_turnos.doc(idDeFecha(d)), {
        'farmaciaId': ejemplos[i % ejemplos.length].id,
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
