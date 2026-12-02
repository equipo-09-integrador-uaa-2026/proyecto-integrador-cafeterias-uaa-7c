# Recursos del dispositivo: imagen del producto (FL-24 y FL-25)

**Issue:** #135
**Responsable:** Valeria Paola Chávez Flores

## Decisión

Se eligió la **galería** como recurso del dispositivo, porque se integra con una función existente del sistema: el formulario de productos del gestor. La cámara se ofrece como opción adicional solo donde está disponible.

Se utiliza el paquete oficial `image_picker`. El acceso al recurso está separado de la interfaz en `lib/dispositivo/selector_imagen.dart` (clase `SelectorImagen`), lo que permite simular en pruebas la selección, la cancelación y la negación de permisos.

## Comportamiento por plataforma

| Plataforma | Galería | Cámara | Permisos | Estado |
|---|---|---|---|---|
| Web (Chrome) | Abre el selector de archivos del sistema, filtrado a imágenes | No se ofrece; se muestra un aviso | El navegador no solicita permisos para elegir un archivo | Probado |
| Android | Abre el selector de fotos del sistema | Disponible mediante la app de cámara del sistema | El selector de fotos del sistema no requiere permiso de almacenamiento; si el sistema niega el acceso, se muestra un mensaje | Ejecución con la API probada en emulador (Issue #146); selector de imagen pendiente de prueba manual |
| Windows | Abre la ventana de selección de archivos | No se ofrece; se muestra un aviso | No se solicitan permisos para elegir un archivo | Pendiente de probar (FL-21) |

La disponibilidad de la cámara se decide en `SelectorImagenDispositivo.camaraDisponible`, usando `kIsWeb` y `defaultTargetPlatform`: solo se muestra en Android e iOS.

## Manejo de casos

| Caso | Comportamiento |
|---|---|
| El usuario cancela | No cambia nada y no se muestra error |
| Permiso negado | Mensaje que indica cómo activarlo en la configuración del dispositivo |
| Archivo que no es JPG, PNG o WebP | Mensaje "Elige una imagen JPG, PNG o WebP." |
| Imagen mayor a 2 MB | Mensaje "La imagen no puede pesar más de 2 MB." |
| Error al abrir el recurso | Mensaje genérico para intentarlo de nuevo |

En el celular, la imagen se reduce a un ancho máximo de 1600 píxeles y calidad de 85 % antes de mostrarse, para no trabajar con fotos demasiado grandes.

## Pruebas

`test/imagen_producto_test.dart` cubre:
- elegir una imagen y quitarla;
- cancelar;
- negar el permiso;
- elegir un archivo no válido;
- ocultar o mostrar la cámara según la plataforma;
- validar el tipo y el tamaño.

La prueba manual en Chrome se documenta en `evidencias_flutter/issue_135/`.

## Envío al servidor

Desde el Issue #148, la imagen elegida se envía a la API con `POST /api/v1/admin/establecimientos/{id_establecimiento}/productos/{id_producto}/imagen` (backend: Issue #138), como `multipart/form-data` en el campo `imagen` y con su tipo de contenido. La imagen se sube **después** de guardar los datos del producto, para que la edición no sobrescriba `imagen_url`. Si la subida falla, el producto queda guardado y se avisa al usuario, sin repetir el alta.

La API devuelve una ruta relativa (`/media/productos/...`). La app conserva esa ruta para las ediciones y usa la dirección completa (API + ruta) solo para mostrar la imagen en el formulario y en las tarjetas de producto.

Los productos compartidos entre establecimientos no pueden cambiar su imagen con esta ruta (HTTP 404).