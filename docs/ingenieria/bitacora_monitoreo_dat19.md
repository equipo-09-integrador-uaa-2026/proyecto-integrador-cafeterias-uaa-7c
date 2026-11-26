
# Bitácora de ejecución — DAT-19

**Proyecto:** Cafeterías UAA  
**Materia:** Ingeniería de Datos I  
**Entrega:** Segunda  
**Rúbrica:** DAT-19  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr)  
**Issue:** #72  
**Fecha:** 26/11/2026 (UTC-06:00)

## 1. Registro de ejecución

Los horarios corresponden a las ejecuciones registradas en PowerShell y los reportes generados. Los intervalos son aproximados y no representan mediciones exactas de duración.

| Hora aproximada | Actividad | Resultado |
|---|---|---|
| Sin hora registrada | Creación de rama desde main actualizado | feature/dat19-monitoreo-salud-postgresql. |
| Sin hora registrada | Revisión de recursos Docker | 11 contenedores PostgreSQL identificados, cinco activos y seis detenidos. |
| Sin hora registrada | Selección de nodos | Primario y réplica DAT-17, nodo detenido DAT-16. |
| Sin hora registrada | Creación de estructura y JSON | Tres nodos configurados. |
| Antes de 01:11 | Consultas de estado y roles | Roles primario y réplica identificados correctamente. |
| Antes de 01:11 | Consultas de procesos y conectividad | Nueve procesos internos en primario, siete en réplica y conectividad bidireccional. |
| 01:11 aprox. | Consultas WAL | Posiciones iniciales 0/3036870 y retraso total de cero bytes. |
| Antes de 01:27 | Primera ejecución del monitor | Error de inicialización de la ruta JSON. |
| 01:27 | Ejecución después de la corrección | Dos nodos saludables y uno no disponible. |
| 01:29 | Exportación inicial | Archivos CSV y JSON generados. |
| 01:47 | Primera verificación automatizada | 33 aprobadas y cero fallidas. |
| Antes de 01:50 | Registro de datos iniciales | Tres registros y huellas iguales en ambos nodos. |
| 01:50 | Verificación inicial formal | 33 aprobadas, cero fallidas, código 0. |
| 01:59 | Monitoreo durante interrupción de red | Primario y réplica degradados. |
| 02:00 | Verificación de interrupción de red | 29 aprobadas, cero fallidas, código 0. |
| 02:01 | Exportación durante interrupción de red | CSV y JSON generados. |
| 02:05 | Verificación de recuperación de red | 33 aprobadas, cero fallidas, código 0. |
| 02:06 | Monitoreo con réplica detenida | Primario degradado y réplica no disponible. |
| 02:07 | Verificación de réplica detenida | 22 aprobadas, cero fallidas, código 0. |
| 02:08 | Exportación con réplica detenida | CSV y JSON generados. |
| 02:09 aprox. | Reinicio de réplica | Contenedor iniciado. |
| 02:12 | Verificación de recuperación | 33 aprobadas, cero fallidas, código 0. |
| 02:13 | Prueba de contenedor inexistente | Clasificación NO CONFIGURADO. |
| 02:15 | Exportación de contenedor inexistente | CSV y JSON generados. |
| Entre 02:15 y 02:17 | Comparación final de datos | Tres registros y huellas originales conservadas. |
| 02:17 | Verificación final | 33 aprobadas, cero fallidas, código 0. |
| 02:17 | Exportación final | CSV y JSON generados. |

## 2. Incidencias registradas

### INC-01 — Error de inicialización del archivo JSON

**Archivo:** `scripts/monitorear_nodos.ps1`.

**Error observado:**

    Join-Path : Cannot bind argument to parameter 'Path' because it is an empty string.

**Código del error:**

    ParameterArgumentValidationErrorEmptyStringNotAllowed

**Causa identificada:**

La variable `$PSScriptRoot` estaba vacía durante la evaluación del valor predeterminado del parámetro `Configuracion`.

**Solución aplicada:**

Se estableció un valor inicial vacío para el parámetro y se trasladó la construcción de la ruta al cuerpo del script.

**Resultado:**

La ejecución posterior a la corrección finalizó correctamente y permitió consultar los tres nodos.

**Estado:** Resuelta.

### OBS-01 — Diferencia WAL negativa después del reinicio

**Nodo:** DAT17-N1R.

**Valores observados:**

    recibido                   : 0/3000000
    aplicado                   : 0/3037968
    pendiente_aplicacion_bytes : -227688

**Observación:**

La diferencia negativa corresponde a una comparación entre posiciones WAL observadas después del reinicio y no representa un retraso real de aplicación.

La replicación permaneció en streaming y el primario reportó un retraso total de cero bytes.

**Tratamiento:**

Se conservaron los valores originales en los reportes y se documentó la limitación.

**Estado:** Observación documentada; métrica local pendiente de refinamiento.

## 3. Resultados por escenario

