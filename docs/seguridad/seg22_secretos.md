# GEN-20 y SEG-22: Secretos fuera del repositorio

## Política

- No se suben al repositorio contraseñas, tokens, llaves privadas, certificados, archivos `.env` ni datos personales reales.
- La configuración que cambia en cada equipo o que es secreta se guarda en un archivo `.env` local, que está ignorado por Git.
- El archivo `.env.example` contiene solo los nombres de las variables con valores de ejemplo. Para usarlo: `cp .env.example .env` y completar los valores reales.
- Los certificados TLS y las llaves SSH se generan localmente y no se versionan.
- No se comparten secretos con herramientas de IA, según la carta de acuerdo del equipo.

## Protección en `.gitignore`

El `.gitignore` excluye `.env*`, `*.pem`, `*.key`, `*.crt`, `*.jks` y `*.keystore`. Se agregó la excepción `!.env.example` para que la plantilla sí se versione.

## Revisión realizada (18/11/2026)

| Revisión | Comando | Resultado |
|---|---|---|
| Archivos de llaves, certificados o `.env` versionados actualmente | `git ls-files \| grep -i -E "\.pem$\|\.key$\|\.crt$\|id_rsa\|id_ed25519\|\.env$"` | Ninguno |
| Archivos de llaves, certificados o `.env` en todo el historial | `git log --all --name-only --format="" \| grep -i -E "\.pem$\|\.key$\|\.crt$\|\.env$\|id_rsa\|id_ed25519" \| sort -u` | Ninguno |
| Commits que agregaron o quitaron una llave privada | `git log --all --oneline -G "-----BEGIN [A-Z ]*PRIVATE KEY-----"` | Ninguno. La búsqueda simple `-S "PRIVATE KEY"` solo encuentra este documento, porque menciona el texto en la descripción del comando. |
| Variables de entorno leídas por el backend | `git grep -n -i -E "getenv\|environ" -- backend` | Ninguna; el backend aún no usa configuración externa |
| Archivos que mencionan contraseñas, secretos o tokens | `git grep -l -i -E "password\|secret\|token\|private key"` | 13 archivos revisados manualmente |

### Resultado de la revisión manual

- Los documentos de seguridad solo describen configuraciones (por ejemplo, `PasswordAuthentication=no`) y contienen nombres de usuario y llaves públicas, que no son secretos.
- Los scripts SQL de pruebas usan el valor `hash_ficticio` en lugar de contraseñas reales.
- No se encontraron contraseñas, tokens ni llaves privadas reales.

## Pendientes

- Cuando el backend se conecte a PostgreSQL y se configure Docker (GEN-42), las credenciales deberán leerse desde `.env` y nunca escribirse en el código.
- Repetir esta revisión antes de cada entrega.

## Revisión complementaria de SEG-22 — 02/12/2026

**Responsable:** Valeria Bernal Salcedo.

**Issue:** #162.

**Rama:** `feature/seg-criptografia-secretos`.

**Decisión técnica:** DEC-047.

### Contexto

Desde la revisión inicial del 18/11/2026, el backend incorporó conexiones reales a PostgreSQL, autenticación JWT, administración de catálogo, registro de usuarios, gestión de responsables, foros, pedidos, indicadores y configuración de imágenes.

También se incorporó una demostración criptográfica mediante AES-256-GCM y Ed25519.

Se actualiza la política existente para contemplar estas funcionalidades.

### Configuración mediante variables de entorno

| Variable | Finalidad |
|---|---|
| `CATALOGO_DATA_SOURCE` | Seleccionar catálogo de demostración o PostgreSQL |
| `DATABASE_URL` | Lectura de catálogo y organización |
| `DATABASE_URL_AUTH` | Autenticación y perfiles |
| `DATABASE_URL_WRITE` | Administración de catálogo y estados de pedidos |
| `DATABASE_URL_PEDIDOS` | Registro de pedidos |
| `DATABASE_URL_FOROS` | Lectura de foros |
| `DATABASE_URL_FOROS_WRITE` | Publicaciones de foros |
| `DATABASE_URL_REGISTRO` | Registro público |
| `DATABASE_URL_RESPONSABLES` | Administración de responsables |
| `DATABASE_URL_INDICADORES` | Consulta de indicadores |
| `DATABASE_URL_SETUP` | Preparación administrativa local |
| `CAFETERIAS_JWT_SECRET` | Firma y validación de JWT |
| `CAFETERIAS_CORS_ORIGINS` | Orígenes web autorizados |
| `CAFETERIAS_UPLOAD_DIR` | Directorio de almacenamiento de imágenes |

