# INT-06 — Carga integral de datos sintéticos para demostración final

## Información general

- **Proyecto:** Cafeterías Universitarias UAA.
- **Código interno:** INT-06.
- **Issue:** #226.
- **Materia principal:** Ingeniería de Datos I.
- **Materias relacionadas:** Programación en Python, Programación de Dispositivos Móviles y Seguridad en Sistemas de Cómputo.
- **Responsable:** @carii-tr.
- **Rama:** `feature/int06-carga-datos-demostracion`.
- **Periodo de implementación:** 04/12/2026 al 05/12/2026.
- **Integraciones relacionadas:** INT-03, INT-04 e INT-05.
- **Decisión técnica:** DEC-060.
- **Pull Request:** #236.
- **Revisores asignados:** @valerroska y @vabersal05.
- **Estado:** Implementado y validado dentro del alcance comprobado; pendiente de integración en main mediante el PR #236.

---

## 1. Contexto

Mediante las integraciones anteriores se establecieron los componentes necesarios para la comunicación entre PostgreSQL distribuido, FastAPI y Flutter.

Sin embargo, el entorno contenía principalmente registros experimentales utilizados durante las pruebas individuales de Ingeniería de Datos y las primeras integraciones.

Para preparar la demostración final fue necesario incorporar un conjunto representativo de datos sintéticos que permitiera visualizar y comprobar el funcionamiento de los componentes integrados en condiciones más cercanas a las de una aplicación universitaria.

La implementación se realizó sobre la infraestructura existente, conservando los identificadores, registros experimentales, restricciones, relaciones y configuraciones previamente establecidas.

## 2. Objetivo general

Implementar y validar una carga integral de datos sintéticos que permita demostrar el funcionamiento de Cafeterías Universitarias UAA mediante PostgreSQL distribuido, FastAPI y Flutter.

### 2.1. Objetivos específicos

- Poblar el catálogo de los tres campus universitarios.
- Incorporar cafeterías, establecimientos, categorías y productos.
- Generar usuarios y asignaciones administrativas coherentes.
- Generar pedidos históricos y registros transaccionales.
- Incorporar actividad en los foros.
- Comprobar la integridad de los datos distribuidos.
- Verificar la replicación física de PostgreSQL.
- Validar la recuperación de información mediante FastAPI.
- Comprobar la visualización y operación de los datos mediante Flutter.
- Mejorar el contenido descriptivo del catálogo.
- Generar respaldos finales del entorno poblado.
- Documentar las actividades para facilitar su reproducción.

## 3. Alcance

La implementación comprende:

- Catálogo universitario.
- Usuarios, roles y asignaciones administrativas.
- Pedidos, detalles e historial.
- Pagos exclusivamente simulados.
- Cargos pendientes.
- Foros, preguntas y respuestas.
- Referencias de imágenes de productos.
- Descripciones, ingredientes y alérgenos ficticios.
- Verificación de referencias distribuidas.
- Replicación física.
- Integración funcional con FastAPI y Flutter.
- Respaldos finales de PostgreSQL.

No se incorporaron transacciones financieras reales ni información personal de estudiantes o trabajadores.

La automatización del arranque completo de las cuatro materias y la validación integral de Seguridad se mantienen fuera del alcance de INT-06.

## 4. Arquitectura utilizada

Se utilizó la infraestructura distribuida de PostgreSQL integrada previamente mediante INT-04.

| Nodo | Función | Contenedor | Puerto local |
|---|---|---|---|
| N0 | Referencias centrales, autenticación y publicaciones | cafeterias-dat11-n0 | 5433 |
| N1 | Fragmento de Campus Central | cafeterias-dat11-n1 | 5434 |
| N2 | Fragmento de Posta Zootécnica | cafeterias-dat11-n2 | 5435 |
| N3 | Fragmento de Campus Sur | cafeterias-dat11-n3 | 5436 |
| N1-R | Réplica física de N1 | cafeterias-dat12-n1r | Interno |

### 4.1. Flujo de integración

