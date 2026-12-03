# SEG-31 — Verificación de cifrado en tránsito y reposo de bases de datos

## 1. Información general

| Campo | Descripción |
|---|---|
| Proyecto | Sistema multiplataforma de cafeterías universitarias de la UAA |
| Materia | Seguridad en Sistemas de Cómputo |
| Requisito | SEG-31 |
| Actividad | Verificar cifrado en tránsito y reposo de las bases de datos |
| Evidencia requerida | Checklist de conexiones y almacenamiento |
| Responsable | Valeria Bernal Salcedo |
| Antecedentes de Ingeniería de Datos | Vanessa Carolina Torres Rojas |
| Fecha | 03/12/2026 |
| Issue | #181 |
| Rama | feature/seg16-seg31-seguridad-bd |
| Decisión | DEC-056 |

## 2. Objetivo

Verificar los mecanismos de protección de las conexiones y almacenamiento de las bases de datos del proyecto, complementando las actividades de Ingeniería de Datos con una implementación TLS aplicada a las nueve conexiones PostgreSQL del backend FastAPI.

Se busca proteger la confidencialidad e integridad de las comunicaciones y verificar la identidad del servidor de base de datos.

## 3. Antecedentes

| Requisito | Control | Referencia |
|---|---|---|
| DAT-24 | Roles y privilegios mínimos | Issue #97, PR #98 |
| DAT-25 | TLS PostgreSQL y replicación cifrada | Issue #99, PR #102 |
| DAT-26 | Cifrado en reposo mediante LUKS2 | Issue #103, PR #104 |
| DAT-27 | Enmascaramiento y vistas protegidas | Issue #106, PR #109 |
| SEG-08 | HTTPS entre clientes y API | Issue #20 |
| SEG-19 | Hash de contraseñas mediante Argon2id | Issue #162 |
| SEG-20 | Cifrado simétrico aplicado | Issue #162 |
| SEG-21 | Firma digital | Issue #162 |
| SEG-22 | Gestión de secretos | Issue #162 |
| SEG-30 | Auditoría de contenedores | Issue #55, PR #142 |

DAT-25 acredita conexiones cifradas de clientes y replicación física entre N1 y N1-R del laboratorio distribuido DAT-17.

La implementación de SEG-31 complementa dicho trabajo sin modificar sus certificados, nodos o configuraciones.

## 4. Entorno evaluado

| Componente | Configuración |
|---|---|
| Sistema anfitrión | Windows |
| PostgreSQL | 18.7 |
| Servicio | postgresql-x64-18 |
| Base de datos | cafeterias_uaa_dev |
| Puerto | 5432 |
| Backend | FastAPI en Docker Desktop |
| Contenedor | cafeterias-python-api-1 |
| Host desde Docker | host.docker.internal |
| Cuentas técnicas | 9 |
| Autenticación PostgreSQL | SCRAM-SHA-256 |
| Almacenamiento principal PostgreSQL | Unidad C: |

## 5. Diagnóstico inicial

| Control | Resultado inicial |
|---|---|
| SSL PostgreSQL | Deshabilitado |
| Versión mínima configurada | TLS 1.2 |
| Conexiones PostgreSQL exitosas | 9 |
| Identidades correctas | 9 |
| Conexiones cifradas | 0 |
| Conexiones sin TLS | 9 |
| sslmode explícito | No configurado |
| Reglas HBA | 6 reglas sin errores |
| Autenticación HBA | SCRAM-SHA-256 |

SCRAM-SHA-256 protege el intercambio de autenticación, pero no cifra por sí mismo todas las comunicaciones con la base de datos.

Se identificó la necesidad de habilitar TLS y validar la identidad del servidor.

## 6. Implementación

### 6.1. Respaldo

Se preparó un procedimiento de respaldo de:

- postgresql.conf.
- postgresql.auto.conf.
- pg_hba.conf.

Los respaldos se conservan localmente y no forman parte del repositorio.

### 6.2. Certificados

Se utilizó el script:

`backend/scripts/generar_certificados_seg31.py`

El procedimiento genera una autoridad certificadora local y un certificado de servidor mediante cryptography.

Características de la configuración adoptada:

