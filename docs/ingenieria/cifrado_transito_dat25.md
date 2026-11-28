# DAT-25 — Cifrar datos relacionales en tránsito

**Proyecto:** Cafeterías UAA.  
**Materia:** Ingeniería de Datos I.  
**Fecha local:** 27/11/2026.  
**Issue:** #99.  
**Rama:** `feature/dat25-cifrado-transito`.

## Objetivo
Asegurar conexiones TLS entre servicios y nodos de bases relacionales. Entregable: prueba de conexión cifrada.

## Entorno
Se reutilizó el laboratorio DAT-17 (#66), PostgreSQL 18.7 en Docker, base dat17_lab, N1 primario y N1-R réplica física asíncrona. OpenSSL 3.5.7. Cliente temporal Python 3.12-slim con Psycopg 3.3.9. No se publicaron puertos nuevos ni se modificó cafeterias_uaa_dev.

## Implementación
Se respaldaron postgresql.conf, pg_hba.conf y postgresql.auto.conf en ambos nodos, en directorios privados. Se generó un certificado autofirmado RSA 3072, SHA-256, CN=n1, SAN DNS:n1, vigencia de 365 días (28/11/2026 a 28/11/2027 UTC), llave 600 y certificado 644. Se habilitó SSL en N1 con mínimo TLS 1.2 y se copió solo el certificado público a N1-R y al cliente. Se configuró primary_conninfo con sslmode=verify-full y sslrootcert, conservando los parámetros previos. Se antepusieron reglas hostnossl de rechazo para conexiones ordinarias y de replicación al primario, conservando la autenticación existente.

## Resultados

| ID | Prueba | Resultado | Evidencias |
|---|---|---|---|
| P01 | Diagnóstico | SSL off en ambos nodos y replicación streaming async con ssl=f | 01–07 |
| P02 | Configuración | Respaldos, certificado y SSL on en N1, sin reinicio pendiente | 08–15 |
| P03 | Cliente | psql verify-full satisfactorio; Python verify-full satisfactorio | 18, 25, 32–33 |
| P04 | Sin TLS | Rechazo HBA de conexión TCP no cifrada | 22–25 |
| P05 | Replicación | streaming async, ssl=t antes y después del rechazo | 19–21, 26 |
| P06 | Propagación | INSERT 0 1 en N1 y registro idéntico en N1-R; recuperación f/t | 27–29 |

### Conexiones observadas

| Conexión | SSL | Protocolo | Cifrado | Bits |
|---|---|---|---|---:|
| Replicación inicial | false | — | — | — |
| psql verify-full | true | TLSv1.3 | TLS_AES_256_GCM_SHA384 | 256 |
| Replicación WAL | true | TLSv1.3 | TLS_AES_256_GCM_SHA384 | 256 |
| Python/Psycopg | true | TLSv1.3 | TLS_AES_256_GCM_SHA384 | 256 |

La consulta Python devolvió `(True, 'TLSv1.3', 'TLS_AES_256_GCM_SHA384', 256)`. Se observó la validación de identidad con el certificado confiado explícitamente mediante verify-full. No se ejecutó una prueba negativa con nombre incorrecto o certificado no confiable. La primera conexión psql produjo una advertencia de argumentos ignorados (evidencia 17); se corrigió usando una sola cadena conninfo (18). Los errores iniciales de autenticación se resolvieron sin cambiar contraseñas.

### Integridad funcional
Se creó prueba_tls_dat25 y se insertó id 1, descripción `Registro replicado mediante TLS`. El registro apareció en ambos nodos. Se mantuvieron los roles primario y réplica; no se reconstruyeron volúmenes.

## Evidencias
33 capturas originales renombradas en `docs/ingenieria/evidencias_ingenieria/issue_99/`. Se omitió una captura duplicada de los roles finales. Se conservó la advertencia de psql como evidencia de diagnóstico, no de verificación de identidad. La ausencia de Psycopg en Windows motivó el uso del contenedor temporal.

## Reproducción
`database/postgresql/cifrado_transito_dat25/` contiene README, scripts SQL de configuración y verificación, y cliente Python. Consolidan comandos ejecutados manualmente y no se probaron como archivos independientes. No repetir sobre el laboratorio ya configurado. No se versionan certificados, llaves ni respaldos privados.

## Limitaciones
- Se exige TLS en el primario del laboratorio DAT-17, no en conexiones entrantes a todos los nodos ni a cafeterias_uaa_dev.
- La réplica autentica al primario mediante TLS; no se habilitó SSL como servidor en N1-R.
- Se conservaron reglas de autenticación locales trust; no es auditoría completa de HBA ni autenticación mutua TLS.
- Certificado autofirmado de laboratorio; no se verificó rotación, revocación ni persistencia tras reinicio.
- No se probó FastAPI completo ni una cuenta API de mínimo privilegio en este laboratorio; cliente de prueba usa dat17.
- No se realizaron pruebas negativas específicas de identidad de certificado ni de replicación sin TLS por separado.
- No incluye MongoDB ni cifrado en reposo.

## Conclusión
Se demostró conexión de cliente y replicación física cifradas mediante TLS 1.3, rechazo de conexión TCP sin TLS al primario y propagación de datos satisfactoria. DAT-25 cumple el alcance funcional del laboratorio, con las limitaciones documentadas.
