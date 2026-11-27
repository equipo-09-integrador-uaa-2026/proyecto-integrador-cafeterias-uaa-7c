import 'package:flutter/material.dart';

import 'estado/carrito.dart';
import 'estado/proveedor_carrito.dart';
import 'pantallas/pantalla_inicio.dart';
import 'repositorios/catalogo_repositorio.dart';
import 'repositorios/catalogo_repositorio_api.dart';
import 'repositorios/catalogo_repositorio_prueba.dart';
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

void main() {
  runApp(const CafeteriasApp());
}

class CafeteriasApp extends StatefulWidget {
  const CafeteriasApp({super.key});

  @override
  State<CafeteriasApp> createState() => _CafeteriasAppState();
}

class _CafeteriasAppState extends State<CafeteriasApp> {
  final Carrito _carrito = Carrito();
  final CatalogoRepositorio _repositorio = crearRepositorio();

  @override
  void dispose() {
    _carrito.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProveedorCarrito(
      carrito: _carrito,
      child: MaterialApp(
        title: 'Cafeterías UAA',
        debugShowCheckedModeBanner: false,
        theme: TemaApp.claro,
        home: PantallaInicio(repositorio: _repositorio),
      ),
    );
  }
}
