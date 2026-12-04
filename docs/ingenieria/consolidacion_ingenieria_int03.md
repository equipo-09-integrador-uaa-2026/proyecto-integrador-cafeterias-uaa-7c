
# INT-03 — Consolidación de Ingeniería de Datos e infraestructura distribuida

## 1. Datos generales

| Elemento | Información |
|---|---|
| Proyecto | Cafeterías UAA |
| Asignatura | Ingeniería de Datos I |
| Entrega | Final |
| Responsable | Vanessa Carolina Torres Rojas |
| Fecha de implementación | 03–04 de diciembre de 2026 |
| Issue | #204 |
| Identificador | INT-03 |
| Decisión técnica | DEC-058 |
| Rama | feature/int03-consolidacion-ingenieria |
| Estado | Validación experimental realizada; integración distribuida con FastAPI pendiente |

## 2. Introducción

Durante las entregas anteriores del Proyecto Integrador Cafeterías UAA se desarrollaron diferentes implementaciones experimentales relacionadas con el diseño de bases de datos, fragmentación, replicación, recuperación, seguridad, procesamiento de información y análisis de datos.

Estas implementaciones permitieron comprobar individualmente los requisitos de Ingeniería de Datos I. Sin embargo, varias de ellas utilizaron laboratorios independientes, estructuras experimentales y conjuntos de datos sintéticos específicos.

INT-03 surge como una actividad complementaria de consolidación para reutilizar dichos antecedentes, incorporar el modelo relacional actualizado a la infraestructura distribuida y verificar la compatibilidad de los componentes disponibles.

La consolidación se realizó procurando conservar las bases históricas, evitar modificaciones destructivas y establecer una separación explícita entre las funcionalidades verificadas experimentalmente y las dependencias pendientes de integración con Python y Flutter.

## 3. Objetivos

### 3.1. Objetivo general

Consolidar y validar experimentalmente la infraestructura PostgreSQL y MongoDB del Proyecto Integrador Cafeterías UAA, reutilizando las implementaciones previas de Ingeniería de Datos y preparando los componentes necesarios para su integración con Python y Flutter.

### 3.2. Objetivos específicos

- Identificar y conservar los recursos existentes.
- Generar respaldos preventivos antes de modificar la infraestructura.
- Instalar el modelo relacional actualizado en los nodos distribuidos.
- Implementar restricciones de fragmentación por campus.
- Mantener un directorio de fragmentos en N0.
- Comprobar la reconstrucción lógica de los pedidos.
- Verificar la replicación física de N1 hacia N1-R.
- Aplicar roles y privilegios diferenciados.
- Implementar autenticación SCRAM-SHA-256.
- Habilitar conexiones TLS con validación de identidad.
- Proteger la conexión de replicación WAL.
- Comprobar disponibilidad parcial y recuperación.
- Reutilizar el componente analítico MongoDB.
- Validar la alimentación mediante Python, Pandas y Matplotlib.
- Verificar respaldos, restauraciones e integridad.
- Implementar sincronización controlada de menús.
- Identificar dependencias pendientes de integración.

## 4. Antecedentes

INT-03 reutiliza las implementaciones de Ingeniería de Datos desarrolladas previamente.

| Actividad | Antecedente reutilizado |
|---|---|
| DAT-06, DAT-07 y DAT-08 | Procedimientos, funciones y triggers de cálculo de pedidos |
| DAT-09 | Diseño de arquitectura distribuida |
| DAT-10 | Modelo relacional |
| DAT-11 | Fragmentación horizontal |
| DAT-12 | Replicación física |
| DAT-16 | Failover manual |
| DAT-17 | Partición de red |
| DAT-18 | Resincronización PostgreSQL |
| DAT-19 | Monitoreo de nodos |
| DAT-20 | Usuarios y sesiones |
| DAT-21 | Crecimiento de almacenamiento |
| DAT-22 | Política de respaldos |
| DAT-23 | Restauración de datos |
| DAT-24 | Roles y privilegios |
| DAT-25 | Cifrado en tránsito |
| DAT-26 | Cifrado en reposo |
| DAT-27 | Enmascaramiento |
| DAT-28 | Modelo documental MongoDB |
| DAT-29 | Alimentación analítica |
| DAT-30 | Carga sintética |
| DAT-31 | Consultas distribuidas |
| DAT-32 | Directorio de fragmentos |
| DAT-33 | Recuperación y promoción de primario |

Los antecedentes constituyen evidencia experimental complementaria. No todas las pruebas originales se repitieron dentro de INT-03.

## 5. Alcance de la consolidación

Se reutilizaron los cuatro nodos PostgreSQL correspondientes a DAT-11 y la réplica física N1-R de DAT-12.

