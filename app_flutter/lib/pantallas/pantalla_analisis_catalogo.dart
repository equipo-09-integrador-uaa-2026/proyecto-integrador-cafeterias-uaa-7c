import 'package:flutter/material.dart';

import '../estado/proveedor_sesion.dart';
import '../modelos/analisis_catalogo.dart';
import '../repositorios/analisis_catalogo_repositorio.dart';
import '../repositorios/error_datos.dart';
import '../widgets/boton_cuenta.dart';
import '../widgets/carga_asincrona.dart';
import '../widgets/contenido_centrado.dart';

class PantallaAnalisisCatalogo extends StatefulWidget {
  final AnalisisCatalogoRepositorio repositorio;

  const PantallaAnalisisCatalogo({super.key, required this.repositorio});

  @override
  State<PantallaAnalisisCatalogo> createState() =>
      _PantallaAnalisisCatalogoState();
}

class _PantallaAnalisisCatalogoState extends State<PantallaAnalisisCatalogo> {
  int _version = 0;

  Future<AnalisisCatalogo> _cargar(String? token) async {
    if (token == null) {
      throw const ErrorDatos('Tu sesión expiró. Vuelve a iniciar sesión.');
    }
    return widget.repositorio.obtenerAnalisis(token: token);
  }

  Widget _grafica(AnalisisCatalogo datos, String clave, String titulo) {
    final bytes = datos.graficas[clave];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (bytes == null || bytes.isEmpty)
              const Text('No hay una gráfica disponible para este indicador.')
            else
              Image.memory(
                bytes,
                width: double.infinity,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const Text('No se pudo mostrar la gráfica.'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final token = ProveedorSesion.deOpcional(context)?.token;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Análisis del catálogo'),
        actions: [
          IconButton(
            tooltip: 'Actualizar análisis',
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _version++),
          ),
          const BotonCuenta(),
        ],
      ),
      body: ContenidoCentrado(
        child: CargaAsincrona<AnalisisCatalogo>(
          key: ValueKey(_version),
          cargar: () => _cargar(token),
          construir: (context, datos) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Información actual de PostgreSQL',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                '${datos.totalCampus} campus · '
                '${datos.totalEstablecimientosActivos} establecimientos activos · '
                '${datos.totalProductosMenu} productos en menús',
              ),
              const SizedBox(height: 12),
              _grafica(
                datos,
                'establecimientos_por_campus',
                'Establecimientos activos por campus',
              ),
              _grafica(
                datos,
                'disponibilidad_menu_por_campus',
                'Disponibilidad de productos por campus',
              ),
              _grafica(
                datos,
                'precio_promedio_por_campus',
                'Precio promedio por campus',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
