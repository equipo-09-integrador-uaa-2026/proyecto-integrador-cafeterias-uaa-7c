# Pruebas funcionales por plataforma (FL-33, FL-34 y FL-35)

**Responsable:** Valeria Paola Chávez Flores

Checklist de pruebas manuales de la app Flutter en cada plataforma. Las pruebas automáticas (`flutter test`) se documentan en cada Issue.

## Escritorio nativo: Windows (FL-22, FL-35 y FL-37)

**Issue:** #150
**Equipo:** Windows 11, Flutter 3.50.1, Visual Studio Community 2022 (computadora de Vanessa Carolina Torres Rojas, con apoyo en videollamada).
**Modo:** datos de prueba (sin API).

| Prueba | Resultado | Evidencia |
|---|---|---|
| La app compila y abre como programa nativo con el título "Cafeterías UAA" | Correcto | `issue150_01_ventana_normal.png` |
| En ventana maximizada, el contenido se centra con ancho máximo | Correcto | `issue150_02_ventana_maximizada.png` |
| Navegación campus → cafetería → establecimiento → menú | Correcto | `issue150_03_menu.png` |
| Agregar un producto al carrito | Correcto | `issue150_04_carrito.png` |
| Inicio de sesión con el usuario de prueba y acceso al panel del responsable | Correcto | `issue150_05_seccion_imagen.png` |
| La opción de cámara no aparece en escritorio y se muestra el aviso | Correcto | `issue150_05_seccion_imagen.png` |
| "Elegir de la galería" abre el selector de archivos de Windows | Correcto | `issue150_06_selector_windows.png` |
| Vista previa de la imagen elegida | Correcto | `issue150_07_vista_previa.png` |
| `flutter build windows` genera el ejecutable y abre sin Flutter | Correcto | `issue150_08_carpeta_release.png` |
| El contenido de `Release` se empaqueta en `CafeteriasUAA-windows.zip` | Correcto | ZIP conservado por el equipo para la entrega |

**Pendiente:** conexión con la API desde Windows (no se probó porque no era necesaria para estas pruebas).

## Android (FL-33)

Pendiente. Evidencias parciales en el Issue #146.

## Web (FL-34)

Pendiente. Evidencias parciales en el Issue #146.