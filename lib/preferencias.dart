import 'package:shared_preferences/shared_preferences.dart';

/// Datos que se guardan en el celular (localidad elegida, última
/// sincronización). Es una interfaz para poder usar una versión en memoria
/// en los tests.
abstract class Preferencias {
  Future<String?> leer(String clave);
  Future<void> guardar(String clave, String valor);
}

class PreferenciasDelCelular implements Preferencias {
  @override
  Future<String?> leer(String clave) async =>
      (await SharedPreferences.getInstance()).getString(clave);

  @override
  Future<void> guardar(String clave, String valor) async =>
      (await SharedPreferences.getInstance()).setString(clave, valor);
}

class PreferenciasEnMemoria implements Preferencias {
  PreferenciasEnMemoria([Map<String, String>? iniciales])
    : valores = {...?iniciales};

  final Map<String, String> valores;

  @override
  Future<String?> leer(String clave) async => valores[clave];

  @override
  Future<void> guardar(String clave, String valor) async =>
      valores[clave] = valor;
}

const kPrefLocalidad = 'localidadId';
const kPrefUltimaSync = 'ultimaSincronizacion';