```mermaid
flowchart TD
    F[Flutter]
    A[FastAPI]
    N0[N0 - Referencias centrales]
    N1[N1 - Campus Central]
    N2[N2 - Posta Zootécnica]
    N3[N3 - Campus Sur]
    NR[N1-R - Réplica física]

    F <-->|HTTP / JSON| A
    A <-->|Consultas y autorización| N0
    A <-->|Operaciones transaccionales| N1
    A <-->|Operaciones transaccionales| N2
    A <-->|Operaciones transaccionales| N3
    N1 -->|Replicación física WAL| NR
```

Las escrituras de las cargas se realizaron únicamente sobre los cuatro nodos principales.

La réplica N1-R recibió los cambios mediante el mecanismo de replicación física previamente configurado.

## 5. Metodología de implementación

La implementación se organizó en diez etapas:

| Etapa | Actividad |
|---|---|
| P0 | Preparación y respaldos iniciales |
| P1 | Carga del catálogo e imágenes |
| P2 | Generación de usuarios y roles |
| P3 | Generación de pedidos y transacciones |
| P4 | Generación de publicaciones |
| P5 | Verificación integral y replicación |
| P6 | Validación mediante FastAPI |
| P7 | Validación mediante Flutter |
| P8 | Enriquecimiento del catálogo |
| P9 | Respaldos finales |

Cada etapa incluyó comprobaciones acordes con su alcance y la recopilación de evidencias.

## 6. P0 — Preparación y respaldos iniciales

Se verificó el estado de la rama de trabajo y de la infraestructura PostgreSQL.

La rama se creó a partir de main, tomando como referencia el commit `b134dc0`, correspondiente a la integración del Pull Request #225.

Antes de modificar los datos se generaron cuatro respaldos mediante `pg_dump` en formato personalizado.

Se comprobó la lectura del índice de los respaldos mediante `pg_restore -l` y se generaron hashes SHA-256.

Los respaldos permanecieron fuera del repositorio.

**Resultado:** entorno preparado para realizar la carga sintética.

**Evidencias:** 9 capturas correspondientes a P0.

## 7. P1 — Carga del catálogo e imágenes

Se implementó el archivo:

`database/integracion_int06/01_catalogo.sql`

La carga incorporó cafeterías, establecimientos, categorías, productos y opciones de menú.

Se conservaron los identificadores de registros experimentales reutilizados, evitando afectar las relaciones existentes.

### 7.1. Resultados generales

| Elemento | Cantidad |
|---|---:|
| Campus | 3 |
| Cafeterías | 8 |
| Establecimientos | 34 |
| Categorías | 22 |
| Productos | 602 |
| Opciones de menú | 706 |
| Foros | 35 |

### 7.2. Distribución por campus

| Campus | Cafeterías | Establecimientos | Menús |
|---|---:|---:|---:|
| Campus Central | 6 | 26 | 538 |
| Posta Zootécnica | 1 | 4 | 84 |
| Campus Sur | 1 | 4 | 84 |
| Total | 8 | 34 | 706 |

### 7.3. Cafeterías incorporadas

#### Campus Central

- Cafetería del 47.
- Cafetería Central.
- Cafetería Sur.
- Cafetería Norte.
- Cafetería UM.
- Cafetería Infoteca.

#### Posta Zootécnica

- Cafetería La Posta.

#### Campus Sur

- Cafetería Campus Sur.

### 7.4. Imágenes de demostración

Se incorporaron cinco imágenes base:

| Archivo | Productos asociados |
|---|---:|
| cafe.png | 76 |
| combo.png | 23 |
| comida.png | 387 |
| postre.png | 64 |
| refresco.png | 52 |
| Total | 602 |

Las imágenes se almacenaron en:

`backend/src/cafeterias_api/static/productos_base/`

Se modificó el mecanismo de recuperación de imágenes de FastAPI para admitir los cinco archivos PNG autorizados, conservando los controles existentes para las imágenes WebP.

También se actualizó `backend/pyproject.toml` para incluir los archivos PNG como recursos del paquete.

**Resultado:** catálogo disponible en los cuatro nodos principales.

**Evidencias:** 9 capturas correspondientes a P1.