Se crearon nuevas bases de integración dentro de las instancias existentes, conservando las bases históricas.

También se reutilizó el contenedor MongoDB del componente analítico de Python.

La implementación se limita a un entorno académico local ejecutado mediante Docker Desktop.

No representa un despliegue de producción ni una infraestructura distribuida entre servidores físicos independientes.

## 6. Arquitectura de datos

### 6.1. PostgreSQL

| Nodo | Responsabilidad | Base de integración | Puerto |
|---|---|---|---:|
| N0 | Referencias centrales y directorio | cafeterias_int_n0 | 5433 |
| N1 | Campus Central | cafeterias_int_n1 | 5434 |
| N2 | Posta Zootécnica | cafeterias_int_n2 | 5435 |
| N3 | Campus Sur | cafeterias_int_n3 | 5436 |
| N1-R | Réplica física de N1 | cafeterias_int_n1 | Interno |

La fragmentación se realiza utilizando el identificador de campus.

Cada nodo conserva las referencias necesarias para satisfacer las restricciones de integridad de sus pedidos.

N0 funciona como fuente de referencia para la sincronización manual del menú y contiene el directorio de fragmentos.

### 6.2. MongoDB

MongoDB se utiliza como componente complementario para almacenar y procesar eventos analíticos semiestructurados.

La base utilizada es `cafeterias_uaa_analitica`, con la colección `eventos_consulta`.

El componente funciona de manera independiente de las transacciones PostgreSQL.

### 6.3. Diagrama de arquitectura

```mermaid
flowchart TD
    Flutter[Aplicacion Flutter]
    API[Backend FastAPI]

    N0[(N0 - Referencias)]
    N1[(N1 - Campus Central)]
    N2[(N2 - Posta Zootecnica)]
    N3[(N3 - Campus Sur)]
    N1R[(N1-R - Replica)]

    ETL[ETL Python]
    Mongo[(MongoDB)]
    Pandas[Pandas]
    Matplotlib[Matplotlib]

    Flutter --> API

    API -. Conexion distribuida pendiente .-> N0
    API -. Enrutamiento pendiente .-> N1
    API -. Enrutamiento pendiente .-> N2
    API -. Enrutamiento pendiente .-> N3

    N0 -->|Sincronizacion manual de menu| N1
    N0 -->|Sincronizacion manual de menu| N2
    N0 -->|Sincronizacion manual de menu| N3

    N1 -->|Streaming WAL cifrado| N1R

    ETL --> Mongo
    Mongo --> Pandas
    Pandas --> Matplotlib
```

Las conexiones punteadas representan dependencias pendientes de integración. No constituyen funcionalidades acreditadas mediante las pruebas INT-03.

## 7. Inventario y preservación de infraestructura

Antes de realizar modificaciones se revisaron:

- Contenedores Docker.
- Proyectos Docker Compose.
- Redes.
- Volúmenes.
- Bases de datos.
- Esquemas.
- Tablas.
- Funciones.
- Procedimientos.
- Triggers.
- Roles.
- Configuración TLS.
- Estado de replicación.
- Directorio de fragmentos.
- Datos experimentales existentes.

Se identificaron los laboratorios históricos y se evitó su eliminación.

Las bases nuevas se crearon separadamente de las utilizadas en DAT-11, DAT-21 y DAT-30.

La creación de las bases de integración no requirió eliminar los volúmenes existentes.

## 8. Respaldos preventivos PostgreSQL

### 8.1. Generación de respaldos

Se generaron cinco respaldos lógicos mediante `pg_dump`, utilizando formato personalizado.

| Base respaldada | Tamaño en bytes |
|---|---:|
| cafeterias_n0 | 1 735 003 |
| cafeterias_n1 | 615 047 |
| cafeterias_n2 | 615 255 |
| cafeterias_n3 | 609 377 |
| cafeterias_uaa_dev | 81 130 |

Los respaldos fueron almacenados fuera del repositorio.

Se verificaron sus huellas SHA-256 y su legibilidad mediante `pg_restore -l`.

También se conservaron quince archivos de configuración PostgreSQL correspondientes a las cinco instancias evaluadas.

### 8.2. Restauración experimental

La base de desarrollo se restauró en una base independiente denominada:

`cafeterias_int03_recovery_20261203_235931`

La restauración concluyó satisfactoriamente mediante `pg_restore`, utilizando control de errores y una transacción única.

### 8.3. Resultados

| Objeto | Cantidad recuperada |
|---|---:|
| Tablas | 20 |
| Funciones | 13 |
| Procedimientos | 1 |
| Triggers | 13 |
| Índices totales | 39 |
| Restricciones | 162 |
| Registros | 23 |

