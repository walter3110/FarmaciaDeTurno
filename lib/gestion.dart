/// Gestión comercial (privada, solo admin): estado de cada farmacia, contacto,
/// próxima visita e historial de visitas.
///
/// Es código sin Flutter ni Firebase para poder probarlo con tests.
///
/// En Firestore (lectura y escritura solo admin):
///   gestion/{farmaciaId}
///     estado: string            // ver [EstadoComercial]
///     contactoNombre: string
///     contactoTelefono: string
///     proximaVisita: string     // "yyyy-MM-dd" o "" si no hay
///     ultimaVisita: string      // "yyyy-MM-dd" o ""
///   gestion/{farmaciaId}/visitas/{autoId}
///     fecha: string             // "yyyy-MM-dd"
///     nota: string
///     estado: string            // cómo quedó después de la visita
library;

import 'models.dart';

/// En qué punto está cada farmacia con vos.
enum EstadoComercial {
  sinVisitar('sin_visitar', 'Sin visitar'),
  cartelPegado('cartel', 'Cartel pegado'),
  interesada('interesada', 'Interesada'),
  destacadaGratis('destacada_gratis', 'Destacada (mes gratis)'),
  destacadaPaga('destacada_paga', 'Destacada (paga)'),
  noInteresa('no_interesa', 'No le interesa');

  const EstadoComercial(this.id, this.nombre);

  /// Lo que se guarda en Firestore (no cambiar: hay datos guardados).
  final String id;

  /// Lo que se muestra.
  final String nombre;

  static EstadoComercial desdeId(String? id) => EstadoComercial.values
      .firstWhere((e) => e.id == id, orElse: () => sinVisitar);
}

DateTime? _fecha(Object? v) {
  if (v is! String || v.isEmpty) return null;
  try {
    return fechaDesdeId(v);
  } catch (_) {
    return null;
  }
}

String _id(DateTime? f) => f == null ? '' : idDeFecha(f);

/// La ficha comercial de una farmacia. Si no existe en Firestore, se toma
/// como "Sin visitar" y sin datos.
class FichaComercial {
  const FichaComercial({
    required this.farmaciaId,
    this.estado = EstadoComercial.sinVisitar,
    this.contactoNombre = '',
    this.contactoTelefono = '',
    this.proximaVisita,
    this.ultimaVisita,
  });

  final String farmaciaId;
  final EstadoComercial estado;
  final String contactoNombre;
  final String contactoTelefono;
  final DateTime? proximaVisita;
  final DateTime? ultimaVisita;

  factory FichaComercial.desdeMapa(String id, Map<String, dynamic> d) =>
      FichaComercial(
        farmaciaId: id,
        estado: EstadoComercial.desdeId(d['estado'] as String?),
        contactoNombre: (d['contactoNombre'] ?? '') as String,
        contactoTelefono: (d['contactoTelefono'] ?? '') as String,
        proximaVisita: _fecha(d['proximaVisita']),
        ultimaVisita: _fecha(d['ultimaVisita']),
      );

  Map<String, dynamic> toMap() => {
    'estado': estado.id,
    'contactoNombre': contactoNombre,
    'contactoTelefono': contactoTelefono,
    'proximaVisita': _id(proximaVisita),
    'ultimaVisita': _id(ultimaVisita),
  };

  FichaComercial copiar({
    EstadoComercial? estado,
    String? contactoNombre,
    String? contactoTelefono,
    DateTime? proximaVisita,
    bool sinProximaVisita = false,
    DateTime? ultimaVisita,
  }) => FichaComercial(
    farmaciaId: farmaciaId,
    estado: estado ?? this.estado,
    contactoNombre: contactoNombre ?? this.contactoNombre,
    contactoTelefono: contactoTelefono ?? this.contactoTelefono,
    proximaVisita: sinProximaVisita
        ? null
        : (proximaVisita ?? this.proximaVisita),
    ultimaVisita: ultimaVisita ?? this.ultimaVisita,
  );
}

/// Una visita registrada.
class Visita {
  const Visita({
    required this.fecha,
    this.nota = '',
    this.estado = EstadoComercial.sinVisitar,
  });

  final DateTime fecha;
  final String nota;
  final EstadoComercial estado;

  factory Visita.desdeMapa(Map<String, dynamic> d) => Visita(
    fecha: _fecha(d['fecha']) ?? DateTime(2000),
    nota: (d['nota'] ?? '') as String,
    estado: EstadoComercial.desdeId(d['estado'] as String?),
  );

  Map<String, dynamic> toMap() => {
    'fecha': idDeFecha(fecha),
    'nota': nota,
    'estado': estado.id,
  };
}

/// La ficha de cada farmacia (las que no tienen, "Sin visitar").
List<FichaComercial> fichasDe(
  Iterable<Farmacia> farmacias,
  Map<String, FichaComercial> guardadas,
) => [
  for (final f in farmacias)
    guardadas[f.id] ?? FichaComercial(farmaciaId: f.id),
];

/// Cuántas farmacias hay en cada estado (incluye los que tienen 0).
Map<EstadoComercial, int> contarPorEstado(Iterable<FichaComercial> fichas) {
  final res = {for (final e in EstadoComercial.values) e: 0};
  for (final f in fichas) {
    res[f.estado] = res[f.estado]! + 1;
  }
  return res;
}

/// Visitas agendadas, agrupadas para la agenda.
class Agenda {
  const Agenda({
    required this.atrasadas,
    required this.hoy,
    required this.estaSemana,
    required this.masAdelante,
  });

  /// Próxima visita anterior a hoy (te quedaron pendientes).
  final List<FichaComercial> atrasadas;
  final List<FichaComercial> hoy;

  /// De mañana a 7 días.
  final List<FichaComercial> estaSemana;
  final List<FichaComercial> masAdelante;

  bool get vacia =>
      atrasadas.isEmpty &&
      hoy.isEmpty &&
      estaSemana.isEmpty &&
      masAdelante.isEmpty;
}

/// Arma la agenda a partir de la próxima visita de cada ficha. [hoy] es la
/// fecha de hoy (sin hora).
Agenda armarAgenda(Iterable<FichaComercial> fichas, DateTime hoy) {
  final h = DateTime(hoy.year, hoy.month, hoy.day);
  final enSemana = DateTime(h.year, h.month, h.day + 7);
  final conFecha = [
    for (final f in fichas)
      if (f.proximaVisita != null) f,
  ]..sort((a, b) => a.proximaVisita!.compareTo(b.proximaVisita!));
  final atrasadas = <FichaComercial>[];
  final deHoy = <FichaComercial>[];
  final semana = <FichaComercial>[];
  final despues = <FichaComercial>[];
  for (final f in conFecha) {
    final d = f.proximaVisita!;
    final dia = DateTime(d.year, d.month, d.day);
    if (dia.isBefore(h)) {
      atrasadas.add(f);
    } else if (dia == h) {
      deHoy.add(f);
    } else if (!dia.isAfter(enSemana)) {
      semana.add(f);
    } else {
      despues.add(f);
    }
  }
  return Agenda(
    atrasadas: atrasadas,
    hoy: deHoy,
    estaSemana: semana,
    masAdelante: despues,
  );
}