## 8. P2 — Generación de usuarios, roles y gestores

Se implementó:

`database/integracion_int06/02_cargar_usuarios.py`

Se generaron cuentas sintéticas de clientes y gestores, utilizando identificadores reproducibles y correos de demostración.

Se conservaron las cuentas experimentales necesarias para las integraciones anteriores.

### 8.1. Resultados

| Elemento | Cantidad |
|---|---:|
| Usuarios totales | 299 |
| Clientes sintéticos generados | 260 |
| Gestores de establecimientos | 34 |
| Administrador general | 1 |
| Asignaciones a establecimientos | 34 |
| Asignaciones de roles después de sincronización | 331 |

Los usuarios pueden contar con más de un rol.

Se comprobó que cada establecimiento tuviera exactamente un gestor válido y que existiera un único administrador general.

### 8.2. Autenticación

Las contraseñas fueron procesadas mediante Argon2id.

Los secretos utilizados durante la generación de cuentas no se incorporaron a los archivos versionados.

Los perfiles se validaron posteriormente mediante FastAPI.

**Resultado:** cuentas de demostración disponibles para los tres tipos de usuarios.

**Evidencias:** 7 capturas correspondientes a P2.

## 9. P3 — Generación de pedidos y transacciones

Se implementó:

`database/integracion_int06/03_cargar_pedidos.py`

La carga generó 3000 pedidos sintéticos distribuidos entre los tres campus.

Los pedidos incorporaron detalles, estados, historial, métodos de pago simulados y cargos pendientes cuando correspondía.

### 9.1. Distribución transaccional

| Registro | N1 | N2 | N3 | Total |
|---|---:|---:|---:|---:|
| Pedidos | 2300 | 350 | 350 | 3000 |
| Detalles | 5784 | 879 | 890 | 7553 |
| Historial | 10709 | 1625 | 1605 | 13939 |
| Pagos | 2300 | 350 | 350 | 3000 |
| Cargos pendientes | 99 | 10 | 11 | 120 |

N0 permaneció sin pedidos, conforme a la distribución transaccional establecida.

### 9.2. Distribución de estados

| Estado | Cantidad |
|---|---:|
| ENTREGADO | 2400 |
| CANCELADO | 300 |
| NO_RECOGIDO | 120 |
| PENDIENTE | 60 |
| ACEPTADO | 30 |
| EN_PREPARACION | 45 |
| LISTO_PARA_RECOGER | 45 |
| Total | 3000 |

### 9.3. Conciliación de importes

| Fragmento | Importe acumulado |
|---|---:|
| N1 | $380,961.50 |
| N2 | $53,614.00 |
| N3 | $63,484.00 |
| Total | $498,059.50 |

Los importes corresponden exclusivamente a operaciones sintéticas y no representan ingresos reales.

### 9.4. Cargos pendientes

Se generaron 120 cargos asociados a pedidos no recogidos y sus correspondientes movimientos de creación.

Las pruebas adicionales de liquidación y anulación de cargos no fueron ejecutadas dentro de INT-06.

**Resultado:** carga transaccional distribuida completada.

**Evidencias:** 5 capturas correspondientes a P3.

## 10. P4 — Generación de publicaciones

Se implementó:

`database/integracion_int06/04_cargar_foros.py`

Se incorporaron conversaciones sintéticas relacionadas con los establecimientos y el foro general.

Las publicaciones se almacenaron exclusivamente en N0.

### 10.1. Resultados

| Ámbito | Foros | Preguntas | Respuestas |
|---|---:|---:|---:|
| Establecimientos | 34 | 170 | 290 |
| General | 1 | 30 | 60 |
| Total | 35 | 200 | 350 |

Se generaron 550 publicaciones sintéticas.

Se verificó la coherencia de sus fechas y ámbitos.

**Resultado:** los 35 foros cuentan con actividad de demostración.

**Evidencias:** 1 captura correspondiente a P4.

## 11. P5 — Verificación integral de PostgreSQL

Se implementaron:

- `database/integracion_int06/05_verificar_integracion.py`
- `database/integracion_int06/06_sincronizar_referencias.py`

