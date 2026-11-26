import 'package:cloud_firestore/cloud_firestore.dart';

/// Una farmacia de Claypole.
class Farmacia {
  final String id;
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

/// Un turno: el documento se llama como la fecha (2026-12-01).
class Turno {
  final DateTime fecha; // día en que EMPIEZA el turno
  final String farmaciaId;
  final String aviso; // mensaje opcional para los usuarios

  const Turno({required this.fecha, required this.farmaciaId, this.aviso = ''});

  factory Turno.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Turno(
      fecha: fechaDesdeId(doc.id),
      farmaciaId: (d['farmaciaId'] ?? '') as String,
      aviso: (d['aviso'] ?? '') as String,
    );
  }

  /// ID del documento en Firestore (yyyy-MM-dd).
  String get id => idDeFecha(fecha);

  Map<String, dynamic> toMap() => {'farmaciaId': farmaciaId, 'aviso': aviso};
}

/// 2026-12-01 <-> DateTime
String idDeFecha(DateTime f) =>
    '${f.year.toString().padLeft(4, '0')}-${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}';

DateTime fechaDesdeId(String id) {
  final p = id.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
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