Se comprobaron los conteos y huellas de las veinte tablas originales y restauradas.

Las huellas coincidieron para todas las tablas verificadas.

Los índices y restricciones evaluados permanecieron válidos.

La duración observada del comando de restauración fue aproximadamente 5.60 segundos, incluyendo la interacción de autenticación.

Esta medición no constituye un RTO general ni un benchmark de recuperación.

### 8.4. Limitaciones

La restauración se realizó sobre el respaldo de la base local de desarrollo, no sobre los cinco respaldos de manera independiente.

Los roles globales y las configuraciones de instancia requieren mecanismos complementarios de recuperación.

No se acredita recuperación completa de toda la infraestructura distribuida a partir de estos respaldos.

## 9. Instalación del modelo relacional

Se reutilizó el archivo:

`database/postgresql/crear_bd.sql`

También se incorporaron las implementaciones anteriores de cálculo del total de los pedidos:

- Función `calcular_total_pedido`.
- Procedimiento `actualizar_total_pedido`.
- Trigger de actualización automática del total.

El modelo se instaló en cuatro nuevas bases de integración.

Cada base contó inicialmente con veinte tablas del modelo relacional.

Posteriormente se agregó el directorio de fragmentos exclusivamente a N0.

La instalación preservó las bases históricas existentes.

Se verificó también la aparición del modelo en N1-R mediante replicación física.

## 10. Fragmentación horizontal y derivada

### 10.1. Fragmentación horizontal

Se establecieron restricciones CHECK sobre `pedido.id_campus`.

| Nodo | Campus autorizado |
|---|---:|
| N1 | 1 |
| N2 | 2 |
| N3 | 3 |

Las restricciones impiden almacenar pedidos correspondientes a otro campus.

N0 contiene una restricción adicional que impide almacenar pedidos directamente.

### 10.2. Fragmentación derivada

Los detalles de pedido permanecen en el mismo fragmento que su pedido correspondiente.

Las restricciones y validaciones existentes impiden asociar detalles con pedidos inexistentes en el fragmento local.

### 10.3. Directorio de fragmentos

El directorio se ubicó en N0 y contiene seis entradas:

- PEDIDO_1.
- PEDIDO_2.
- PEDIDO_3.
- DETALLE_PEDIDO_1.
- DETALLE_PEDIDO_2.
- DETALLE_PEDIDO_3.

El directorio permite identificar el destino correspondiente a cada fragmento.

No se implementó todavía su utilización automática desde FastAPI.

## 11. Carga de datos sintéticos

Se prepararon datos ficticios para los tres campus.

Los identificadores se definieron de manera determinista para facilitar la reproducción y verificación.

Los registros fueron incorporados exclusivamente a las bases de integración.

### 11.1. Pedidos de prueba

| Nodo | Campus | Producto | Cantidad | Precio unitario | Total |
|---|---|---|---:|---:|---:|
| N1 | Campus Central | Molletes | 2 | 35.50 | 71.00 |
| N2 | Posta Zootécnica | Torta | 3 | 50.00 | 150.00 |
| N3 | Campus Sur | Ensalada | 4 | 45.00 | 180.00 |

### 11.2. Resultado global

- Pedidos: 3.
- Importe global: 401.00.
- Identificadores duplicados: 0.
- Pedidos almacenados fuera de su fragmento: 0.
- Totales incorrectos: 0.

Los datos son exclusivamente sintéticos y no representan transacciones comerciales reales.

## 12. Reconstrucción lógica y pruebas negativas

La reconstrucción global se realizó mediante un script PowerShell que consulta el directorio de fragmentos de N0 y recupera los pedidos desde N1, N2 y N3.

Se comprobó la correspondencia entre los importes almacenados y los calculados mediante los detalles.

Se realizaron cinco pruebas negativas:

1. Intento de registrar un pedido en N0.
2. Intento de registrar un pedido de otro campus en N1.
3. Intento de registrar un pedido de otro campus en N2.
4. Intento de registrar un pedido de otro campus en N3.
5. Intento de asociar un detalle con un pedido inexistente en el fragmento local.

Las cinco operaciones fueron rechazadas correctamente.

Las comprobaciones utilizan consultas administrativas directas y no acreditan autorización ni enrutamiento desde la API.

## 13. Replicación física

Se conservó la replicación física asíncrona entre N1 y N1-R.

La creación de la base `cafeterias_int_n1`, las estructuras relacionales, las restricciones, las cuentas y los datos de prueba se propagaron mediante WAL.

### 13.1. Estado observado