### 11.1. Verificaciones realizadas

| Comprobación | Resultado |
|---|---|
| Cantidades del catálogo | Satisfactorio |
| Cantidad de usuarios por nodo | Satisfactorio |
| Equivalencia de referencias comparadas | Satisfactorio |
| Administrador general único | Satisfactorio |
| Un gestor válido por establecimiento | Satisfactorio |
| Ubicación de pedidos por campus | Satisfactorio |
| Conciliación de totales | Satisfactorio |
| Productos asociados al menú correspondiente | Satisfactorio |
| Fechas de pedidos e historial | Satisfactorio |
| Correspondencia del estado final | Satisfactorio |
| Coherencia de pagos de pedido | Satisfactorio |
| Coherencia de cargos | Satisfactorio |
| Movimientos de creación de cargos | Satisfactorio |
| Ámbito y fechas de publicaciones | Satisfactorio |
| Cobertura global de las 20 tablas del modelo | Satisfactorio |
| Comparación de las 20 tablas entre N1 y N1-R | Satisfactorio |

La equivalencia de referencias excluyó campos intencionalmente locales, como hashes de autenticación, fechas de asignación y UUID locales de foros.

Los historiales experimentales de roles conservaron sus diferencias previas entre nodos.

### 11.2. Incidencias de sincronización

Durante la primera ejecución del verificador se detectaron discrepancias en referencias experimentales.

Las principales diferencias correspondieron a:

- Una asignación del rol USUARIO_GENERAL ausente en los fragmentos.
- El campo `asignado_por` de un gestor en N1.
- Fechas de registro diferentes en cuentas experimentales.

Se utilizó N0 como referencia central para aplicar las correcciones.

Posteriormente se incorporó un script independiente para reproducir la sincronización.

### 11.3. Idempotencia comprobada

Se repitió la ejecución de los scripts de pedidos y publicaciones.

| Registro | Primera ejecución | Segunda ejecución |
|---|---:|---:|
| Pedidos sintéticos | 3000 | 3000 |
| Detalles | 7553 | 7553 |
| Historial | 13939 | 13939 |
| Pagos | 3000 | 3000 |
| Cargos | 120 | 120 |
| Preguntas | 200 | 200 |
| Respuestas | 350 | 350 |
| Importe acumulado | $498,059.50 | $498,059.50 |

No se detectaron duplicados ni variaciones en los conteos e importes comprobados.

El script de sincronización también confirmó la ausencia de correcciones pendientes.

La idempotencia completa de catálogo y usuarios no fue comprobada.

### 11.4. Replicación física

Se verificó que N1-R permaneciera en modo de recuperación.

La comparación realizada por el verificador confirmó la equivalencia de las 20 tablas entre N1 y N1-R.

### 11.5. Resultado final

```text
RESULTADO: P5 VERIFICACION DE LECTURA COMPLETADA SIN ERRORES
```

**Resultado:** validación principal de integridad y replicación completada satisfactoriamente.

**Evidencias:** 26 capturas correspondientes a P5.

## 12. P6 — Validación mediante FastAPI

Se ejecutó FastAPI utilizando la configuración distribuida de INT-04.

### 12.1. Disponibilidad

Los endpoints `/health` y `/ready` confirmaron:

- Modo: `postgresql_distribuido`.
- Persistencia configurada.
- PostgreSQL disponible.

### 12.2. Catálogo

| Elemento | PostgreSQL | FastAPI |
|---|---:|---:|
| Campus | 3 | 3 |
| Cafeterías | 8 | 8 |
| Establecimientos | 34 | 34 |
| Opciones de menú | 706 | 706 |

También se comprobó la distribución correspondiente a cada campus.

### 12.3. Imágenes

Se realizaron pruebas automatizadas para comprobar las imágenes PNG incorporadas y el funcionamiento previo del mecanismo de imágenes.

Resultado obtenido:

```text
17 passed, 1 warning in 3.96s
```

La advertencia correspondió a la depreciación de una dependencia de Starlette.

Las cinco imágenes PNG fueron recuperadas mediante HTTP 200, con tipo de contenido `image/png`.

