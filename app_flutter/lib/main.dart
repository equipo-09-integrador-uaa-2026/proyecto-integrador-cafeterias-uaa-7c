import 'package:flutter/material.dart';

import 'estado/carrito.dart';
import 'estado/proveedor_carrito.dart';
import 'pantallas/pantalla_inicio.dart';
import 'repositorios/catalogo_repositorio_prueba.dart';
import 'tema/tema_app.dart';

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
        home: PantallaInicio(repositorio: CatalogoRepositorioPrueba()),
      ),
    );
  }
}
