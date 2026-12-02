import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../repositorios/error_datos.dart';

enum OrigenImagen { galeria, camara }

class ImagenElegida {
  final Uint8List bytes;
  final String nombre;

  ImagenElegida({required this.bytes, required this.nombre});
}

// Acceso a la galería y la cámara, separado de la interfaz.
abstract class SelectorImagen {
  // La cámara solo se ofrece donde el paquete la soporta: Android e iOS.
  bool get camaraDisponible;

  // Devuelve null si el usuario canceló.
  Future<ImagenElegida?> elegir(OrigenImagen origen);
}

class SelectorImagenDispositivo implements SelectorImagen {
  const SelectorImagenDispositivo();

  @override
  bool get camaraDisponible =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<ImagenElegida?> elegir(OrigenImagen origen) async {
    try {
      final archivo = await ImagePicker().pickImage(
        source: origen == OrigenImagen.galeria
            ? ImageSource.gallery
            : ImageSource.camera,
        // Reduce el tamaño en el celular para no enviar fotos enormes.
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (archivo == null) return null;

      return ImagenElegida(
        bytes: await archivo.readAsBytes(),
        nombre: archivo.name,
      );
    } on PlatformException catch (error) {
      // El sistema responde con un código cuando se niega el permiso.
      if (error.code.contains('access_denied')) {
        throw ErrorDatos(
          origen == OrigenImagen.camara
              ? 'No diste permiso para usar la cámara. Puedes activarlo en '
                    'la configuración del dispositivo.'
              : 'No diste permiso para acceder a tus fotos. Puedes activarlo '
                    'en la configuración del dispositivo.',
        );
      }
      throw const ErrorDatos('No se pudo abrir la imagen. Inténtalo de nuevo.');
    }
  }
}
