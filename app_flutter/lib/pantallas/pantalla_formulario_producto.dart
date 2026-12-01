import 'package:material_ui/material_ui.dart';

import '../validaciones/validaciones_producto.dart';

class PantallaFormularioProducto extends StatefulWidget {
  final String nombreEstablecimiento;

  const PantallaFormularioProducto({
    super.key,
    required this.nombreEstablecimiento,
  });

  @override
  State<PantallaFormularioProducto> createState() =>
      _PantallaFormularioProductoState();
}

class _PantallaFormularioProductoState
    extends State<PantallaFormularioProducto> {
  final _formulario = GlobalKey<FormState>();
  bool _disponible = true;

  void _guardar() {
    final esValido = _formulario.currentState!.validate();
    if (!esValido) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Datos válidos. El producto se guardará cuando se conecte la API.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo producto')),
      body: Form(
        key: _formulario,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Establecimiento: ${widget.nombreEstablecimiento}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Nombre *',
                border: OutlineInputBorder(),
              ),
              maxLength: largoMaximoNombre,
              validator: validarNombre,
            ),
            const SizedBox(height: 8),
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
              ),
              maxLength: largoMaximoDescripcion,
              maxLines: 3,
              validator: validarDescripcion,
            ),
            const SizedBox(height: 8),
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Precio *',
                prefixText: '\$ ',
                hintText: '35.50',
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: validarPrecio,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Disponible'),
              value: _disponible,
              onChanged: (valor) => setState(() => _disponible = valor),
            ),
            const SizedBox(height: 8),
            Text(
              '* Campos obligatorios',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _guardar,
              icon: const Icon(Icons.save),
              label: const Text('Guardar producto'),
            ),
          ],
        ),
      ),
    );
  }
}
