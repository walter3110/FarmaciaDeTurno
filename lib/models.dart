import 'package:cloud_firestore/cloud_firestore.dart';

/// Una farmacia de Almirante Brown.
class Farmacia {
  final String id;

  /// Localidad a la que pertenece (ej. "claypole"). Vacío si no tiene.
  final String localidadId;
  final String nombre;
  final String direccion;
  final String telefono;
  final String whatsapp;
  final double? lat;
  final double? lng;
  final bool destacada; // plan pago: muestra foto, sello, servicios y WhatsApp
  final String? fotoUrl;
  final List<String> servicios;

  /// Horario de atención por día ("lun" .. "dom"), ver lib/horario.dart.
  /// Vacío = horario sin cargar.
  final Map<String, String> horario;

  const Farmacia({
    required this.id,
    required this.nombre,
    required this.direccion,
    this.localidadId = '',
    this.telefono = '',
    this.whatsapp = '',
    this.lat,
    this.lng,
    this.destacada = false,
    this.fotoUrl,
    this.servicios = const [],
    this.horario = const {},
  });

  bool get tieneUbicacion => lat != null && lng != null;

  /// La foto solo se muestra si la farmacia tiene el plan destacado.
  bool get muestraFoto => destacada && (fotoUrl ?? '').isNotEmpty;

  factory Farmacia.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Farmacia(
      id: doc.id,
      nombre: (d['nombre'] ?? '') as String,
      localidadId: (d['localidadId'] ?? '') as String,
      direccion: (d['direccion'] ?? '') as String,
      telefono: (d['telefono'] ?? '') as String,
      whatsapp: (d['whatsapp'] ?? '') as String,
      lat: (d['lat'] as num?)?.toDouble(),
      lng: (d['lng'] as num?)?.toDouble(),
      destacada: (d['destacada'] ?? false) as bool,
      fotoUrl: d['fotoUrl'] as String?,
      servicios: List<String>.from(d['servicios'] ?? const []),
      horario: {
        for (final e in ((d['horario'] as Map?) ?? const {}).entries)
          '${e.key}': '${e.value ?? ''}',
      },
    );
  }

  Map<String, dynamic> toMap() => {
    'nombre': nombre,
    'localidadId': localidadId,
    'direccion': direccion,
    'telefono': telefono,
    'whatsapp': whatsapp,
    'lat': lat,
    'lng': lng,
    'destacada': destacada,
    'fotoUrl': fotoUrl,
    'servicios': servicios,
    'horario': horario,
  };
}

/// Una localidad de Almirante Brown (ej. Claypole, Burzaco).
class Localidad {
  final String id; // "claypole"
  final String nombre; // "Claypole"
  final int orden; // para ordenar la lista
  final bool activa; // solo las activas se muestran al público

  const Localidad({
    required this.id,
    required this.nombre,
    this.orden = 0,
    this.activa = true,
  });

  factory Localidad.desdeMapa(String id, Map<String, dynamic> d) => Localidad(
    id: id,
    nombre: (d['nombre'] ?? id) as String,
    orden: (d['orden'] as num?)?.toInt() ?? 0,
    activa: (d['activa'] ?? true) as bool,
  );

  factory Localidad.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Localidad.desdeMapa(doc.id, doc.data() ?? {});

  Map<String, dynamic> toMap() => {
    'nombre': nombre,
    'orden': orden,
    'activa': activa,
  };
}

/// "Rafael Calzada" -> "rafael-calzada". Sirve como ID de una localidad nueva.
String idDeNombre(String nombre) {
  const conAcento = 'áéíóúüñÁÉÍÓÚÜÑ';
  const sinAcento = 'aeiouunAEIOUUN';
  final b = StringBuffer();
  for (final c in nombre.trim().split('')) {
    final i = conAcento.indexOf(c);
    b.write(i >= 0 ? sinAcento[i] : c);
  }
  return b
      .toString()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}

/// Un turno: el documento se llama como la fecha (2026-12-01) y está en
/// localidades/{localidadId}/turnos.
class Turno {
  final DateTime fecha; // día en que EMPIEZA el turno
  final List<String> farmaciaIds; // una o más farmacias de turno ese día
  final String aviso; // mensaje opcional para los usuarios

  const Turno({
    required this.fecha,
    required this.farmaciaIds,
    this.aviso = '',
  });

  /// Lee el documento. Acepta el campo nuevo `farmaciaIds` (lista) y el
  /// viejo `farmaciaId` (texto), que se toma como una lista de un elemento.
  factory Turno.desdeMapa(String id, Map<String, dynamic> d) => Turno(
    fecha: fechaDesdeId(id),
    farmaciaIds: leerFarmaciaIds(d),
    aviso: (d['aviso'] ?? '') as String,
  );

  factory Turno.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Turno.desdeMapa(doc.id, doc.data() ?? {});

  /// ID del documento en Firestore (yyyy-MM-dd).
  String get id => idDeFecha(fecha);

  Map<String, dynamic> toMap() => {'farmaciaIds': farmaciaIds, 'aviso': aviso};
}

/// `farmaciaIds` (lista) o, en datos viejos, `farmaciaId` (texto).
List<String> leerFarmaciaIds(Map<String, dynamic> d) {
  final lista = d['farmaciaIds'];
  if (lista is List) {
    return [
      for (final x in lista)
        if (x is String && x.isNotEmpty) x,
    ];
  }
  final uno = d['farmaciaId'];
  return uno is String && uno.isNotEmpty ? [uno] : const [];
}

/// Cómo queda un turno viejo (colección `turnos`) al copiarlo a
/// localidades/{id}/turnos en la migración.
Map<String, dynamic> turnoMigrado(Map<String, dynamic> viejo) => {
  'farmaciaIds': leerFarmaciaIds(viejo),
  'aviso': (viejo['aviso'] ?? '') as String,
};

/// 2026-12-01 <-> DateTime
String idDeFecha(DateTime f) =>
    '${f.year.toString().padLeft(4, '0')}-${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}';

DateTime fechaDesdeId(String id) {
  final p = id.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

/// "02/12/2026 14:35"
String fechaHoraNumerica(DateTime f) {
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(f.day)}/${dos(f.month)}/${f.year} ${dos(f.hour)}:${dos(f.minute)}';
}

/// Para hablar de días de la semana de forma abreviada en minúscula: "jue".
String diaCortoMinuscula(DateTime f) => diaCorto(f).toLowerCase();

const _dias = ['LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB', 'DOM'];
const _diasLargos = [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];
const _meses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

String diaCorto(DateTime f) => _dias[f.weekday - 1];
String fechaLarga(DateTime f) =>
    '${_diasLargos[f.weekday - 1]} ${f.day} de ${_meses[f.month - 1]}';
String mesAnio(DateTime f) =>
    '${_meses[f.month - 1][0].toUpperCase()}${_meses[f.month - 1].substring(1)} ${f.year}';