| Escenario | Primario DAT-17 | Réplica DAT-17 | DAT16-N1 |
|---|---|---|---|
| Normal inicial | SALUDABLE | SALUDABLE | NO DISPONIBLE |
| Red interrumpida | DEGRADADO | DEGRADADO | NO DISPONIBLE |
| Red recuperada | SALUDABLE | SALUDABLE | NO DISPONIBLE |
| Réplica detenida | DEGRADADO | NO DISPONIBLE | NO DISPONIBLE |
| Réplica recuperada | SALUDABLE | SALUDABLE | NO DISPONIBLE |
| Estado final | SALUDABLE | SALUDABLE | NO DISPONIBLE |

Adicionalmente, el nodo ficticio DAT19-INEXISTENTE fue clasificado correctamente como NO CONFIGURADO.

## 4. Verificaciones automatizadas

| Hora | Escenario | Aprobadas | Fallidas | Código de salida |
|---|---|---:|---:|---:|
| 01:47 | Normal preliminar | 33 | 0 | No registrado |
| 01:50 | Normal inicial | 33 | 0 | 0 |
| 02:00 | RedInterrumpida | 29 | 0 | 0 |
| 02:05 | Normal después de reconexión | 33 | 0 | 0 |
| 02:07 | ReplicaDetenida | 22 | 0 | 0 |
| 02:12 | Normal después de reinicio | 33 | 0 | 0 |
| 02:17 | Normal final | 33 | 0 | 0 |

## 5. Conservación de datos

Se consultó la tabla `prueba_particion_dat17` antes y después de las simulaciones.

| ID | Descripción |
|---:|---|
| 1 | Registro inicial A |
| 2 | Registro inicial B |
| 3 | Registro C durante la particion |

Los registros permanecieron iguales en ambos nodos.

Huella inicial y final:

    e543395ab38b9b9dba7602c3bfbe0836

No se realizaron inserciones, actualizaciones ni eliminaciones durante las pruebas de DAT-19.

## 6. Reportes generados

| Escenario | Archivo | Tamaño en bytes |
|---|---|---:|
| Normal inicial | monitoreo_20261126_012922_814.csv | 726 |
| Normal inicial | monitoreo_20261126_012922_814.json | 15691 |
| Red interrumpida | monitoreo_20261126_020117_113.csv | 978 |
| Red interrumpida | monitoreo_20261126_020117_113.json | 13469 |
| Réplica detenida | monitoreo_20261126_020839_528.csv | 871 |
| Réplica detenida | monitoreo_20261126_020839_528.json | 9031 |
| Contenedor inexistente | monitoreo_20261126_021506_842.csv | 895 |
| Contenedor inexistente | monitoreo_20261126_021506_842.json | 16771 |
| Estado final | monitoreo_20261126_021743_149.csv | 726 |
| Estado final | monitoreo_20261126_021743_149.json | 15692 |

Ruta prevista de conservación:

    docs/ingenieria/evidencias_ingenieria/issue_72/reportes/

Las capturas correspondientes se organizan dentro de la carpeta del Issue #72.

## 7. Estado final del laboratorio

- Primario DAT-17 activo y saludable.
- Réplica DAT-17 activa y saludable.
- Conectividad bidireccional recuperada.
- Replicación física asíncrona en streaming.
- Roles primario y réplica conservados.
- Línea de tiempo observada: 1.
- Retraso total observado desde el primario: cero bytes.
- Tres registros originales conservados en ambos nodos.
- Nodo DAT16-N1 permanece detenido.
- Verificación final: 33 aprobadas y cero fallidas.
- Código de salida final: 0.

No se realizaron promociones de réplicas ni se eliminaron contenedores, redes o volúmenes.

## 8. Trazabilidad

- Rama: `feature/dat19-monitoreo-salud-postgresql`.
- Issue: #72.
- Bitácora de IA: `docs/bitacora_ia.md`.
- Registro de decisiones: `docs/registro_decisiones.md`.
- Decisión relacionada: DEC-021.
- Commit de implementación: `936b668`.
- Commit de evidencias y trazabilidad: `67a408c`.
- Pull Request: #73, fusionado a main.
- Commit de integración: `04d81aa`.
- Fecha de integración: 26/11/2026.
- Archivos integrados: 37.
- Evidencias: 19 capturas PNG, 5 reportes CSV y 5 reportes JSON.
- Estado de integración: verificado correctamente en GitHub y en la rama main local.

## 9. Referencias

- [Guía de ejecución](../../database/postgresql/monitoreo_dat19/README.md)
- [Documento técnico](monitoreo_salud_nodos_dat19.md)
- [Evidencias](evidencias_ingenieria/issue_72/)
- [Issue #72](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/issues/72)

## 10. Conclusión

Las pruebas permitieron comprobar el funcionamiento del mecanismo de monitoreo de estado, procesos y conectividad de PostgreSQL.

Se identificaron correctamente los estados normales y las fallas simuladas. El laboratorio recuperó sus condiciones operativas iniciales y los datos originales se conservaron.

Se documentó el error corregido durante la implementación y la limitación observada en la métrica local de retraso WAL después del reinicio.
