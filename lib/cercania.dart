/// Ordena las farmacias por distancia a un punto.
///
/// Es código sin Flutter ni Firebase para poder probarlo con tests.
library;

import 'dart:math' as math;

import 'models.dart';

/// Una farmacia con su distancia en metros al usuario (null si la farmacia
/// no tiene coordenadas cargadas).
class FarmaciaCercana {
  const FarmaciaCercana(this.farmacia, this.metros);

  final Farmacia farmacia;
  final double? metros;
}

/// Distancia en metros entre dos puntos (fórmula de Haversine).
double distanciaMetros(double lat1, double lng1, double lat2, double lng2) {
  const radioTierra = 6371000.0;
  double rad(double g) => g * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * radioTierra * math.asin(math.sqrt(a));
}

/// Todas las farmacias, de la más cercana a la más lejana. Las que no tienen
/// coordenadas van al final, ordenadas por nombre.
List<FarmaciaCercana> ordenarPorDistancia(
  Iterable<Farmacia> farmacias,
  double lat,
  double lng,
) {
  final lista = [
    for (final f in farmacias)
      FarmaciaCercana(
        f,
        f.tieneUbicacion ? distanciaMetros(lat, lng, f.lat!, f.lng!) : null,
      ),
  ];
  lista.sort((a, b) {
    final da = a.metros, db = b.metros;
    if (da == null && db == null) {
      return a.farmacia.nombre.compareTo(b.farmacia.nombre);
    }
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  });
  return lista;
}
