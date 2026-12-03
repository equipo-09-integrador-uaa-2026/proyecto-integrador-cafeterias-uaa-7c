# SEG-13 — ACL entre servicios y nodos

- **Issue:** #169.
- **Rúbrica:** SEG-13.
- **Decisión técnica:** DEC-050.
- **Rama:** `feature/seg13-acl-servicios-nodos`.
- **Commit de implementación:** `04abcd2`.
- **Pull Request:** [#172](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/172).
- **Estado de integración:** Integrado satisfactoriamente en main el 03/12/2026.
- **Commit de vinculación del PR:** `2241eea18af42e9e5b402a3f8a2e1eefb3ded576`.
- **Merge commit:** `62f8bfcc8efc1d23b99454d3db715ef75a168e72`.
- **GitHub Actions:** [Python CI #422 — Success](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47060767853).
- **Revisión independiente:** Pendiente.
- **Estado de la rúbrica:** Corregir, hasta completar la validación en la infraestructura definitiva.
- **PR de cierre documental:** [#187](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/187).

## Objetivo

Controlar los flujos entre clientes, API, bases de datos y administración mediante ACL de red, aplicando mínimo privilegio y una política de descarte por defecto. Evidencia principal: matriz de flujos permitidos y denegados.

## P01 — Diagnóstico

Se identificaron 16 contenedores (uno activo, réplica DAT-12 healthy), ocho redes Docker, 40 volúmenes, seis subredes Docker 172.17.0.0/16 a 172.22.0.0/16, nftables 1.0.9, SSH y Apache activos, servicio nftables inactivo y ningún namespace registrado. Se reutilizó el enfoque de SEG-11 (#160) y SEG-12 (#164, PR #168); no se modificaron sus archivos. tcpdump no estaba instalado y no fue necesario.

## P02 — Diseño

Se eligieron cinco subredes privadas independientes. Cada extremo tiene dirección .2/24 y gateway .1 en el router experimental. No existe conexión del router experimental al exterior.

| Namespace | Interfaz | IPv4 | Interfaz del router |
|---|---|---|---|
| seg13-cliente | s13-cli | 10.213.1.2/24 | s13-r-cli |
| seg13-admin | s13-adm | 10.213.2.2/24 | s13-r-adm |
| seg13-api | s13-api | 10.213.3.2/24 | s13-r-api |
| seg13-pg | s13-pg | 10.213.4.2/24 | s13-r-pg |
| seg13-mongo | s13-mon | 10.213.5.2/24 | s13-r-mon |

```mermaid
flowchart TD
 C[Cliente 10.213.1.2] --- R[Router seg13-router / nftables]
 A[Admin 10.213.2.2] --- R
 R --- F[API 10.213.3.2]
 R --- P[PostgreSQL 10.213.4.2]
 R --- M[MongoDB 10.213.5.2]
```

## P03 — Laboratorio

Se crearon seis namespaces, cinco pares veth, diez interfaces y cinco rutas predeterminadas. Se habilitó el reenvío IPv4 dentro del router. Se verificaron 22/22 respuestas ICMP sin pérdidas y siete conexiones TCP iniciales desde el cliente. Se iniciaron siete servicios HTTP sintéticos en los puertos de API (443, 22, 8080), PostgreSQL (5432, 22) y MongoDB (27017, 22). No se ejecutaron esos protocolos reales en el laboratorio: HTTP representa únicamente la conectividad TCP de sus puertos.

## P04 — Implementación

La configuración [seg13_acl.nft](configuraciones/seg13/seg13_acl.nft) define una cadena forward con política drop, descarte de estados inválidos, aceptación de tráfico establecido/relacionado, seis permisos específicos por interfaz, IP y puerto, seis bloqueos explícitos y descarte final con registro limitado. La configuración se aplicó exclusivamente en seg13-router.

INC-01: la validación y aplicación iniciales fallaron con `unexpected junk` por saltos CRLF. Se confirmó con `file` y `cat -A`, se corrigió con `sed -i 's/\r$//' "$ACL"` y se obtuvo código 0 tanto en validación como aplicación. Los contadores iniciales estaban en cero. No se modificó el ruleset visible del anfitrión.

## P05 — Matriz experimental

| ID | Origen | Destino | TCP | Esperado | Observado | Estado |
|---|---|---|---:|---|---|---|
| ACL-01 | Cliente | API | 443 | Permitido | Permitido | Satisfactorio |
| ACL-02 | API | PostgreSQL | 5432 | Permitido | Permitido | Satisfactorio |
| ACL-03 | API | MongoDB | 27017 | Permitido | Permitido | Satisfactorio |
| ACL-04 | Admin | API | 22 | Permitido | Permitido | Satisfactorio |
| ACL-05 | Admin | PostgreSQL | 22 | Permitido | Permitido | Satisfactorio |
| ACL-06 | Admin | MongoDB | 22 | Permitido | Permitido | Satisfactorio |
| ACL-07 | Cliente | PostgreSQL | 5432 | Denegado | Denegado | Satisfactorio |
| ACL-08 | Cliente | MongoDB | 27017 | Denegado | Denegado | Satisfactorio |
| ACL-09 | Cliente | API | 22 | Denegado | Denegado | Satisfactorio |
| ACL-10 | API | PostgreSQL | 22 | Denegado | Denegado | Satisfactorio |
| ACL-11 | PostgreSQL | MongoDB | 27017 | Denegado | Denegado | Satisfactorio |
| ACL-12 | MongoDB | PostgreSQL | 5432 | Denegado | Denegado | Satisfactorio |
| ACL-13 | Cliente | API | 8080 | Denegado | Denegado | Satisfactorio |

Las pruebas con `nc -z -w 2` resultaron 6/6 positivas y 7/7 negativas. Los siete servicios permanecieron escuchando. Tres solicitudes `curl` recibieron el contenido sintético y los registros de API, PostgreSQL y MongoDB muestran HTTP 200 desde los orígenes autorizados.

| Contador | Paquetes | Bytes |
|---|---:|---:|
| Conexiones nuevas autorizadas | 9 | 540 |
| Establecidas/relacionadas | 69 | 4563 |
| Total aceptado | 78 | 5103 |
| Bloqueos explícitos | 12 | 720 |
| Descarte final | 2 | 120 |
| Total descartado | 14 | 840 |

Se respaldó la configuración con contadores en [seg13_acl_aplicada.nft](configuraciones/seg13/seg13_acl_aplicada.nft). Es evidencia histórica, no una configuración limpia para iniciar otra prueba.

## P06 — Arquitectura definitiva

Se revisaron siete Compose y seis publicaciones declaradas en localhost: API 8001→8000, MongoDB 27018→27017 y PostgreSQL 5433–5436→5432. Flutter parametriza URL_API. Windows mostró PostgreSQL escuchando en 0.0.0.0 y :: en 5432, ApplicationWebServer en 8080 y wslrelay asociado a 22 en localhost. Escuchar en todas las interfaces no demuestra accesibilidad externa.

| Origen | Destino | Puerto | Propuesta |
|---|---|---:|---|
| Flutter | API | 443 | Permitir mediante HTTPS |
| API | PostgreSQL | 5432 | Permitir |
| API | MongoDB | 27017 | Permitir cuando corresponda |
| Réplica PostgreSQL | Primario | 5432 | Permitir según topología |
| Administrador autorizado | Servidores Linux | 22 | Permitir desde red administrativa |
| Cliente | Bases de datos y SSH | 5432, 27017, 22 | Denegar |
| Otros flujos nuevos | Servicios no autorizados | Cualquiera | Denegar por defecto |

Las ACL especifican qué flujos pueden pasar; nftables actúa como mecanismo de firewall para hacerlas cumplir. NAT cambia direcciones o puertos y no sustituye el control de acceso.

## P07 — Recuperación

Se eliminó la tabla experimental con código 0. Las siete conexiones anteriormente bloqueadas se recuperaron. Se detuvieron los siete servidores sintéticos, se verificó ausencia de procesos y puertos de escucha en los namespaces de servicio y se eliminaron seis namespaces. La conciliación mostró 16 contenedores, uno activo healthy, ocho redes y 40 volúmenes; interfaces lo y eth0, rutas y reenvío IPv4 sin cambios observados, SSH y Apache activos, nftables general inactivo y ningún namespace registrado. No se acredita integridad exhaustiva de los datos internos.

## P08 — Integridad y evidencias

| Configuración | Bytes | SHA-256 observado |
|---|---:|---|
| seg13_acl.nft | 2271 | `d933c5618c3655d0bdb5cfdf41a273085f328ce617e16a41d3f0c90ae41bdd3d` |
| seg13_acl_aplicada.nft | 1662 | `3a1e394f807f5ded2b8291df1897f98e7997fbb97bfb3dee6895ded35d7866d9` |

Se seleccionaron 60 de 61 capturas originales; se omitió una repetición de las reglas de reenvío de SEG-12. Los PNG se conservaron byte por byte.

| Nº | Evidencia |
|---:|---|
| 01 | [issue169_01_p01_inventario_docker.png](evidencias/issue_169/issue169_01_p01_inventario_docker.png) |
| 02 | [issue169_02_p01_estado_ubuntu.png](evidencias/issue_169/issue169_02_p01_estado_ubuntu.png) |
| 03 | [issue169_03_p01_configuraciones_subredes.png](evidencias/issue_169/issue169_03_p01_configuraciones_subredes.png) |
| 04 | [issue169_04_p01_herramientas_servicios.png](evidencias/issue_169/issue169_04_p01_herramientas_servicios.png) |
| 05 | [issue169_05_p02_reglas_seg11.png](evidencias/issue_169/issue169_05_p02_reglas_seg11.png) |
| 06 | [issue169_06_p02_validacion_temporal.png](evidencias/issue_169/issue169_06_p02_validacion_temporal.png) |
| 07 | [issue169_07_p02_reglas_seg12.png](evidencias/issue_169/issue169_07_p02_reglas_seg12.png) |
| 08 | [issue169_08_p03_namespaces.png](evidencias/issue_169/issue169_08_p03_namespaces.png) |
| 09 | [issue169_09_p03_interfaces_veth.png](evidencias/issue_169/issue169_09_p03_interfaces_veth.png) |
| 10 | [issue169_10_p03_asignacion_interfaces.png](evidencias/issue_169/issue169_10_p03_asignacion_interfaces.png) |
| 11 | [issue169_11_p03_direccionamiento.png](evidencias/issue_169/issue169_11_p03_direccionamiento.png) |
| 12 | [issue169_12_p03_rutas_reenvio.png](evidencias/issue_169/issue169_12_p03_rutas_reenvio.png) |
| 13 | [issue169_13_p03_ping_gateways.png](evidencias/issue_169/issue169_13_p03_ping_gateways.png) |
| 14 | [issue169_14_p03_ping_cliente.png](evidencias/issue_169/issue169_14_p03_ping_cliente.png) |
| 15 | [issue169_15_p03_ping_api_admin.png](evidencias/issue_169/issue169_15_p03_ping_api_admin.png) |
| 16 | [issue169_16_p03_aislamiento.png](evidencias/issue_169/issue169_16_p03_aislamiento.png) |
| 17 | [issue169_17_p03_contenido_sintetico.png](evidencias/issue_169/issue169_17_p03_contenido_sintetico.png) |
| 18 | [issue169_18_p03_inicio_api.png](evidencias/issue_169/issue169_18_p03_inicio_api.png) |
| 19 | [issue169_19_p03_inicio_pg.png](evidencias/issue_169/issue169_19_p03_inicio_pg.png) |
| 20 | [issue169_20_p03_servicios_complementarios.png](evidencias/issue_169/issue169_20_p03_servicios_complementarios.png) |
| 21 | [issue169_21_p03_puertos_escucha.png](evidencias/issue_169/issue169_21_p03_puertos_escucha.png) |
| 22 | [issue169_22_p03_linea_base_tcp.png](evidencias/issue_169/issue169_22_p03_linea_base_tcp.png) |
| 23 | [issue169_23_p04_archivo_vscode.png](evidencias/issue_169/issue169_23_p04_archivo_vscode.png) |
| 24 | [issue169_24_p04_hash_inicial_windows.png](evidencias/issue_169/issue169_24_p04_hash_inicial_windows.png) |
| 25 | [issue169_25_p04_hash_inicial_ubuntu.png](evidencias/issue_169/issue169_25_p04_hash_inicial_ubuntu.png) |
| 26 | [issue169_26_p04_inc01_error_validacion.png](evidencias/issue_169/issue169_26_p04_inc01_error_validacion.png) |
| 27 | [issue169_27_p04_inc01_error_aplicacion.png](evidencias/issue_169/issue169_27_p04_inc01_error_aplicacion.png) |
| 28 | [issue169_28_p04_inc01_diagnostico_crlf.png](evidencias/issue_169/issue169_28_p04_inc01_diagnostico_crlf.png) |
| 29 | [issue169_29_p04_inc01_conversion_lf.png](evidencias/issue_169/issue169_29_p04_inc01_conversion_lf.png) |
| 30 | [issue169_30_p04_inc01_validacion_correcta.png](evidencias/issue_169/issue169_30_p04_inc01_validacion_correcta.png) |
| 31 | [issue169_31_p04_inc01_aplicacion_correcta.png](evidencias/issue_169/issue169_31_p04_inc01_aplicacion_correcta.png) |
| 32 | [issue169_32_p04_reglas_contadores_iniciales.png](evidencias/issue_169/issue169_32_p04_reglas_contadores_iniciales.png) |
| 33 | [issue169_33_p04_conservacion_anfitrion.png](evidencias/issue_169/issue169_33_p04_conservacion_anfitrion.png) |
| 34 | [issue169_34_p04_hash_corregido_windows.png](evidencias/issue_169/issue169_34_p04_hash_corregido_windows.png) |
| 35 | [issue169_35_p05_servicios_activos.png](evidencias/issue_169/issue169_35_p05_servicios_activos.png) |
| 36 | [issue169_36_p05_pruebas_positivas.png](evidencias/issue_169/issue169_36_p05_pruebas_positivas.png) |
| 37 | [issue169_37_p05_transferencias_http.png](evidencias/issue_169/issue169_37_p05_transferencias_http.png) |
| 38 | [issue169_38_p05_registro_api.png](evidencias/issue_169/issue169_38_p05_registro_api.png) |
| 39 | [issue169_39_p05_registro_pg.png](evidencias/issue_169/issue169_39_p05_registro_pg.png) |
| 40 | [issue169_40_p05_pruebas_negativas.png](evidencias/issue_169/issue169_40_p05_pruebas_negativas.png) |
| 41 | [issue169_41_p05_contadores_finales.png](evidencias/issue_169/issue169_41_p05_contadores_finales.png) |
| 42 | [issue169_42_p05_respaldo_acl.png](evidencias/issue_169/issue169_42_p05_respaldo_acl.png) |
| 43 | [issue169_43_p06_inventario_compose.png](evidencias/issue_169/issue169_43_p06_inventario_compose.png) |
| 44 | [issue169_44_p06_publicaciones_docker.png](evidencias/issue_169/issue169_44_p06_publicaciones_docker.png) |
| 45 | [issue169_45_p06_url_flutter.png](evidencias/issue_169/issue169_45_p06_url_flutter.png) |
| 46 | [issue169_46_p06_puertos_windows.png](evidencias/issue_169/issue169_46_p06_puertos_windows.png) |
| 47 | [issue169_47_p06_registro_mongo.png](evidencias/issue_169/issue169_47_p06_registro_mongo.png) |
| 48 | [issue169_48_p06_puertos_redes_compose.png](evidencias/issue_169/issue169_48_p06_puertos_redes_compose.png) |
| 49 | [issue169_49_p06_procesos_windows.png](evidencias/issue_169/issue169_49_p06_procesos_windows.png) |
| 50 | [issue169_50_p07_eliminacion_acl.png](evidencias/issue_169/issue169_50_p07_eliminacion_acl.png) |
| 51 | [issue169_51_p07_conexiones_recuperadas.png](evidencias/issue_169/issue169_51_p07_conexiones_recuperadas.png) |
| 52 | [issue169_52_p07_detencion_api.png](evidencias/issue_169/issue169_52_p07_detencion_api.png) |
| 53 | [issue169_53_p07_detencion_pg.png](evidencias/issue_169/issue169_53_p07_detencion_pg.png) |
| 54 | [issue169_54_p07_procesos_restantes.png](evidencias/issue_169/issue169_54_p07_procesos_restantes.png) |
| 55 | [issue169_55_p07_detencion_complementarios.png](evidencias/issue_169/issue169_55_p07_detencion_complementarios.png) |
| 56 | [issue169_56_p07_ausencia_procesos.png](evidencias/issue_169/issue169_56_p07_ausencia_procesos.png) |
| 57 | [issue169_57_p07_eliminacion_namespaces.png](evidencias/issue_169/issue169_57_p07_eliminacion_namespaces.png) |
| 58 | [issue169_58_p07_estado_final_ubuntu.png](evidencias/issue_169/issue169_58_p07_estado_final_ubuntu.png) |
| 59 | [issue169_59_p07_conciliacion_docker.png](evidencias/issue_169/issue169_59_p07_conciliacion_docker.png) |
| 60 | [issue169_60_p08_integridad_configuraciones.png](evidencias/issue_169/issue169_60_p08_integridad_configuraciones.png) |

## Limitaciones

- Las pruebas se realizaron en una red IPv4 experimental aislada mediante Ubuntu WSL2.
- Los servicios utilizados fueron representaciones HTTP sintéticas sobre puertos TCP correspondientes a los componentes del proyecto.
- No se acredita el funcionamiento de los protocolos reales HTTPS, SSH, PostgreSQL y MongoDB bajo las ACL experimentales.
- No se comprobó la replicación PostgreSQL real mediante estas reglas.
- No se evaluó exhaustivamente el tráfico IPv6.
- No se verificó el filtrado del tráfico dirigido al propio router.
- La regla de seguimiento de conexiones establecidas y relacionadas no constituye una comprobación de revocación de sesiones previas.
- No se comprobó el registro persistente de todos los descartes.
- La matriz de comunicaciones definitiva constituye una propuesta y no una política desplegada.
- La revisión independiente por otra integrante permanece pendiente.
- No se acredita seguridad integral de producción.

## Verificación de integración en GitHub

| Elemento | Resultado |
|---|---|
| Issue | #169 |
| Pull Request | #172 |
| Decisión técnica | DEC-050 |
| Commit de implementación | `04abcd2f05d3f2f980aa066b068c48eeed6e316f` |
| Commit de vinculación del PR | `2241eea18af42e9e5b402a3f8a2e1eefb3ded576` |
| Merge commit | `62f8bfcc8efc1d23b99454d3db715ef75a168e72` |
| Fecha de integración | 03/12/2026 |
| Archivos relacionados con el PR | 65 |
| Evidencias PNG relacionadas | 60 |
| Configuraciones nftables | 2 |
| GitHub Actions | Python CI #422 |
| Resultado de CI | Success |
| Integración en main | Completada |
| Revisión independiente | Pendiente |

Ejecución de GitHub Actions: [Python CI #422](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47060767853).

## Actividades pendientes de integración definitiva

- Adaptar la matriz de ACL a las direcciones, interfaces, servicios y puertos definitivos del proyecto.
- Verificar las comunicaciones reales entre Flutter, FastAPI, PostgreSQL y MongoDB.
- Incorporar y comprobar los flujos autorizados de replicación PostgreSQL.
- Coordinar las ACL con las políticas de firewall, NAT y comunicaciones protegidas.
- Verificar los accesos administrativos autorizados.
- Evaluar la exposición efectiva de PostgreSQL nativo desde otros equipos.
- Obtener la revisión independiente correspondiente.

Estas actividades deberán conservar su trazabilidad durante la integración final de infraestructura y Seguridad.

## Conclusión

Se diseñaron, implementaron y verificaron satisfactoriamente listas de control de acceso mediante nftables dentro de un laboratorio de red aislado.

Las seis pruebas positivas y siete negativas coincidieron con los resultados esperados de la matriz de comunicaciones, obteniendo 13/13 pruebas principales satisfactorias.

Los contadores registraron 78 paquetes aceptados y 14 descartados. Asimismo, se recuperaron las siete comunicaciones previamente bloqueadas y se conservaron los recursos originales evaluados.

La implementación experimental, las configuraciones, la documentación técnica y las 60 evidencias se incorporaron mediante el PR #172, integrado satisfactoriamente en main, con GitHub Actions aprobado.

El alcance experimental de SEG-13 se considera completado. La aplicación y validación de las ACL en la infraestructura definitiva permanece pendiente.

**Estado de la rúbrica SEG-13:** Corregir.

La conclusión experimental no constituye una declaración de cumplimiento integral de Seguridad sobre la infraestructura definitiva.