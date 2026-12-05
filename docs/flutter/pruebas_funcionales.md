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

## Android (FL-33 y FL-36)

**Issues:** #146, #179 y #184
**Equipo:** teléfono Android conectado por USB a una MacBook Air (Apple Silicon), Flutter 3.47.7.
**Modo:** con la API y PostgreSQL locales (#146 y #179); datos de prueba en el APK de distribución (#184).

| Prueba | Resultado | Evidencia |
|---|---|---|
| La app abre en modo de prueba sin API | Correcto | `issue146_01_android_modo_prueba.png` |
| Navegación campus → cafetería → establecimiento → menú con datos de la API | Correcto | `issue146_02_android_catalogo_api.png` |
| Registro de un pedido desde el carrito con la API | Correcto | `issue146_03_android_pedido.png` |
| Consulta del foro con la API | Correcto | `issue146_04_android_foro.png` |
| Orientación horizontal: el contenido se ajusta al ancho | Correcto | `issue146_05_android_horizontal.png` |
| El menú se carga de la API y se guarda en SQLite | Correcto | `issue179_01_menu_con_conexion.png` |
| Con la app cerrada y la API apagada, la app muestra los datos guardados con aviso | Correcto | `issue179_02_inicio_sin_conexion.png`, `issue179_03_menu_guardado.png` |
| Un establecimiento sin copia guardada muestra el mensaje de falta de conexión | Correcto | `issue179_04_sin_copia.png` |
| Al volver la API, el aviso desaparece | Correcto | `issue179_05_conexion_recuperada.png` |
| El carrito se conserva al cerrar y abrir la app | Correcto | `issue179_06_carrito_antes_de_cerrar.png`, `issue179_07_carrito_recuperado.png` |
| `flutter build apk --release` genera el APK | Correcto | `issue184_04_apk_compilado.png` |
| El APK se instala y aparece con el nombre "Cafeterías UAA" | Correcto | `issue184_05_apk_icono.png` |
| Navegación hasta un menú en el APK | Correcto | `issue184_06_apk_menu.png` |
| Selección de imagen con cámara o galería en el APK | Correcto | `issue184_07_apk_imagen.png` |

**Limitación:** el APK publicado usa los datos de prueba; los cambios no se guardan en esa modalidad.

## Web (FL-34 y FL-38)

**Issues:** #105, #121, #131, #133, #135, #146, #148, #177 y #184
**Equipo:** Google Chrome en macOS; navegador del teléfono para la versión publicada.
**Modo:** con la API y PostgreSQL locales en desarrollo; datos de prueba en la versión publicada en GitHub Pages.

| Prueba | Resultado | Evidencia |
|---|---|---|
| En ventana amplia, el contenido se centra con ancho máximo | Correcto | `issue146_06_web_ventana_amplia.png` |
| En ventana angosta, el contenido se ajusta al ancho | Correcto | `issue146_07_web_ventana_angosta.png` |
| Formulario de alta de producto con la API | Correcto | `issue105_01_formulario_alta.png`, `issue105_02_producto_guardado.png` |
| Cambio de disponibilidad y edición de un producto | Correcto | `issue105_03_disponibilidad.png`, `issue105_05_producto_editado.png` |
| La API rechaza una acción sin permiso y se muestra el mensaje | Correcto | `issue105_06_rechazo_sin_permiso.png` |
| Selección de imagen desde el navegador y vista previa | Correcto | `issue135_01_seccion_imagen_web.png`, `issue135_02_vista_previa.png` |
| Subida de la imagen a la API y miniatura en el menú | Correcto | `issue148_01_formulario_con_imagen.png`, `issue148_04_menu_cliente_con_imagen.png` |
| Pedido sin sesión pide iniciar sesión | Correcto | `issue121_01_aviso_sin_sesion.png` |
| Registro de pedido y consulta en "Mis pedidos" | Correcto | `issue121_03_pedido_registrado.png`, `issue121_04_mis_pedidos.png` |
| Publicar pregunta y respuesta en el foro | Correcto | `issue131_03_pregunta_publicada.png`, `issue131_05_respuesta_publicada.png` |
| El carrito se conserva al recargar la página | Correcto | `issue133_01_carrito_antes_de_recargar.png`, `issue133_02_carrito_despues_de_recargar.png` |
| Administración general: asignar y quitar responsables | Correcto | `issue177_05_asignado.png`, `issue177_08_quitado.png` |
| Correo no registrado muestra un mensaje claro | Correcto | `issue177_04_correo_inexistente.png` |
| GitHub Actions compila y publica la web | Correcto | `issue184_01_actions_verde.png` |
| La URL publicada abre en la computadora | Correcto | `issue184_02_web_publicada_computadora.png` |
| La URL publicada abre en el navegador del teléfono | Correcto | `issue184_03_web_publicada_celular.png` |

**URL publicada:** https://equipo-09-integrador-uaa-2026.github.io/proyecto-integrador-cafeterias-uaa-7c/

**Limitación:** la versión publicada usa los datos de prueba, porque la API no está desplegada en un servidor público; la conexión con la API se demostró en local.

## Distribución (FL-36, FL-37 y FL-38)

Release `v1.0.0` del repositorio, con `CafeteriasUAA-android.apk`, `CafeteriasUAA-windows.zip` e instrucciones de instalación (Issue #184). Evidencia: `issue184_08_release.png`.


## Versión final (entrega final)

**Issue:** #238
Pruebas de las funciones agregadas al cierre: diseño B · Cálida (#218), sesión expirada (#224), foto en el detalle del producto (#231), cliente y notas en pedidos recibidos (#228) y elección de establecimiento en el panel (#235).

### Web

**Equipo:** Google Chrome en macOS. **Modo:** versión publicada (datos de prueba), desarrollo con la API y PostgreSQL locales, y desarrollo en modo de demostración.

| Prueba | Modo | Resultado | Evidencia |
|---|---|---|---|
| La versión publicada muestra el diseño B en el inicio y el menú | Publicada | Correcto | `issue218_web_01_inicio.png`, `issue218_web_02_menu.png` |
| Al expirar la sesión, el inicio y las demás pantallas muestran que no hay sesión | Demostración | Correcto | `issue224_01_sesion_expirada.png` |
| La foto del producto aparece en el menú y en el detalle | API | Correcto | `issue231_01_menu_con_foto.png` |
| El detalle cambia de diseño según el ancho: portada en ventana angosta y dos columnas en ventana ancha | API | Correcto | `issue231_02_detalle_celular.png`, `issue231_03_detalle_computadora.png` |
| Un cliente envía un pedido con nota y el gestor ve su nombre y la nota en Pedidos recibidos | API | Correcto | `issue228_01_pedido_con_nota.png`, `issue228_02_pedidos_recibidos.png` |
| Un responsable con dos establecimientos elige cuál administrar | Demostración | Correcto | `issue235_01_elegir_establecimiento.png`, `issue235_02_panel_segundo_establecimiento.png` |

### Android

**Equipo:** teléfono Android. **Modo:** datos de prueba.

| Prueba | Resultado | Evidencia |
|---|---|---|
| El diseño B se ve bien en inicio, menú, panel del responsable y administración general | Correcto | `issue218_android_01_inicio.png`, `issue218_android_02_menu.png`, `issue218_android_03_panel.png`, `issue218_android_04_admin.png` |
| En horizontal, el diseño se ajusta al ancho | Correcto | `issue218_android_05_horizontal.png` |
| El APK final se instala y abre | Correcto | `issue238_android_01_detalle_producto.png` |
| En el APK final, el detalle del producto muestra la portada y la barra para agregar al carrito | Correcto | `issue238_android_01_detalle_producto.png` |
| En el APK final, un responsable con dos establecimientos elige cuál administrar | Correcto | `issue238_android_02_elegir_establecimiento.png` |
| En el APK final, Pedidos recibidos muestra el nombre del cliente y la nota | Correcto | `issue238_android_03_pedidos_recibidos.png` |

### Windows

**Equipo:** computadora con Windows de Vanessa Carolina Torres Rojas. **Modo:** ejecutable del Release (datos de prueba) y desarrollo con la API.

| Prueba | Modo | Resultado | Evidencia |
|---|---|---|---|
| El ejecutable final abre con el aviso de versión de demostración | Demostración | Pendiente | `issue238_windows_06_version_demo.png` |
| Menú de un establecimiento con datos de la API | API | Pendiente | `issue238_windows_01_catalogo_api.png` |
| Detalle del producto con foto en dos columnas | API | Pendiente | `issue238_windows_02_detalle_producto.png` |
| Envío de un pedido con nota | API | Pendiente | `issue238_windows_03_pedido_enviado.png` |
| Pedidos recibidos con el nombre del cliente y la nota | API | Pendiente | `issue238_windows_04_pedidos_recibidos.png` |
| Análisis del catálogo del administrador general | API | Pendiente | `issue238_windows_05_analisis_catalogo.png` |

### Distribución

Release `v1.0.0` actualizado con el APK y el ZIP de Windows de la versión final.