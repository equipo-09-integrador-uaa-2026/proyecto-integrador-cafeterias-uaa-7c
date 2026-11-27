
# DAT-22 — Política de copia, ubicación y conservación de respaldos

**Proyecto:** Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #82  
**Fecha:** 27/11/2026  
**Decisión relacionada:** DEC-023

## 1. Objetivo

Definir una política de respaldos para las bases de datos PostgreSQL y MongoDB del proyecto Cafeterías UAA, estableciendo el tipo de copia, frecuencia, ubicación, conservación y medidas de seguridad necesarias para proteger la información ante fallas, pérdidas de datos y modificaciones accidentales.

## 2. Contexto del proyecto

El proyecto Cafeterías UAA utiliza PostgreSQL como motor de almacenamiento relacional y MongoDB como motor complementario para el procesamiento y almacenamiento de información analítica.

Las actividades anteriores de Ingeniería de Datos contemplan:

- Fragmentación horizontal por campus.
- Replicación física asíncrona PostgreSQL.
- Persistencia mediante volúmenes Docker.
- Monitoreo de nodos y conexiones.
- Recuperación y resincronización de nodos.

Aunque estas estrategias contribuyen a la disponibilidad y persistencia de la información, no sustituyen los respaldos independientes.

Por ejemplo, una eliminación accidental realizada en el nodo primario puede propagarse hacia una réplica. Un respaldo independiente permite conservar información correspondiente a un estado anterior.

## 3. Comparación de tipos de respaldo

### 3.1. Según la cantidad de información

| Tipo | Descripción | Ventajas | Desventajas |
|---|---|---|---|
| Completo | Copia de toda la información seleccionada. | Administración y recuperación más sencillas. | Mayor consumo de almacenamiento. |
| Incremental | Copia de los cambios desde el último respaldo. | Menor consumo de almacenamiento. | Recuperación más compleja. |
| Diferencial | Copia de los cambios desde el último respaldo completo. | Menor complejidad de recuperación que el incremental. | Su tamaño aumenta hasta el siguiente respaldo completo. |

### 3.2. Según el mecanismo de copia

| Tipo | Descripción |
|---|---|
| Lógico | Exporta estructuras, registros y otros objetos mediante herramientas del motor. |
| Físico | Copia los archivos físicos de almacenamiento utilizando mecanismos compatibles con el motor. |

### 3.3. Estrategia seleccionada

Se seleccionan respaldos lógicos completos para ambos motores.

Esta decisión se justifica por:

- El alcance universitario del proyecto.
- El volumen actual de información.
- La facilidad de administración de las copias.
- La posibilidad de restaurar información en una instancia compatible.
- La disponibilidad de herramientas propias de PostgreSQL y MongoDB.
- La menor complejidad frente a estrategias incrementales o físicas.

La política podrá modificarse cuando aumente el volumen de información o cambien las necesidades de recuperación.

## 4. Recursos que requieren respaldo

### 4.1. PostgreSQL

Se considerarán los siguientes componentes de la arquitectura distribuida:

| Nodo lógico | Información |
|---|---|
| N0 | Datos de referencia y coordinación central, según la implementación disponible. |
| N1 | Fragmento correspondiente a Campus Central. |
| N2 | Fragmento correspondiente a Posta Zootécnica. |
| N3 | Fragmento correspondiente a Campus Sur. |
| Réplicas | Copias de los conjuntos de datos replicados. |

Los respaldos deberán incluir, según corresponda:

- Estructuras de tablas.
- Registros.
- Índices.
- Restricciones.
- Secuencias.
- Vistas y funciones.
- Roles y privilegios necesarios para la recuperación.

Los laboratorios de fragmentación y replicación existentes se consideran antecedentes de la arquitectura propuesta, sin asumir que actualmente constituyen un único clúster integrado.

### 4.2. MongoDB

Se considerará la base de datos analítica del proyecto:

`cafeterias_uaa_analitica`

Los respaldos deberán incluir:

- Colecciones.
- Documentos.
- Definiciones de índices.
- Metadatos necesarios.
- Usuarios y roles requeridos para la recuperación, mediante exportación autorizada o procedimientos documentados de reconstrucción.

También deberán conservarse las configuraciones necesarias para reconstruir el servicio.

