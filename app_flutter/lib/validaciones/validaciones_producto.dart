const int largoMaximoNombre = 60;
const int largoMaximoDescripcion = 200;
const double precioMaximo = 1000;

String? validarNombre(String? valor) {
  final texto = valor?.trim() ?? '';
  if (texto.isEmpty) {
    return 'El nombre es obligatorio.';
  }
  if (texto.length > largoMaximoNombre) {
    return 'El nombre no puede tener más de $largoMaximoNombre caracteres.';
  }
  return null;
}

String? validarDescripcion(String? valor) {
  final texto = valor?.trim() ?? '';
  if (texto.length > largoMaximoDescripcion) {
    return 'La descripción no puede tener más de '
        '$largoMaximoDescripcion caracteres.';
  }
  return null;
}

String? validarPrecio(String? valor) {
  final texto = valor?.trim() ?? '';
  if (texto.isEmpty) {
    return 'El precio es obligatorio.';
  }

  final formato = RegExp(r'^\d+(\.\d{1,2})?$');
  if (!formato.hasMatch(texto)) {
    return 'Escribe un precio válido, por ejemplo 35 o 35.50 '
        '(máximo 2 decimales).';
  }

  final precio = double.parse(texto);
  if (precio <= 0) {
    return 'El precio debe ser mayor que 0.';
  }
  if (precio > precioMaximo) {
    return 'El precio no puede ser mayor que \$${precioMaximo.toStringAsFixed(0)}.';
  }
  return null;
}

int convertirPrecioACentavos(String valor) {
  return (double.parse(valor.trim()) * 100).round();
}

const int tamanoMaximoImagen = 2 * 1024 * 1024; // 2 MB
const List<String> extensionesImagen = ['jpg', 'jpeg', 'png', 'webp'];

String? validarImagen(String nombreArchivo, int tamanoBytes) {
  final partes = nombreArchivo.toLowerCase().split('.');
  final extension = partes.length > 1 ? partes.last : '';

  if (!extensionesImagen.contains(extension)) {
    return 'Elige una imagen JPG, PNG o WebP.';
  }
  if (tamanoBytes > tamanoMaximoImagen) {
    return 'La imagen no puede pesar más de 2 MB.';
  }
  return null;
}
