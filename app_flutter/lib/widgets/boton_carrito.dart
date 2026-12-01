import 'package:material_ui/material_ui.dart';

import '../estado/proveedor_carrito.dart';
import '../pantallas/pantalla_carrito.dart';

class BotonCarrito extends StatelessWidget {
  const BotonCarrito({super.key});

  @override
  Widget build(BuildContext context) {
    final carrito = ProveedorCarrito.de(context);

    return IconButton(
      tooltip: 'Ver carrito',
      onPressed: () =>
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const PantallaCarrito())),
      icon: Badge(
        isLabelVisible: !carrito.estaVacio,
        label: Text('${carrito.cantidadTotal}'),
        child: const Icon(Icons.shopping_cart_outlined),
      ),
    );
  }
}