| Característica | Valor |
|---|---|
| Algoritmo | RSA |
| Longitud de claves | 3072 bits |
| Firma | SHA-256 |
| Vigencia de CA | 365 días |
| Vigencia del certificado de servidor | 90 días |
| Identidad principal | host.docker.internal |
| SAN DNS | host.docker.internal y localhost |
| SAN IP | 127.0.0.1 y ::1 |

La llave privada del servidor permanece en el directorio protegido de PostgreSQL.

La llave privada de la CA no se conserva de manera persistente según el procedimiento adoptado para este laboratorio.

La renovación requiere generar una nueva CA y actualizar la confianza de los clientes.

La llave del servidor se almacena sin contraseña de archivo para permitir su carga automática por el servicio. Su protección depende de los controles de acceso del sistema operativo y del cifrado del almacenamiento.

### 6.3. Configuración PostgreSQL

El procedimiento establece:

    ssl = on
    ssl_min_protocol_version = TLSv1.2
    ssl_cert_file = 'seg31_tls/server.crt'
    ssl_key_file = 'seg31_tls/server.key'

Los certificados se conservan fuera del repositorio.

Se mantienen los mecanismos de autenticación existentes.

### 6.4. Configuración FastAPI

Se incorporó:

`backend/compose.tls.yaml`

El archivo complementario configura:

    PGSSLMODE=verify-full
    PGSSLROOTCERT=/run/seg31/ca.crt
    PGGSSENCMODE=disable

El certificado público se monta como archivo de solo lectura desde:

`backend/generated/seg31/ca.crt`

No se incorporan llaves privadas de PostgreSQL al contenedor FastAPI.

No se modifican las credenciales ni las nueve cadenas de conexión existentes.

La configuración original compose.yaml permanece disponible para otros entornos.

### 6.5. Obligatoriedad de TLS

Se incorporó una regla hostnossl de rechazo para las nueve cuentas técnicas sobre cafeterias_uaa_dev.

La regla se antepone a las reglas generales de acceso.

El alcance es la conexión TCP sin TLS de las cuentas técnicas evaluadas. No constituye una exigencia global de TLS para todos los usuarios, bases de datos y nodos.

## 7. Checklist de conexiones PostgreSQL

| Variable | Cuenta | Conectada | Identidad correcta | TLS | Verificación |
|---|---|---|---|---|---|
| DATABASE_URL | cafeterias_api | Sí | Sí | 1.3 | verify-full |
| DATABASE_URL_AUTH | cafeterias_auth | Sí | Sí | 1.3 | verify-full |
| DATABASE_URL_WRITE | cafeterias_writer | Sí | Sí | 1.3 | verify-full |
| DATABASE_URL_PEDIDOS | cafeterias_pedidos | Sí | Sí | 1.3 | verify-full |
| DATABASE_URL_REGISTRO | cafeterias_registro | Sí | Sí | 1.3 | verify-full |
| DATABASE_URL_FOROS | cafeterias_foros | Sí | Sí | 1.3 | verify-full |
| DATABASE_URL_FOROS_WRITE | cafeterias_foros_writer | Sí | Sí | 1.3 | verify-full |
| DATABASE_URL_RESPONSABLES | cafeterias_responsables | Sí | Sí | 1.3 | verify-full |
| DATABASE_URL_INDICADORES | cafeterias_indicadores | Sí | Sí | 1.3 | verify-full |

Resultado: nueve conexiones exitosas, nueve identidades correctas y nueve conexiones cifradas.

No se observaron conexiones sin TLS en esta comprobación.

## 8. Pruebas positivas y negativas

Se incorporó:

`backend/scripts/verificar_restricciones_tls_seg31.py`

| Grupo | Casos | Aprobados |
|---|---:|---:|
| Conexiones TLS mediante verify-full | 9 | 9 |
| Rechazo explícito de conexiones sin TLS | 9 | 9 |
| Rechazo por identidad incorrecta del servidor | 1 | 1 |
| Total | 19 | 19 |

Código de salida: 0.

La prueba de identidad incorrecta conserva la dirección IP del servidor y modifica el nombre esperado durante la verificación TLS.

El script diferencia los rechazos esperados de errores genéricos de conexión y no imprime cadenas de conexión ni credenciales.