Cada conexión debe utilizar una cuenta técnica apropiada para su finalidad y conservar privilegios mínimos.

La variable DATABASE_URL_SETUP se reserva para tareas administrativas de preparación y no debe utilizarse como conexión ordinaria de FastAPI.

La plantilla `.env.example` contiene nombres de variables y valores vacíos o ilustrativos.

Copiar la plantilla a `.env` no implica que FastAPI cargue automáticamente el archivo. Las variables deben proporcionarse al proceso mediante PowerShell, Docker Compose u otro mecanismo de configuración autorizado.

Los componentes que poseen sus propias plantillas de entorno deben conservarlas y documentarlas de forma independiente.

### Actualización de exclusiones

Se mantienen las reglas anteriores y se incorporan exclusiones para:

- `*.p12`
- `*.pfx`
- `*.pkcs12`
- `id_rsa`
- `id_ed25519`

Los archivos generados por el laboratorio criptográfico se conservan en `backend/generated/criptografia/`, directorio excluido del repositorio.

No se almacenan deliberadamente claves AES ni llaves privadas Ed25519 en archivos.

### Resultados de la revisión

| Verificación | Resultado |
|---|---|
| Exclusión de `.env` | Correcta |
| Exclusión de `backend/.env` | Correcta |
| Exclusión del reporte cifrado generado | Correcta |
| Exclusión de archivos de llave privada PEM | Correcta |
| Exclusión de archivos de clave KEY | Correcta |
| Exclusión de archivos PFX | Correcta |
| Exclusión de llaves SSH id_ed25519 | Correcta |
| Excepción para `.env.example` | Correcta |
| Búsqueda de nombres sensibles versionados | Sin coincidencias |
| Búsqueda de nombres sensibles en historial | Sin coincidencias |
| Búsqueda de encabezados de llaves privadas en historial | Sin coincidencias |

Se realizó adicionalmente una búsqueda de archivos que mencionan contraseñas, secretos, tokens y llaves.

Estas coincidencias requieren revisión contextual, pues pueden corresponder a nombres de variables, documentación, datos sintéticos o mecanismos legítimos de seguridad.

No deben compartirse los valores encontrados cuando exista sospecha de exposición.

### Política actualizada

- Mantener credenciales y claves fuera del código fuente.
- Conservar únicamente valores ilustrativos en las plantillas.
- Generar claves JWT mediante mecanismos criptográficamente seguros.
- Utilizar cuentas técnicas diferenciadas y privilegios mínimos.
- No proporcionar credenciales administrativas a Flutter.
- No almacenar secretos en capturas, reportes de pruebas ni bitácoras.
- No incorporar datos personales reales al repositorio.
- Revisar los archivos preparados mediante git add antes de cada commit.
- Revocar o rotar cualquier credencial cuya exposición se confirme.
- No considerar la eliminación de un archivo del último commit como eliminación de todo su historial.
- Repetir la revisión antes de la entrega final y del despliegue.

### Limitaciones

Las búsquedas ejecutadas se limitan a patrones seleccionados.

No se garantiza la detección de secretos con nombres arbitrarios, credenciales incrustadas en otros formatos, imágenes, codificaciones o archivos fuera del alcance de Git.

Las reglas de gitignore no protegen archivos que ya se encuentran versionados ni impiden incorporaciones forzadas.

No se implementó un gestor centralizado de secretos ni una política automatizada de rotación.

El control requiere mantener revisiones periódicas del repositorio y de los mecanismos de despliegue.

### Estado de los pendientes anteriores

La configuración externa del backend ya se encuentra implementada mediante variables de entorno.

El pendiente histórico de documentar las conexiones reales se atiende mediante la actualización de `.env.example` realizada en el Issue #162.

La revisión periódica y la validación durante el despliegue definitivo permanecen como actividades recurrentes.

### Evidencias y referencias

- `docs/seguridad/evidencias/issue_162/`.
- `docs/seguridad/seg19_seg20_seg21_criptografia.md`.
- `.env.example`.
- `.gitignore`.
- `docs/registro_decisiones.md` — DEC-047.

La validación complementaria local de SEG-22 es satisfactoria dentro del alcance de las comprobaciones ejecutadas.