Las credenciales privadas se almacenarán mediante mecanismos seguros independientes del repositorio Git.

## 5. Herramientas seleccionadas

### 5.1. PostgreSQL

Se utilizará `pg_dump` para generar respaldos lógicos completos de las bases de datos.

Se propone el formato personalizado (`--format=custom`), debido a que permite administrar y restaurar el contenido mediante `pg_restore`.

Para los roles y otros objetos globales se utilizará:

`pg_dumpall --globals-only`

Los archivos de objetos globales deberán protegerse especialmente, debido a que pueden contener información sensible relacionada con la autenticación.

### 5.2. MongoDB

Se utilizará `mongodump`, herramienta que permite generar respaldos lógicos de los documentos, colecciones y metadatos correspondientes.

Se propone utilizar archivos de respaldo comprimidos mediante las opciones `--archive` y `--gzip`.

Para una recuperación posterior se utilizará `mongorestore`.

La disponibilidad y compatibilidad de las herramientas deberán verificarse antes de implementar los procedimientos de respaldo.

## 6. Frecuencia de los respaldos

| Tipo de copia | Frecuencia |
|---|---|
| Completa diaria | Una vez al día. |
| Semanal | Selección de una copia diaria al finalizar cada semana. |
| Mensual | Selección de una copia diaria al finalizar cada mes. |
| Extraordinaria | Antes de modificaciones importantes. |

Se propone realizar los respaldos durante periodos de menor actividad.

Los respaldos extraordinarios se deberán generar antes de actividades como:

- Modificaciones de estructuras.
- Migraciones de bases de datos.
- Actualizaciones importantes.
- Cambios de configuración.
- Operaciones que puedan comprometer la información.

Para mantener la consistencia entre fragmentos PostgreSQL y entre colecciones MongoDB, se deberá establecer una ventana coordinada de respaldo con las escrituras suspendidas cuando corresponda.

La ejecución individual de respaldos en diferentes nodos no garantiza por sí sola la consistencia global de la información.

## 7. Ubicación de los respaldos

Se selecciona la estrategia 3-2-1 como objetivo de almacenamiento.

Esta estrategia consiste en:

- Mantener tres copias de la información, incluyendo la original.
- Utilizar al menos dos tipos de medios de almacenamiento.
- Mantener una copia fuera del sitio principal.

### 7.1. Información original

La información original permanecerá en los recursos de almacenamiento utilizados por PostgreSQL y MongoDB.

### 7.2. Ubicación principal

Se propone utilizar un directorio dedicado fuera del repositorio Git y de los volúmenes originales de las bases de datos.

Ejemplo de ubicación local en Windows:

`C:\Respaldos_Cafeterias_UAA\`

### 7.3. Ubicación secundaria

Se propone utilizar un medio de almacenamiento externo protegido, ubicado fuera del sitio principal.

Podrá utilizarse:

- Almacenamiento externo cifrado.
- Almacenamiento remoto con acceso restringido.
- Un medio independiente conservado en otra ubicación física.

La ubicación secundaria deberá reducir el riesgo de perder simultáneamente los datos originales y el respaldo principal.

La creación de estos directorios, contratación de servicios y transferencia efectiva de respaldos no forman parte del alcance inmediato de DAT-22.

### 7.4. Organización propuesta

    Respaldos_Cafeterias_UAA/
    ├── postgresql/
    │   ├── n0/
    │   ├── n1/
    │   ├── n2/
    │   ├── n3/
    │   └── globales/
    ├── mongodb/
    │   └── analitica/
    └── manifiestos/

La carpeta de manifiestos permitirá registrar información relacionada con la generación, identificación e integridad de los respaldos.

## 8. Política de conservación

Se establecen los siguientes periodos:

| Categoría | Periodo de conservación |
|---|---|
| Diaria | Últimos 7 días. |
| Semanal | Últimas 4 semanas. |
| Mensual | Últimos 3 meses. |
| Extraordinaria | Hasta verificar el cambio correspondiente y disponer de un respaldo posterior válido. |

Una misma copia podrá pertenecer a más de una categoría.

Por ejemplo, el respaldo diario correspondiente al último día del mes podrá conservarse también como respaldo mensual.

Las copias vencidas podrán eliminarse siempre que:

- Existan respaldos posteriores válidos.
- No sean necesarias para una recuperación pendiente.
- No pertenezcan a otra categoría de conservación vigente.
- Su eliminación esté autorizada y registrada.

Esta política busca mantener un equilibrio entre disponibilidad histórica y consumo de almacenamiento.

## 9. Convenciones de nombres

Se propone la siguiente estructura:

`motor_nodo_base_YYYYMMDD_HHMMSS.extension`

Las fechas y horas deberán registrarse utilizando una referencia temporal consistente, preferentemente UTC.

Ejemplos de nombres PostgreSQL:

- `postgresql_n0_referencias_20261127_080000.dump`
- `postgresql_n1_central_20261127_080000.dump`
- `postgresql_n2_posta_20261127_080000.dump`
- `postgresql_n3_sur_20261127_080000.dump`
- `postgresql_n1_globales_20261127_080000.sql`

Ejemplo de nombre MongoDB:

- `mongodb_analitica_cafeterias_uaa_analitica_20261127_080000.archive.gz`

Los nombres anteriores son ejemplos de la convención propuesta y no representan archivos generados durante DAT-22.

## 10. Medidas de seguridad

Los respaldos deberán protegerse mediante:

- Acceso restringido a usuarios autorizados.
- Cifrado de archivos que contengan información sensible.
- Transferencia mediante canales seguros.
- Separación de los datos originales.
- Protección de las credenciales de acceso.
- Exclusión de archivos privados del repositorio Git.
- Registro de las actividades de respaldo y recuperación.
- Eliminación controlada de copias vencidas.

Los respaldos pueden contener información de usuarios, pedidos y otros datos relacionados con el funcionamiento del sistema.

Por ello, no deberán almacenarse en repositorios públicos ni compartirse sin autorización.

En GitHub solamente se versionarán los procedimientos, documentación, configuraciones sin secretos y evidencias que no expongan información privada.

## 11. Verificación de integridad

Cada respaldo deberá verificarse mediante:

1. Comprobación del resultado de ejecución de la herramienta.
2. Confirmación de la existencia del archivo generado.
3. Registro del tamaño del archivo.
4. Generación de un checksum SHA-256.
5. Registro del checksum en un manifiesto protegido.
6. Comparación del checksum después de transferir o recuperar el archivo.
7. Pruebas de restauración periódicas.

El manifiesto deberá incluir:

| Campo | Descripción |
|---|---|
| Fecha y hora | Momento de generación. |
| Motor | PostgreSQL o MongoDB. |
| Nodo | Origen del respaldo. |
| Base de datos | Información respaldada. |
| Archivo | Nombre del respaldo. |
| Tamaño | Espacio ocupado. |
| SHA-256 | Identificador de integridad. |
| Resultado | Estado de generación. |
| Conservación | Categoría y vigencia de la copia. |

El checksum permite detectar modificaciones o daños en un archivo, pero no demuestra por sí solo que la información pueda restaurarse correctamente.

## 12. Objetivos de recuperación

### 12.1. RPO — Recovery Point Objective

Define la pérdida máxima de información tolerable, medida en tiempo.

Para el proyecto se propone un RPO de 24 horas.

Este objetivo se relaciona con la generación diaria de respaldos exitosos y disponibles.

### 12.2. RTO — Recovery Time Objective

Define el tiempo máximo objetivo para recuperar el servicio después de una interrupción.

Para el proyecto se propone un RTO de 2 horas.

El tiempo real dependerá del volumen de información, infraestructura disponible y procedimientos de recuperación.

### 12.3. Consideraciones

Los valores establecidos constituyen objetivos de diseño.

No se garantiza su cumplimiento hasta implementar los respaldos y realizar pruebas de recuperación.

## 13. Consideraciones de fragmentación y replicación

### 13.1. Fragmentación

Cada fragmento deberá contar con un respaldo válido de su información.

La recuperación completa del sistema distribuido requerirá disponer de las copias de todos los conjuntos de datos necesarios.

Los respaldos deberán identificarse por nodo, campus, base de datos y fecha de generación.

### 13.2. Replicación

No será necesario generar respaldos redundantes de todas las réplicas si existe una copia válida y consistente de cada conjunto de datos.

Se propone seleccionar el nodo primario como fuente habitual del respaldo.

La utilización de una réplica como fuente alternativa deberá considerar su estado, retraso de replicación y disponibilidad.

La replicación contribuye a la disponibilidad, mientras que los respaldos permiten recuperar estados anteriores de la información.

Ambos mecanismos son complementarios.

## 14. Resumen de la política seleccionada

| Característica | Política |
|---|---|
| Tipo de respaldo | Lógico completo |
| PostgreSQL | pg_dump y pg_dumpall --globals-only |
| MongoDB | mongodump |
| Frecuencia | Diaria y extraordinaria antes de cambios importantes |
| Ubicación principal | Directorio dedicado fuera del repositorio |
| Ubicación secundaria | Almacenamiento externo protegido |
| Estrategia | 3-2-1 como objetivo |
| Conservación diaria | 7 días |
| Conservación semanal | 4 semanas |
| Conservación mensual | 3 meses |
| Integridad | SHA-256 y verificación de ejecución |
| Seguridad | Cifrado y acceso restringido |
| RPO objetivo | 24 horas |
| RTO objetivo | 2 horas |

## 15. Validaciones documentales

| Validación | Resultado | Justificación |
|---|---|---|
| V01 — Cobertura | Cumple documentalmente | Se consideran PostgreSQL, MongoDB, fragmentos, réplicas y objetos necesarios. |
| V02 — Consistencia | Cumple documentalmente | Se establecen frecuencia, ubicaciones, conservación y objetivos de recuperación. |
| V03 — Seguridad e integridad | Cumple documentalmente | Se establecen medidas de cifrado, acceso restringido, integridad y protección de credenciales. |

Estas validaciones corresponden a la revisión del diseño de la política.

No representan pruebas experimentales de generación o restauración de respaldos.

## 16. Limitaciones

DAT-22 se limita a la selección, justificación y documentación de la política de respaldos.

No incluye:

- Generación efectiva de respaldos.
- Automatización de copias.
- Programación de tareas periódicas.
- Implementación de almacenamiento externo.
- Pruebas de restauración.
- Recuperación a un punto en el tiempo (PITR).
- Medición experimental del RPO y RTO.
- Comprobación de la capacidad de almacenamiento necesaria.

Estas actividades deberán considerarse durante la implementación posterior de los procedimientos de respaldo y recuperación.

## 17. Referencias

### Documentación oficial

- PostgreSQL — Backup and Restore:
  https://www.postgresql.org/docs/18/backup.html

- PostgreSQL — pg_dump:
  https://www.postgresql.org/docs/18/app-pgdump.html

- PostgreSQL — pg_dumpall:
  https://www.postgresql.org/docs/18/app-pg-dumpall.html

- PostgreSQL — pg_restore:
  https://www.postgresql.org/docs/18/app-pgrestore.html

- MongoDB — mongodump:
  https://www.mongodb.com/docs/database-tools/mongodump/

- MongoDB — mongorestore:
  https://www.mongodb.com/docs/database-tools/mongorestore/

### Referencias internas

- DAT-13: arquitectura distribuida.
- DAT-11 y DAT-32: fragmentación horizontal.
- DAT-15: replicación física.
- DAT-18: recuperación y resincronización.
- DAT-19: monitoreo de nodos.
- DAT-20: usuarios y sesiones durante cargas.
- Issue #67: procesamiento analítico y MongoDB.

## 18. Conclusión

Se definió una política de respaldos lógicos completos para PostgreSQL y MongoDB, considerando la arquitectura distribuida del proyecto Cafeterías UAA.

La política establece el tipo de copia, frecuencia, ubicación, conservación, medidas de seguridad y mecanismos de verificación de integridad.

Asimismo, distingue la función de los respaldos frente a la replicación y establece objetivos de recuperación acordes con el alcance actual del proyecto.

La implementación y validación experimental de los procedimientos permitirán comprobar posteriormente la efectividad de la política seleccionada.

## 19. Trazabilidad

- Issue: #82 — DAT-22.
- Rama: `docs/dat22-politica-respaldos`.
- Decisión relacionada: DEC-023.
- Commit de documentación: `bce0a74`.
- Pull Request: #83.
- Validaciones documentales: 3 de 3 satisfactorias.
- Bitácora IA: `docs/bitacora_ia.md`.
- Registro de decisiones: `docs/registro_decisiones.md`.