No se modificaron datos durante las comprobaciones.

## 9. Comparación antes y después

| Indicador | Antes | Después |
|---|---:|---:|
| Conexiones exitosas | 9 | 9 |
| Identidades correctas | 9 | 9 |
| Conexiones con TLS | 0 | 9 |
| Conexiones sin TLS | 9 | 0 |
| Conexiones con verify-full | 0 | 9 |
| Rechazos de conexiones sin TLS comprobados | 0 | 9 |
| Pruebas de rechazo de identidad incorrecta | 0 | 1 |

Se negoció TLS 1.3 en las nueve conexiones evaluadas.

## 10. Cifrado en reposo

### 10.1. PostgreSQL local

Se identificó el directorio principal:

`C:/Program Files/PostgreSQL/18/data`

Mediante Get-BitLockerVolume se comprobó:

| Parámetro | Resultado |
|---|---|
| Unidad | C: |
| VolumeStatus | FullyEncrypted |
| ProtectionStatus | On |
| EncryptionPercentage | 100 |

El directorio principal de PostgreSQL se encuentra en un volumen cifrado con protección activa.

Esta comprobación no acredita automáticamente la protección de tablespaces externos, respaldos u otros archivos almacenados en ubicaciones diferentes.

### 10.2. Laboratorio de Ingeniería de Datos

DAT-26 demuestra el cifrado en reposo mediante un volumen LUKS2 utilizado experimentalmente con PostgreSQL y MongoDB.

Se reutilizan sus resultados de integridad y recuperación.

El volumen experimental no se identifica como el almacenamiento utilizado actualmente por todos los servicios del proyecto.

### 10.3. MongoDB local

Se identificó:

- Contenedor cafeterias-analitica-mongodb-1.
- Volumen cafeterias-analitica_mongo_datos_analiticos.
- Montaje principal /data/db.

El contenedor se encontraba detenido.

No se verificó individualmente el cifrado efectivo del volumen Docker ni su ubicación física completa.

Los resultados de DAT-26 se conservan como evidencia experimental complementaria.

## 11. Protección de datos personales

Se reutilizan los resultados de:

- DAT-27: vistas protegidas y enmascaramiento.
- SEG-16: separación de cuentas y mínimos privilegios.
- SEG-19: hash de contraseñas mediante Argon2id.
- SEG-20: cifrado simétrico de reportes sintéticos.
- SEG-22: gestión de secretos.

El hash de contraseñas no se considera cifrado reversible ni sustituye el cifrado del almacenamiento.

El enmascaramiento tampoco sustituye los controles de acceso o cifrado.

## 12. Checklist consolidado

| Control | Estado | Alcance |
|---|---|---|
| TLS FastAPI a PostgreSQL | Verificado | 9 conexiones locales |
| Verificación de identidad | Verificado | verify-full |
| Rechazo de conexiones sin TLS | Verificado | 9 cuentas técnicas |
| Rechazo por identidad incorrecta | Verificado | Conexión de prueba |
| TLS de replicación PostgreSQL | Verificado experimentalmente | DAT-25, N1 y N1-R |
| HTTPS cliente a FastAPI | Validado previamente | SEG-08 |
| Cifrado PostgreSQL local en reposo | Verificado | Directorio principal en C: |
| Cifrado PostgreSQL y MongoDB mediante LUKS2 | Verificado experimentalmente | DAT-26 |
| Cifrado del volumen MongoDB actual | No verificado | Volumen Docker local |
| TLS MongoDB integrado | No verificado | Requiere validación adicional |
| Privilegios mínimos | Validado | SEG-16 y DAT-24 |
| Enmascaramiento | Validado experimentalmente | DAT-27 |
| Hash de contraseñas | Validado | SEG-19 |
| Gestión de secretos | Validado | SEG-22 |

## 13. Revalidación funcional

Se verificaron cinco endpoints del catálogo, todos con HTTP 200.

Se repitieron cinco pruebas reales de privilegios de SEG-16, todas satisfactorias.

