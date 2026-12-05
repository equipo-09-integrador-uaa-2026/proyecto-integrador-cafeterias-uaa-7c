import 'dart:convert';
import 'dart:typed_data';

class AnalisisCatalogo {
  final int totalCampus;
  final int totalEstablecimientosActivos;
  final int totalProductosMenu;
  final Map<String, Uint8List> graficas;

  const AnalisisCatalogo({
    required this.totalCampus,
    required this.totalEstablecimientosActivos,
    required this.totalProductosMenu,
    required this.graficas,
  });

  factory AnalisisCatalogo.desdeJson(Map<String, dynamic> json) {
    final imagenes = json['graficas'] as Map<String, dynamic>;
    return AnalisisCatalogo(
      totalCampus: json['total_campus'] as int,
      totalEstablecimientosActivos:
          json['total_establecimientos_activos'] as int,
      totalProductosMenu: json['total_productos_menu'] as int,
      graficas: imagenes.map(
        (clave, dato) => MapEntry(clave, base64Decode(dato as String)),
      ),
    );
  }
}
