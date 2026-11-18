import 'package:flutter/material.dart';

class PantallaInicio extends StatelessWidget {
  const PantallaInicio({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cafeterías UAA')),
      body: const Center(child: Text('Aquí irá la lista de campus')),
    );
  }
}