### 12.4. Autenticación y autorización

Se validaron cuentas correspondientes a:

| Tipo de usuario | Resultado |
|---|---|
| Cliente general | Autenticación satisfactoria |
| Gestor de establecimiento | Autenticación satisfactoria |
| Administrador general | Autenticación satisfactoria |

Se verificó que el gestor tuviera acceso a su establecimiento y que el administrador general tuviera acceso a los 34 establecimientos.

### 12.5. Pedidos históricos

Se recuperaron 13 pedidos de un cliente sintético.

También se comprobó el detalle de un pedido por $155.00 MXN, incluyendo sus productos y los estados registrados en el historial.

### 12.6. Foros

Se recuperaron:

- 35 foros.
- 200 preguntas.
- 350 respuestas.

Los resultados coincidieron con los registros almacenados en PostgreSQL.

### 12.7. Indicadores administrativos

Se recuperaron los indicadores del establecimiento Barra de Café Barista para el periodo del 28/11/2026 al 04/12/2026.

Los indicadores fueron consultados satisfactoriamente por el gestor y el administrador general.

Una cuenta de cliente recibió HTTP 403 al intentar consultar los mismos indicadores.

Esta prueba comprobó el control de acceso de dicho endpoint, sin constituir una validación completa de los requisitos de Seguridad.

### 12.8. Codificación UTF-8

Se detectó una interpretación incorrecta de caracteres acentuados en Windows PowerShell.

La decodificación explícita de la respuesta HTTP confirmó que FastAPI entregaba correctamente el texto UTF-8 del perfil comprobado.

No fue necesario modificar los datos almacenados.

### 12.9. Dependencias

Durante el arranque se detectó la ausencia de `python-dotenv`, requerido por Uvicorn para cargar el archivo de configuración.

Se instaló la versión 1.2.4 y posteriormente se agregó a `backend/pyproject.toml`:

```toml
"python-dotenv>=1.2.4,<2",
```

La comprobación `pip check` terminó con:

```text
No broken requirements found.
```

**Resultado:** validación funcional principal de FastAPI completada.

**Evidencias:** 17 capturas correspondientes a P6.

## 13. P7 — Validación mediante Flutter

Se ejecutó Flutter Web utilizando Chrome y la API local:

- Flutter: puerto 8081.
- FastAPI: puerto 8000.

### 13.1. Funcionalidades visualizadas

- Selección de los tres campus.
- Cafeterías de Campus Central.
- Establecimientos.
- Menús y productos.
- Imágenes en el listado de productos.
- Precios y disponibilidad.
- Descripciones, ingredientes y alérgenos.
- Foros y publicaciones.
- Inicio de sesión.
- Historial de pedidos.
- Panel del gestor.
- Gestión de productos.
- Pedidos recibidos.
- Indicadores administrativos.
- Panel de administración general.
- Carrito de compras.
- Registro de un pedido.

La visualización de una interfaz no implica que todas sus operaciones hayan sido probadas exhaustivamente.

### 13.2. Registro de un pedido desde Flutter

Se registró un pedido adicional a los 3000 generados por P3.

| Campo | Valor |
|---|---|
| Identificador | ca6f4bf7-7b8c-4992-ae17-936dabe37465 |
| Campus | Campus Central |
| Cafetería | Cafetería Infoteca |
| Establecimiento | Jugos Naturales Sol |
| Producto | Agua mineral 600 ml |
| Cantidad | 1 |
| Precio unitario | $22.00 |
| Total | $22.00 |
| Método de pago | EFECTIVO |
| Estado inicial | PENDIENTE |
| Fragmento | N1 |

### 13.3. Persistencia

Se comprobó la presencia del pedido y sus relaciones en:

- `pedido`.
- `detalle_pedido`.
- `historial_pedido`.

### 13.4. Replicación del pedido nuevo

Se consultó la réplica física N1-R.

Se recuperaron correctamente el encabezado, detalle e historial correspondientes al pedido registrado desde Flutter.

Con esta prueba se comprobó el flujo:

```text
Flutter → FastAPI → PostgreSQL N1 → Réplica N1-R
```

El pedido adicional se conservó como evidencia funcional de integración.

### 13.5. Incidencia visual pendiente

Se observó que la imagen del producto Affogato aparecía en el listado del menú, pero no en la pantalla de detalle.

El detalle mostraba un icono genérico.

La incidencia quedó identificada para revisión de la integración con Flutter. No se confirmó definitivamente su causa mediante inspección del código.

### 13.6. Limitación de cobertura visual

Los tres campus y sus catálogos fueron comprobados mediante FastAPI.

No se incorporaron evidencias visuales específicas de navegación interior en Posta Zootécnica y Campus Sur.

**Resultado:** flujos principales de integración visual y transaccional comprobados.

**Evidencias:** 30 capturas correspondientes a P7.

## 14. P8 — Enriquecimiento del catálogo

Durante la validación visual se identificó que las descripciones, ingredientes y alérgenos iniciales contenían información genérica.

Se implementó:

`database/integracion_int06/07_mejorar_catalogo.py`

### 14.1. Alcance de la actualización

Se mejoraron exclusivamente:

- Descripciones.
- Ingredientes.
- Alérgenos de recetas simuladas.

Se conservaron:

- Identificadores.
- Nombres.
- Categorías.
- Imágenes.
- Precios.
- Disponibilidad.
- Registros transaccionales.

### 14.2. Resultados

| Nodo | Productos actualizados o sincronizados |
|---|---:|
| N0 | 602 |
| N1 | 602 |
| N2 | 602 |
| N3 | 602 |
| N1-R | 602 |

Se verificó que los campos protegidos y las transacciones permanecieran intactos.

### 14.3. Validación visual

Se comprobó mediante Flutter la actualización del producto Affogato.

La pantalla mostró su nueva descripción, ingredientes y alérgenos simulados.

### 14.4. Consideraciones alimentarias

Las recetas incorporadas son ficticias y se identifican expresamente como información de demostración.

No deben utilizarse para tomar decisiones reales sobre alergias o consumo de alimentos.

No se incorporaron calorías ni macronutrientes, debido a que no existen campos específicos para estos valores en el modelo utilizado.

**Resultado:** catálogo descriptivo enriquecido y sincronizado.

**Evidencias:** 2 capturas correspondientes a P8.

## 15. P9 — Respaldos finales

El 05/12/2026 se generaron los respaldos finales de los cuatro nodos principales de PostgreSQL.

### 15.1. Archivos generados

| Archivo | Tamaño en bytes |
|---|---:|
| int06_final_n0.dump | 237304 |
| int06_final_n1.dump | 1019538 |
| int06_final_n2.dump | 279870 |
| int06_final_n3.dump | 279438 |
| Total | 1816150 |

Los respaldos se generaron mediante `pg_dump` en formato personalizado.

Se comprobó la lectura del índice mediante `pg_restore -l` y se generó un manifiesto de hashes SHA-256.

### 15.2. Conservación

Los archivos permanecen fuera del repositorio, en el almacenamiento local del equipo responsable de ejecutar la demostración final.

No se publicaron respaldos, contraseñas ni configuraciones privadas en GitHub.

### 15.3. Limitaciones

La validación realizada no constituye una restauración completa.

La recuperación integral, los respaldos de roles globales y la automatización del entorno se mantienen como actividades posteriores.

**Resultado:** respaldos finales de PostgreSQL generados y verificados dentro del alcance indicado.

**Evidencias:** 3 capturas correspondientes a P9.

## 16. Registro de incidencias