| Indicador | Resultado |
|---|---|
| Pruebas TLS | 19/19 |
| Pruebas de privilegios | 5/5 |
| Endpoints del catálogo | 5/5 |
| Ruff | All checks passed |
| pytest | 650 aprobadas |
| Fallos | 0 |
| Cobertura | 94.12 % |
| Tiempo pytest | 19.91 segundos |

Las pruebas dinámicas realizadas sobre PostgreSQL se contabilizan separadamente de pytest.

## 14. Incidencia del cliente psql en Windows

Durante las verificaciones finales, psql informó que la ruta configurada para el certificado raíz, \ca.crt, no correspondía a un archivo existente.

La incidencia se relaciona con la configuración local del cliente y no invalida las conexiones TLS satisfactorias comprobadas dentro de Docker.

El procedimiento de recuperación consiste en establecer PGSSLROOTCERT mediante la ruta absoluta del certificado público local, conservar PGSSLMODE=verify-full y verificar nuevamente la conexión.

No se requiere deshabilitar TLS ni reducir la validación del certificado.

## 15. Reproducción

Desde backend, con los certificados previamente configurados:

    docker compose -f compose.yaml -f compose.tls.yaml config --quiet

    docker compose -f compose.yaml -f compose.tls.yaml up -d

    Get-Content scripts/verificar_conexiones_seg31.py -Raw | docker exec -i cafeterias-python-api-1 python -

    Get-Content scripts/verificar_restricciones_tls_seg31.py -Raw | docker exec -i cafeterias-python-api-1 python -

Cada integrante debe utilizar un certificado adecuado para su propio servidor.

Las configuraciones locales no deben copiarse indiscriminadamente a otros nodos.

## 16. Evidencias

Directorio: `docs/seguridad/evidencias/issue_181/`.

Reportes principales:

- conexiones_postgresql_seg31_antes.json.
- conexiones_postgresql_seg31_tls_previa.json.
- conexiones_postgresql_seg31_despues.json.
- generacion_certificados_seg31.txt.
- pruebas_restricciones_tls_seg31.txt.
- pruebas_permisos_reales_seg16.txt.

Se conservan adicionalmente capturas de la configuración inicial, generación de certificados, protección de archivos, conexiones TLS, reglas HBA, pruebas de rechazo, verificación funcional y cifrado BitLocker.

Los certificados privados, llaves, respaldos de configuración y credenciales no forman parte de las evidencias versionadas.

## 17. Limitaciones

- La implementación corresponde a PostgreSQL local utilizado por FastAPI.
- No se modificaron los nodos distribuidos de Ingeniería de Datos.
- La configuración TLS de Docker es complementaria y requiere una CA local válida.
- No se acredita autenticación mutua mediante certificados de cliente.
- El certificado local requiere renovación.
- No se conserva la llave privada de la CA.
- No se evaluó integralmente TLS de MongoDB.
- El cifrado efectivo de todos los volúmenes Docker y respaldos permanece sin verificar.
- BitLocker protege el volumen en reposo, pero no sustituye los controles de acceso cuando el sistema está activo.
- La conexión administrativa postgres no está incluida en la restricción obligatoria de las nueve cuentas técnicas.
- La integración completa Flutter a API a nodos distribuidos requiere validaciones adicionales.
- No se acredita una infraestructura de producción completamente endurecida.

## 18. Conclusión

Se verificó y fortaleció la protección del tránsito de información entre FastAPI y PostgreSQL.

Las nueve conexiones técnicas pasaron de no utilizar TLS a negociar TLS 1.3 mediante verify-full.

Se aprobaron 19 comprobaciones positivas y negativas y se conservaron los permisos mínimos y funcionamiento legítimo del catálogo.

Se confirmó el cifrado BitLocker del volumen donde reside el directorio principal de PostgreSQL.

Los resultados, complementados con DAT-25, DAT-26 y DAT-27, respaldan el cumplimiento de SEG-31 dentro del alcance experimental y local documentado.

## 19. Trazabilidad

- Issue #181.
- Rama feature/seg16-seg31-seguridad-bd.
- Decisión DEC-056.
- Documento complementario seg16_minimos_privilegios.md.
- Evidencias docs/seguridad/evidencias/issue_181/.
- Commit y Pull Request pendientes.
- Estado: implementado y validado localmente.