| Parámetro | Resultado |
|---|---|
| Primario | N1 |
| Réplica | N1-R |
| Estado | streaming |
| Modalidad | async |
| Réplica en recuperación | true |
| Retraso WAL observado | 0 bytes |
| Pedidos replicados | 1 |
| Importe replicado | 71.00 |

La diferencia WAL de cero bytes corresponde a las mediciones realizadas y no garantiza ausencia permanente de retraso.

## 14. Roles y privilegios

Se definieron cinco tipos de roles de servicio:

| Rol | Responsabilidad |
|---|---|
| cafeterias_api | Lectura de catálogo |
| cafeterias_auth | Lectura restringida para autenticación |
| cafeterias_pedidos | Operaciones autorizadas de pedidos |
| cafeterias_writer | Actualizaciones autorizadas |
| cafeterias_analitica | Consulta de vistas analíticas |

Se crearon cinco roles en cada uno de los cuatro primarios.

Inicialmente se establecieron como NOLOGIN.

Se aplicaron privilegios diferenciados según las responsabilidades de cada nodo.

Se revocaron permisos públicos seleccionados y se crearon vistas analíticas restringidas.

### 14.1. Verificaciones de autorización

| Tipo de prueba | Cantidad |
|---|---:|
| Operaciones autorizadas | 11 |
| Operaciones no autorizadas | 9 |
| Total de verificaciones | 20 |

Las veinte verificaciones mediante SET ROLE fueron satisfactorias.

### 14.2. Limitaciones

La configuración no contempla todavía todos los roles y permisos adicionales utilizados por el backend actualizado.

Los resultados no acreditan compatibilidad completa con las operaciones de registro de usuarios, responsables, foros, indicadores, pagos y cargos pendientes.

## 15. Protección de conexiones PostgreSQL

### 15.1. Autoridad certificadora

Se generó una autoridad certificadora local específica para INT-03.

Se utilizaron:

- Clave RSA de 4096 bits para la CA.
- Claves RSA de 2048 bits para los servidores.
- Firma SHA-256.
- Certificados individuales para las cinco instancias.
- Vigencia nominal de 365 días.
- Permisos 600 para las claves privadas.

Los certificados incluyen nombres alternativos correspondientes a las identidades verificadas de los servidores.

No se incorporaron las claves privadas al repositorio.

### 15.2. Habilitación TLS

TLS fue habilitado en los cuatro primarios y la réplica.

Se verificaron cinco conexiones mediante `sslmode=verify-full`.

Las cinco negociaron:

- TLS 1.3.
- TLS_AES_256_GCM_SHA384.
- Cifrado simétrico de 256 bits.

Se comprobó el rechazo de una conexión que utilizaba una identidad de servidor incorrecta.

### 15.3. Aislamiento de conexiones

Se configuraron reglas específicas en `pg_hba.conf` para los cinco tipos de roles de servicio.

Las reglas permiten conexiones TCP cifradas hacia las bases de integración autorizadas y rechazan conexiones alternativas de dichos roles.

Se conservaron las reglas administrativas e históricas necesarias para los laboratorios existentes.

### 15.4. Autenticación SCRAM

Se habilitaron cinco cuentas representativas:

| Nodo | Cuenta |
|---|---|
| N0 | cafeterias_api |
| N0 | cafeterias_auth |
| N1 | cafeterias_pedidos |
| N2 | cafeterias_writer |
| N3 | cafeterias_analitica |

Se verificaron cinco autenticaciones exitosas mediante SCRAM y TLS.

También se realizaron cuatro pruebas negativas en N0:

- Conexión sin cifrado.
- Acceso a una base histórica.
- Conexión local mediante socket.
- Contraseña incorrecta.

Las cuatro operaciones fueron rechazadas correctamente.

Los quince roles restantes de los cuatro primarios permanecieron como NOLOGIN.

N1-R recibió los roles de N1 mediante replicación física.

## 16. Cifrado de replicación WAL

Se configuró la conexión de N1-R hacia N1 utilizando `sslmode=verify-full` y el certificado de la autoridad certificadora INT-03.

Se incorporaron reglas específicas en el primario para exigir TLS a la cuenta `dat12_replica`.

### 16.1. Resultados

| Parámetro | Resultado |
|---|---|
| Estado | streaming |
| Usuario | dat12_replica |
| Modalidad | async |
| SSL | true |
| Protocolo | TLS 1.3 |
| Cifrado | TLS_AES_256_GCM_SHA384 |
| Diferencia WAL observada | 0 bytes |
| Replicación sin TLS | Rechazada |

La réplica conservó el pedido de prueba y su importe de 71.00.

## 17. Disponibilidad y recuperación

Se realizó una interrupción controlada del nodo N2.

Durante la interrupción se verificó la disponibilidad independiente de N1 y N3.