| Incidencia | Causa identificada o probable | Solución | Estado |
|---|---|---|---|
| Detección de 261 clientes en P3 | Filtro demasiado amplio | Identificación mediante UUID exactos de INT-06 | Resuelta |
| Diferencias en asignaciones de roles | Referencias experimentales no sincronizadas | Sincronización desde N0 | Resuelta |
| Diferencias en fechas de registro | Inserciones experimentales realizadas en momentos distintos | Sincronización desde N0 | Resuelta |
| Ausencia de python-dotenv | Dependencia no instalada ni declarada | Instalación y actualización de pyproject.toml | Resuelta |
| Conteos HTTP iguales a uno | Encapsulación de respuestas en PowerShell | Corrección de los comandos de conteo | Resuelta |
| Caracteres acentuados incorrectos en terminal | Interpretación de UTF-8 en PowerShell | Decodificación explícita | Resuelta en la comprobación realizada |
| Información descriptiva genérica | Alcance inicial de los datos sintéticos | Enriquecimiento de los 602 productos | Resuelta |
| Imagen genérica en detalle de producto | Causa pendiente de confirmar | Identificación para revisión de Flutter | Pendiente |

## 17. Inventario final de datos

### 17.1. Inventario relacional lógico

| Tabla | Registros |
|---|---:|
| campus | 3 |
| cafeteria | 8 |
| establecimiento | 34 |
| categoria | 22 |
| producto | 602 |
| menu | 706 |
| usuario | 299 |
| rol | 3 |
| usuario_rol | 331 |
| usuario_establecimiento | 34 |
| historial_roles | 326 en N0 |
| pedido | 3008 |
| detalle_pedido | 7561 |
| historial_pedido | 13947 |
| pago | 3000 |
| cargo_pendiente | 120 |
| movimiento_cargo | 120 |
| foro | 35 |
| pregunta | 200 |
| respuesta | 350 |

El inventario transaccional final se obtiene considerando la carga verificada de P5 y el pedido adicional comprobado en P7.

Los 3008 pedidos corresponden a:

- 3000 pedidos sintéticos de INT-06.
- 7 pedidos experimentales anteriores.
- 1 pedido registrado desde Flutter.

Las referencias copiadas entre nodos y las copias físicas de N1-R no se contabilizan como registros lógicos adicionales.

Las cantidades de historial de roles pueden diferir entre nodos debido a registros experimentales previos.

## 18. Matriz de pruebas y cobertura

| Prueba | Resultado |
|---|---|
| Carga del catálogo | Satisfactoria |
| Generación de usuarios | Satisfactoria |
| Asignaciones administrativas | Satisfactoria |
| Generación distribuida de pedidos | Satisfactoria |
| Generación de publicaciones | Satisfactoria |
| Integridad de referencias comparadas | Satisfactoria |
| Conciliación transaccional | Satisfactoria |
| Replicación de N1 | Satisfactoria |
| Idempotencia de pedidos | Satisfactoria |
| Idempotencia de publicaciones | Satisfactoria |
| Idempotencia de sincronización | Satisfactoria |
| Idempotencia completa del catálogo | No ejecutada |
| Idempotencia completa de usuarios | No ejecutada |
| Pruebas automatizadas de imágenes | 17/17 satisfactorias |
| Disponibilidad de FastAPI | Satisfactoria |
| Consultas del catálogo | Satisfactoria |
| Autenticación de tres perfiles | Satisfactoria |
| Consulta de pedidos históricos | Satisfactoria |
| Consulta de publicaciones | Satisfactoria |
| Indicadores administrativos | Satisfactoria |
| Rechazo de cliente no autorizado | HTTP 403 |
| Flujos principales de Flutter | Satisfactoria dentro del alcance comprobado |
| Registro de pedido desde Flutter | Satisfactoria |
| Persistencia del pedido nuevo | Satisfactoria |
| Replicación del pedido nuevo | Satisfactoria |
| Enriquecimiento del catálogo | Satisfactoria |
| Visualización del catálogo enriquecido | Satisfactoria mediante producto representativo |
| Imagen en detalle de producto | Incidencia pendiente |
| Liquidación y anulación de cargos | No ejecutada |
| Generación de respaldos finales | Satisfactoria |
| Restauración completa | No ejecutada |
| Integración completa de Seguridad | Fuera del alcance |

## 19. Evidencias

Las evidencias se encuentran en:

`docs/integracion/evidencias/int06/`

### 19.1. Distribución

