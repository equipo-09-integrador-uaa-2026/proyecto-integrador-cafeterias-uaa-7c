import 'package:flutter/material.dart';

import 'estado/carrito.dart';
import 'estado/proveedor_carrito.dart';
import 'estado/proveedor_foros.dart';
import 'estado/proveedor_pedidos.dart';
import 'estado/proveedor_sesion.dart';
import 'estado/sesion.dart';
import 'estado/almacen_carrito.dart';
import 'pantallas/pantalla_inicio.dart';
import 'repositorios/administracion_repositorio.dart';
import 'repositorios/administracion_repositorio_api.dart';
import 'repositorios/administracion_repositorio_prueba.dart';
import 'repositorios/autenticacion_repositorio.dart';
import 'repositorios/autenticacion_repositorio_api.dart';
import 'repositorios/autenticacion_repositorio_prueba.dart';
import 'repositorios/catalogo_repositorio.dart';
import 'repositorios/catalogo_repositorio_api.dart';
import 'repositorios/catalogo_repositorio_prueba.dart';
import 'repositorios/foros_repositorio.dart';
import 'repositorios/foros_repositorio_api.dart';
import 'repositorios/foros_repositorio_prueba.dart';
import 'repositorios/pedidos_repositorio.dart';
import 'repositorios/pedidos_repositorio_api.dart';
import 'repositorios/pedidos_repositorio_prueba.dart';
import 'repositorios/responsables_repositorio.dart';
import 'repositorios/responsables_repositorio_api.dart';
import 'repositorios/responsables_repositorio_prueba.dart';
import 'tema/tema_app.dart';

// Dirección de la API. Se indica al ejecutar con:
// flutter run --dart-define=URL_API=http://127.0.0.1:8000
// Si no se indica, la app usa los datos de prueba.
const String urlApi = String.fromEnvironment('URL_API');

CatalogoRepositorio crearRepositorio() {
  if (urlApi.isEmpty) {
    return CatalogoRepositorioPrueba();
  }
  return CatalogoRepositorioApi(urlBase: urlApi);
}

AutenticacionRepositorio crearRepositorioAutenticacion() {
  if (urlApi.isEmpty) {
    return AutenticacionRepositorioPrueba();
  }
  return AutenticacionRepositorioApi(urlBase: urlApi);
}

AdministracionRepositorio crearRepositorioAdministracion() {
  if (urlApi.isEmpty) {
    return const AdministracionRepositorioPrueba();
  }
  return AdministracionRepositorioApi(urlBase: urlApi);
}

PedidosRepositorio crearRepositorioPedidos() {
  if (urlApi.isEmpty) {
    return const PedidosRepositorioPrueba();
  }
  return PedidosRepositorioApi(urlBase: urlApi);
}

ForosRepositorio crearRepositorioForos() {
  if (urlApi.isEmpty) {
    return const ForosRepositorioPrueba();
  }
  return ForosRepositorioApi(urlBase: urlApi);
}

ResponsablesRepositorio crearRepositorioResponsables() {
  if (urlApi.isEmpty) {
    return const ResponsablesRepositorioPrueba();
  }
  return ResponsablesRepositorioApi(urlBase: urlApi);
}

void main() {
  runApp(const CafeteriasApp());
}

class CafeteriasApp extends StatefulWidget {
  const CafeteriasApp({super.key});

  @override
  State<CafeteriasApp> createState() => _CafeteriasAppState();
}

class _CafeteriasAppState extends State<CafeteriasApp> {
  final Carrito _carrito = Carrito(almacen: AlmacenCarritoPreferencias());
  final Sesion _sesion = Sesion(crearRepositorioAutenticacion());
  final CatalogoRepositorio _repositorio = crearRepositorio();
  final AdministracionRepositorio _administracion =
      crearRepositorioAdministracion();
  final PedidosRepositorio _pedidos = crearRepositorioPedidos();
  final ForosRepositorio _foros = crearRepositorioForos();
  final ResponsablesRepositorio _responsables = crearRepositorioResponsables();

  @override
  void dispose() {
    _carrito.dispose();
    _sesion.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _carrito.restaurar();
  }

  @override
  Widget build(BuildContext context) {
    return ProveedorSesion(
      sesion: _sesion,
      child: ProveedorCarrito(
        carrito: _carrito,
        child: ProveedorPedidos(
          repositorio: _pedidos,
          child: ProveedorForos(
            repositorio: _foros,
            child: MaterialApp(
              title: 'Cafeterías UAA',
              debugShowCheckedModeBanner: false,
              theme: TemaApp.claro,
              home: PantallaInicio(
                repositorio: _repositorio,
                administracion: _administracion,
                responsables: _responsables,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