| Etapa | N1 | N2 | N3 |
|---|---|---|---|
| Inicial | Disponible | Disponible | Disponible |
| Interrupción | Disponible | Detenido | Disponible |
| Recuperación | Disponible | Disponible | Disponible |

Durante la interrupción permanecieron accesibles dos pedidos correspondientes a N1 y N3, con un importe conjunto de 251.00.

Después de recuperar N2 se reconstruyeron los tres pedidos originales por 401.00.

No se detectaron duplicados, ubicaciones incorrectas ni totales inconsistentes.

La prueba demuestra disponibilidad parcial y recuperación del fragmento detenido.

No acredita failover automático ni disponibilidad total durante la pérdida de un fragmento sin réplica.

## 18. Infraestructura MongoDB

Se reutilizó el componente analítico existente de Python.

| Elemento | Resultado |
|---|---|
| Motor | MongoDB 8.0.38 |
| Arquitectura | Standalone |
| Puerto | 127.0.0.1:27018 |
| Base | cafeterias_uaa_analitica |
| Colección | eventos_consulta |
| Persistencia | Volumen Docker |
| Autenticación | Usuario analítico readWrite |
| Cliente | PyMongo |

La colección no existía inicialmente en esta base de datos.

El script de conexión de Python permitió crearla mediante la configuración de índices.

Se verificó la existencia de los laboratorios históricos MongoDB, incluyendo DAT-21, DAT-27, DAT-28, DAT-29 y DAT-30.

## 19. Alimentación analítica

Se reutilizaron los scripts existentes:

- `backend/scripts/probar_conexion_mongodb.py`
- `backend/scripts/ejecutar_analitica_mongodb.py`
- `backend/scripts/verificar_indicadores_mongodb.py`

Se utilizó el entorno virtual existente en `.venv/`.

No se modificó el código funcional del backend.

### 19.1. Primera alimentación

Se generaron 100 000 eventos sintéticos utilizando la semilla 2026.

| Indicador | Resultado |
|---|---:|
| Eventos procesados | 100 000 |
| Eventos nuevos | 100 000 |
| Eventos existentes | 0 |
| Documentos almacenados | 100 000 |
| Duplicados | 0 |

### 19.2. Distribución por tipo

| Tipo de evento | Documentos |
|---|---:|
| consulta_disponibilidad | 33 391 |
| consulta_menu | 33 270 |
| consulta_producto | 33 339 |
| Total | 100 000 |

### 19.3. Distribución por campus

| Campus | Documentos |
|---|---:|
| Campus Central | 50 000 |
| Posta Zootécnica | 50 000 |
| Campus Sur | 0 |
| Total | 100 000 |

El generador sintético actual contempla únicamente dos campus.

La incorporación de Campus Sur requiere coordinación con la responsable del componente Python.

La prueba demuestra el funcionamiento del proceso de alimentación, pero no una representación completa de los tres campus.

### 19.4. Índices

Se verificaron tres índices:

- `_id_`.
- `id_evento_unico`.
- `campus_tipo_evento`.

El índice único de eventos contribuye a evitar duplicados.

## 20. Conciliación de indicadores

Se utilizaron cálculos independientes mediante Pandas para verificar los resultados de MongoDB.

Se comprobaron:

- Conteos de eventos por tipo.
- Resultados agrupados por campus.
- Duraciones promedio por tipo de evento.

Las tres comparaciones fueron satisfactorias.

Se generaron tres archivos PNG mediante Matplotlib:

- `consultas_por_tipo.png`.
- `resultados_por_campus.png`.
- `duracion_promedio_por_tipo.png`.

Los resultados corresponden exclusivamente al conjunto sintético generado.

No constituyen indicadores de utilización real de Cafeterías UAA.

## 21. Idempotencia

Se repitió la alimentación utilizando la misma cantidad de eventos y la misma semilla.

| Indicador | Segunda ejecución |
|---|---:|
| Eventos procesados | 100 000 |
| Documentos nuevos | 0 |
| Documentos existentes | 100 000 |
| Documentos finales | 100 000 |

Se comprobó que la repetición de la alimentación no incrementó la cantidad de documentos.

## 22. Respaldo y restauración MongoDB

### 22.1. Respaldo

Se generó un respaldo comprimido de la colección `eventos_consulta` mediante `mongodump`.

El respaldo fue copiado desde el contenedor hacia una carpeta externa de Windows.

| Indicador | Resultado |
|---|---|
| Documentos respaldados | 100 000 |
| Tamaño | 1 638 059 bytes |
| Copia externa | Satisfactoria |
| Integridad SHA-256 | Coincidente |

SHA-256 del respaldo:

`33FCAC7DE535CDC48047EA58F40F34AB215D255BBA0F97F73B73D8BDA0946E5C`

### 22.2. Restauración

Se restauró la colección en una base independiente:

`cafeterias_int03_recovery`

Se utilizó `mongorestore` sin eliminar la colección original.

### 22.3. Conciliación posterior

| Indicador | Resultado |
|---|---:|
| Documentos originales | 100 000 |
| Documentos restaurados | 100 000 |
| Documentos fallidos | 0 |
| Índices coincidentes | 3 |
| Huellas de colección coincidentes | Sí |

Huella obtenida mediante dbHash:

`c3333673490c99bef69f3da1a6c24294`

La restauración fue satisfactoria dentro del alcance de la colección analítica evaluada.

## 23. Conciliación de referencias PostgreSQL

Se compararon ocho tablas compartidas entre N0, N1, N2 y N3.

| Tabla | Registros por nodo | Coincidencia inicial |
|---|---:|---|
| campus | 3 | Exacta |
| cafeteria | 3 | Exacta |
| categoria | 3 | Exacta |
| establecimiento | 3 | Exacta |
| producto | 3 | Exacta |
| rol | 3 | Exacta |
| menu | 3 | Diferencia temporal |
| usuario | 3 | Diferencia temporal |

Se identificaron diferencias en:

- `menu.actualizado_en`.
- `usuario.fecha_registro`.

Al excluir estas marcas temporales se obtuvieron huellas funcionales coincidentes en los cuatro nodos.

Por lo tanto, las ocho tablas presentaron equivalencia funcional dentro del conjunto de referencias evaluado.

Esta comprobación no representa una sincronización automática de todas las entidades.

## 24. Sincronización controlada de menú

Se implementó un script PowerShell que recupera los registros de menú desde N0 y los propaga hacia N1, N2 y N3 mediante:

`INSERT ... ON CONFLICT DO UPDATE`

La primera sincronización permitió obtener una huella coincidente en los cuatro nodos y N1-R.

Huella del menú sincronizado:

`dc47ddc0f9f9a79ecfd00f1a0e322e48`

### 24.1. Propagación experimental

Se modificó la disponibilidad de un producto sintético en N0.

| Etapa | N0 | N1 | N2 | N3 | N1-R |
|---|---|---|---|---|---|
| Inicial | true | true | true | true | true |
| Modificación propagada | false | false | false | false | false |
| Estado restaurado | true | true | true | true | true |

Se comprobó la propagación en las cinco instancias y la recuperación del estado original.

### 24.2. Integridad posterior

Después de la sincronización se repitió la reconstrucción global.

Se conservaron:

- Tres pedidos.
- Importe global de 401.00.
- Cero duplicados.
- Cero pedidos mal ubicados.
- Cero totales incorrectos.

### 24.3. Limitaciones

El mecanismo es manual y unidireccional.

Las transacciones se ejecutan independientemente en cada destino.

No existe atomicidad distribuida entre los tres nodos.

El procedimiento no sincroniza automáticamente usuarios, roles ni todas las entidades de referencia.

No se implementó resolución de conflictos por modificaciones concurrentes.

## 25. Consideraciones sobre el teorema CAP

La infraestructura experimental permite observar diferentes compromisos relacionados con consistencia, disponibilidad y tolerancia a particiones.

Durante la detención de N2:

- N1 y N3 conservaron disponibilidad independiente.
- Los pedidos de N2 no estuvieron disponibles durante la interrupción.
- La reconstrucción completa volvió a ser posible después de recuperar N2.

La replicación física asíncrona de N1 permite mantener una copia de sus datos en N1-R, aunque puede existir retraso de reproducción.

La sincronización manual de referencias admite intervalos durante los cuales los nodos pueden contener valores diferentes.

Los antecedentes DAT-17 y DAT-18 complementan el análisis de particiones de red y recuperación.

No se clasifica toda la arquitectura como un sistema exclusivamente CP o AP, debido a que las propiedades dependen de la operación, del mecanismo de replicación y del escenario de falla.

## 26. Consolidación de resultados