| Etapa | Cantidad |
|---|---:|
| P0 | 9 |
| P1 | 9 |
| P2 | 7 |
| P3 | 5 |
| P4 | 1 |
| P5 | 26 |
| P6 | 17 |
| P7 | 30 |
| P8 | 2 |
| P9 | 3 |
| Total | 109 |

Se verificó la ausencia de duplicados exactos mediante SHA-256.

Se excluyeron capturas de diálogos de introducción de contraseñas para evitar su incorporación innecesaria al repositorio.

El índice contiene la relación entre los nombres originales y definitivos de las capturas.

[Consultar índice de evidencias](evidencias/int06/INDICE_EVIDENCIAS.md)

## 20. Archivos implementados y modificados

### 20.1. Scripts de datos

- `database/integracion_int06/01_catalogo.sql`
- `database/integracion_int06/02_cargar_usuarios.py`
- `database/integracion_int06/03_cargar_pedidos.py`
- `database/integracion_int06/04_cargar_foros.py`
- `database/integracion_int06/05_verificar_integracion.py`
- `database/integracion_int06/06_sincronizar_referencias.py`
- `database/integracion_int06/07_mejorar_catalogo.py`

### 20.2. Backend

- `backend/pyproject.toml`
- `backend/src/cafeterias_api/routers/imagenes.py`
- `backend/src/cafeterias_api/static/productos_base/`
- `backend/tests/test_imagenes_base_int06.py`

### 20.3. Documentación

- `database/integracion_int06/README.md`
- `docs/integracion/carga_datos_demostracion_int06.md`
- `docs/integracion/evidencias/int06/`
- `docs/bitacora_ia.md`
- `docs/registro_decisiones.md`

Los archivos generados automáticamente por Flutter, las cachés de Python, los archivos de configuración privada y los respaldos de bases de datos no forman parte de la implementación versionada.

## 21. Limitaciones y actividades posteriores

Se mantienen identificadas las siguientes actividades:

1. Comprobar la idempotencia completa del catálogo y usuarios.
2. Validar escenarios de liquidación y anulación de cargos.
3. Revisar la imagen en la pantalla de detalle de Flutter.
4. Completar la cobertura visual interior de los otros campus.
5. Realizar una prueba completa de restauración.
6. Respaldar roles globales y configuraciones privadas.
7. Consolidar el respaldo del entorno analítico de MongoDB.
8. Automatizar el arranque, verificación y detención del proyecto.
9. Validar la integración completa de Seguridad.
10. Realizar un ensayo conjunto de las cuatro materias.

La demostración final está prevista para ejecutarse desde el equipo local de la responsable de Ingeniería de Datos.

Estas actividades se gestionarán mediante integraciones posteriores cuando corresponda, evitando ampliar indefinidamente el alcance de INT-06.

## 22. Conclusiones

INT-06 permitió transformar el entorno experimental del proyecto en un conjunto representativo de datos sintéticos para la demostración final.

Se comprobó la carga de las 20 tablas del modelo relacional, la distribución transaccional por campus, la sincronización de referencias y la replicación física de PostgreSQL.

La integración con FastAPI permitió recuperar el catálogo, autenticar usuarios, consultar pedidos, recuperar publicaciones y visualizar indicadores administrativos.

Mediante Flutter se comprobaron los principales flujos visuales y el registro de un pedido adicional, cuya persistencia y replicación fueron verificadas directamente en PostgreSQL.

El enriquecimiento del catálogo permitió mejorar la presentación de los productos sin modificar precios, identificadores ni transacciones existentes.

Finalmente, se generaron respaldos de los cuatro nodos principales y se organizaron 109 evidencias para respaldar las actividades realizadas.

La implementación se considera satisfactoria dentro del alcance comprobado, conservando las limitaciones identificadas para integraciones posteriores.

## 23. Referencias internas

- Issue #226.
- Pull Request #223 — INT-04.
- Pull Request #225 — Integración previa de análisis y catálogo.
- [README de INT-06](../../database/integracion_int06/README.md).
- [Índice de evidencias](evidencias/int06/INDICE_EVIDENCIAS.md).
- [Bitácora de IA](../bitacora_ia.md).
- [Registro de decisiones](../registro_decisiones.md).