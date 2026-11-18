import 'package:flutter/material.dart';

import 'pantallas/pantalla_inicio.dart';

void main() {
  runApp(const CafeteriasApp());
}

class CafeteriasApp extends StatelessWidget {
  const CafeteriasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Cafeterías UAA',
      debugShowCheckedModeBanner: false,
      home: PantallaInicio(),
    );
  }
}