| Componente | Resultado observado |
|---|---|
| Bases PostgreSQL de integración | 4 |
| Réplicas físicas utilizadas | 1 |
| Fragmentos registrados | 6 |
| Tablas del modelo relacional inicial | 20 |
| Pedidos reconstruidos | 3 |
| Importe reconstruido | 401.00 |
| Rechazos de fragmentación | 5/5 |
| Verificaciones de autorización | 20/20 |
| Certificados de servidor | 5/5 |
| Instancias con TLS | 5/5 |
| Conexiones autenticadas representativas | 5/5 |
| Pruebas negativas de autenticación | 4/4 |
| Replicación WAL cifrada | Satisfactoria |
| Retraso WAL final observado | 0 bytes |
| Recuperación de N2 | Satisfactoria |
| Respaldos PostgreSQL generados | 5 |
| Tablas conciliadas tras restauración | 20/20 |
| Eventos MongoDB | 100 000 |
| Duplicados MongoDB | 0 |
| Índices MongoDB | 3 |
| Comparaciones analíticas | 3/3 |
| Gráficas generadas | 3 |
| Documentos MongoDB restaurados | 100 000 |
| Documentos fallidos | 0 |
| Tablas de referencia equivalentes | 8/8 |
| Propagación de disponibilidad | 5/5 |
| Reversión de disponibilidad | 5/5 |
| Scripts técnicos | 23 |

Durante la ejecución se utilizaron identificadores de prueba hasta P98.

Esta numeración incluye verificaciones manuales, diagnósticos, configuraciones, ejecuciones automatizadas y correcciones. No equivale a una suite de 98 pruebas automatizadas independientes.

## 27. Incidencias identificadas y correcciones

| Incidencia | Corrección o tratamiento |
|---|---|
| Autenticación inicial incorrecta en PostgreSQL | Uso de las credenciales locales correspondientes |
| Interpretación de comillas Linux desde PowerShell | Sustitución por comandos Docker directos |
| Colección MongoDB inexistente | Creación mediante el script existente de Python |
| Autenticación incorrecta en mongodump | Recuperación de las credenciales privadas configuradas |
| Scripts JavaScript ignorados por Git | Incorporación explícita mediante git add -f |
| Diferencias de huellas en referencias | Identificación de campos temporales |
| Generador sintético limitado a dos campus | Registro como dependencia pendiente de Python |

Las incidencias corregidas permitieron continuar las verificaciones sin eliminar las bases históricas.

## 28. Integración con Python y Flutter

### 28.1. Integración comprobada

Se comprobó la conexión directa entre Python y MongoDB mediante PyMongo.

También se verificó el procesamiento de los eventos mediante Pandas y Matplotlib.

Los antecedentes del componente Python acreditan conexiones con PostgreSQL local y el funcionamiento de diferentes endpoints de FastAPI.

### 28.2. Dependencias pendientes

El backend utiliza conexiones PostgreSQL diferenciadas por roles y funcionalidades.

Sin embargo, se identificó la necesidad de incorporar mecanismos adicionales para utilizar los nodos distribuidos.

Se requiere coordinación para:

1. Definir conexiones PostgreSQL hacia N0, N1, N2 y N3.
2. Incorporar enrutamiento de pedidos según campus.
3. Resolver consultas globales e historiales de usuarios.
4. Conciliar privilegios adicionales del backend.
5. Definir la sincronización de usuarios y asignaciones.
6. Resolver las operaciones relacionadas con pagos y cargos pendientes.
7. Definir la ubicación y tratamiento de foros.
8. Integrar la administración de productos con la sincronización de menús.
9. Incorporar Campus Sur al generador sintético.
10. Verificar los endpoints de FastAPI sobre la infraestructura distribuida.
11. Validar los flujos correspondientes desde Flutter.

No se modificaron los módulos funcionales del backend ni los archivos privados de configuración de Python durante INT-03.

La resolución de estas dependencias requiere trabajo coordinado entre las integrantes.

## 29. Limitaciones generales

- Infraestructura ejecutada en un único equipo mediante Docker.
- Una sola réplica física para N1.
- Ausencia de réplica individual para N0, N2 y N3.
- MongoDB standalone.
- Ausencia de failover automático.
- Ausencia de transacciones distribuidas.
- Sincronización manual limitada al menú.
- Cobertura analítica limitada a dos campus.
- Datos exclusivamente sintéticos.
- Ausencia de captura automática de eventos reales.
- Integración distribuida de FastAPI pendiente.
- Cifrado TLS de MongoDB no comprobado en INT-03.
- Cifrado integral en reposo de los volúmenes de integración no comprobado.
- Ausencia de pruebas exhaustivas de concurrencia.
- Ausencia de validación independiente por otra integrante.
- Ausencia de garantías generales de RPO y RTO.

Los resultados corresponden al alcance experimental documentado.

No constituyen una certificación de seguridad, disponibilidad o preparación para producción.

## 30. Estructura documental

| Recurso | Ubicación |
|---|---|
| Guía técnica | ../../database/integracion_int03/README.md |
| Scripts PostgreSQL | ../../database/integracion_int03/postgresql/ |
| Scripts MongoDB | ../../database/integracion_int03/mongodb/ |
| Scripts de pruebas | ../../database/integracion_int03/pruebas/ |
| Evidencias | evidencias_ingenieria/issue_204/ |
| Bitácora IA | ../bitacora_ia.md |
| Registro de decisiones | ../registro_decisiones.md |


## 31. Evidencias experimentales

Se organizaron 182 capturas PNG originales correspondientes a la implementación, configuración y verificación experimental de INT-03.
Las imágenes fueron clasificadas cronológicamente y renombradas mediante identificadores consecutivos del 001 al 182, conservando su contenido original.

### 31.1. Resultados de clasificación

| Indicador | Resultado |
|---|---:|
| Capturas originales recibidas | 182 |
| Capturas seleccionadas | 182 |
| Capturas renombradas | 182 |
| Duplicados exactos | 0 |
| Imágenes descartadas | 0 |

### 31.2. Distribución de evidencias

| Identificadores | Cantidad | Bloque experimental |
|---|---:|---|
| 001–032 | 32 | Inventario y diagnóstico inicial |
| 033–057 | 25 | Respaldos y restauración PostgreSQL |
| 058–081 | 24 | Instalación del modelo y replicación |
| 082–099 | 18 | Fragmentación, pedidos y reconstrucción |
| 100–116 | 17 | Roles, privilegios y autorización |
| 117–138 | 22 | Certificados y configuración TLS |
| 139–146 | 8 | Aislamiento HBA y autenticación SCRAM |
| 147–153 | 7 | Cifrado WAL, disponibilidad y recuperación |
| 154–162 | 9 | MongoDB, Python y alimentación analítica |
| 163–172 | 10 | Respaldo y restauración MongoDB |
| 173–182 | 10 | Conciliación y sincronización de referencias |
| **Total** | **182** | |

### 31.3. Ubicación

Las evidencias se encuentran disponibles en:

[Consultar las 182 evidencias experimentales de INT-03](evidencias_ingenieria/issue_204/).

### 31.4. Consideraciones

La numeración provisional utilizada durante la ejecución llegó hasta 204. Sin embargo, se recibieron 182 archivos originales, por lo que se estableció una numeración definitiva consecutiva.
La cantidad de capturas no equivale a la cantidad de pruebas realizadas, debido a que algunas imágenes documentan varias verificaciones.
Se conservaron los archivos originales sin modificar su contenido.
La revisión y clasificación de las imágenes no constituye una auditoría exhaustiva de secretos ni una validación independiente de la infraestructura.

## 32. Trazabilidad

| Elemento | Referencia |
|---|---|
| Issue | #204 |
| Actividad | INT-03 |
| Decisión | DEC-058 |
| Rama | `feature/int03-consolidacion-ingenieria` |
| Commit de infraestructura | `6f4eeb6` |
| Commit de seguridad y analítica | `6d7bae6` |
| Merge de actualización desde main | `01c9caf` |
| Commit documental | `607fee3` |
| Commit de evidencias y consolidación documental | `fab682c` |
| Scripts técnicos | 23 |
| Evidencias PNG | 182 |
| Identificadores de verificación | P01–P98 |
| Pull Request | [#212](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/212) |
| Comprobaciones de GitHub | 2/2 satisfactorias |
| Conflictos con main | Ninguno |
| Integración en main | Pendiente de merge |
| Revisión independiente | Pendiente |
| Integración distribuida con FastAPI | Pendiente de coordinación |
| Fecha de actualización | 04/12/2026 |

## 33. Conclusiones

INT-03 permitió consolidar experimentalmente las implementaciones PostgreSQL y MongoDB desarrolladas durante Ingeniería de Datos I.

Se instalaron cuatro bases de integración con el modelo relacional actualizado, se comprobó la distribución de pedidos por campus y se mantuvo la replicación física entre N1 y N1-R.

La infraestructura incorporó controles de autorización, autenticación SCRAM, cifrado TLS y protección de la comunicación WAL.

Se comprobaron escenarios de disponibilidad parcial, recuperación, respaldo y restauración, así como la equivalencia funcional de referencias y la propagación controlada de cambios de disponibilidad.

El componente MongoDB permitió almacenar, procesar, conciliar y recuperar 100 000 eventos sintéticos mediante Python, PyMongo, Pandas y Matplotlib.

Los resultados proporcionan una base técnica para continuar la integración del proyecto.

No obstante, permanece pendiente el enrutamiento distribuido de FastAPI, la sincronización integral de referencias y la validación de los flujos completos desde Flutter.

Por lo tanto, la consolidación experimental de infraestructura se considera satisfactoria dentro del alcance evaluado, mientras que la integración distribuida completa continúa pendiente de coordinación y validación conjunta.
