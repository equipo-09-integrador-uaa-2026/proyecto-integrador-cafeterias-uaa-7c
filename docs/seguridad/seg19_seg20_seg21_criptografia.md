# SEG-19, SEG-20 y SEG-21 — Criptografía aplicada al sistema Cafeterías UAA

## 1. Información general

| Campo | Descripción |
|---|---|
| Proyecto | Sistema multiplataforma de cafeterías universitarias de la UAA |
| Materia | Seguridad en Sistemas de Cómputo |
| Categoría | Criptografía |
| Responsable | Valeria Bernal Salcedo |
| Fecha de validación local | 02/12/2026 |
| Issue | #162 |
| Rama | `feature/seg-criptografia-secretos` |
| Decisión técnica | DEC-047 |
| Estado | Implementado y validado localmente; pendiente de integración |

## 2. Objetivos y correspondencia con la rúbrica

| Requisito | Actividad | Evidencia requerida |
|---|---|---|
| SEG-19 | Almacenar contraseñas con hash seguro | Verificación de almacenamiento y autenticación |
| SEG-20 | Cifrar un dato sensible con llave simétrica | Prueba de cifrado y descifrado |
| SEG-21 | Firmar/verificar integridad con par de llaves | Prueba positiva y prueba alterada |
| SEG-22 | Validación complementaria de gestión de secretos | Revisión de configuraciones y repositorio |

El objetivo es demostrar la aplicación de mecanismos criptográficos adecuados para proteger credenciales, proporcionar confidencialidad a información sensible y verificar la integridad y autenticidad criptográfica de archivos del sistema.

## 3. Antecedentes

Se reutilizaron los mecanismos previamente implementados durante Programación en Python, Ingeniería de Datos y Seguridad.

| Antecedente | Relación |
|---|---|
| Issue #48 / PR #50 — SEG-22 | Gestión de secretos |
| Issue #99 — DAT-25 | Cifrado de comunicaciones |
| Issue #103 — DAT-26 | Cifrado de almacenamiento mediante LUKS2 |
| Issue #106 — DAT-27 | Protección de información personal |
| Issue #108 / PR #112 — SEG-17 | Bitácoras estructuradas de seguridad |
| Issue #145 / PR #151 — SEG-14 | Autenticación mediante Argon2id y JWT |
| Issue #152 — SEG-15 | Autorización mediante roles y permisos vigentes |

No fue necesario modificar los módulos de producción de autenticación ni el esquema relacional.

## 4. SEG-19 — Almacenamiento seguro de contraseñas

### 4.1. Implementación existente

El sistema utiliza Argon2id mediante la biblioteca `pwdlib` y su configuración `PasswordHash.recommended()`.

Durante el registro, las contraseñas se transforman en hashes antes de enviarse al repositorio PostgreSQL.

Cada operación de hashing utiliza un salt generado independientemente.

Durante el inicio de sesión, la contraseña proporcionada se verifica contra el hash almacenado.

No se requiere descifrar la contraseña original, pues el hashing de contraseñas no constituye un mecanismo de cifrado reversible.

### 4.2. Archivos relacionados

- `backend/src/cafeterias_api/services/autenticacion.py`.
- `backend/src/cafeterias_api/services/registro.py`.
- `backend/src/cafeterias_api/repositories/credenciales.py`.
- `backend/src/cafeterias_api/repositories/registro.py`.
- `backend/tests/test_seg14_autenticacion.py`.
- `backend/tests/test_inicio_sesion.py`.
- `backend/tests/test_api_registro.py`.

### 4.3. Validación del almacenamiento real

Se inspeccionaron exclusivamente cuentas sintéticas con correos pertenecientes al dominio `example.invalid` en la base local `cafeterias_uaa_dev`.

Se utilizó PostgreSQL 18.7.

La consulta mostró la clasificación del hash y su longitud sin revelar su contenido completo.

| Clasificación | Cantidad | Longitud observada |
|---|---:|---:|
| Formato Argon2id | 8 | 97 caracteres |
| Cuenta DEMO deshabilitada | 2 | 25 caracteres |
| Otros formatos | 0 | No aplica |
| Total | 10 | — |

Las cuentas deshabilitadas contienen el marcador `!LOGIN_DESHABILITADO_DEMO`, que no constituye una contraseña válida ni un hash Argon2id.

La inspección confirma el formato de almacenamiento observado, pero no verifica individualmente la validez criptográfica de todos los hashes.

### 4.4. Verificación de autenticación

Se reutilizan las pruebas desarrolladas en SEG-14 que verifican:

- Hashing mediante Argon2id.
- Generación independiente de salts.
- Verificación de contraseñas correctas.
- Rechazo de contraseñas incorrectas.
- Protección de la representación textual de contraseñas.
- Registro público de usuarios generales.
- Inicio de sesión mediante diferentes tipos de cuenta.

Las pruebas reales de autenticación de SEG-14 y SEG-15 complementan la inspección de PostgreSQL.

Documentación relacionada:

- `docs/seguridad/seg14_autenticacion.md`.
- `docs/seguridad/seg15_autorizacion.md`.
- `docs/seguridad/evidencias/issue_145/`.
- `docs/seguridad/evidencias/issue_152/`.

### 4.5. Resultado

El mecanismo existente satisface el objetivo de almacenar contraseñas mediante un algoritmo de hashing adecuado dentro del alcance comprobado.

No se incorporó un segundo mecanismo de almacenamiento de credenciales.

## 5. Selección de datos para SEG-20 y SEG-21

Se seleccionó un reporte sintético de auditoría del sistema Cafeterías UAA.

El reporte se genera mediante el script existente:

`backend/scripts/demostrar_auditoria_seg17.py`

Contiene diez eventos de demostración relacionados con autenticación, productos, pedidos, publicaciones, validaciones y errores.

Las bitácoras pueden contener información sensible sobre las operaciones de un sistema, por lo que su protección constituye un escenario pertinente de aplicación criptográfica.

En este laboratorio se utilizan exclusivamente datos sintéticos.

No se utilizaron contraseñas reales, claves JWT, cadenas de conexión ni datos personales reales.

## 6. SEG-20 — Cifrado simétrico autenticado

### 6.1. Algoritmo seleccionado

Se utiliza AES-256-GCM mediante la biblioteca `cryptography`.

| Parámetro | Configuración |
|---|---|
| Algoritmo | AES-GCM |
| Longitud de clave | 256 bits |
| Longitud de nonce | 96 bits |
| Etiqueta de autenticación | 128 bits |
| Generación de clave | `AESGCM.generate_key()` |
| Generación de nonce | `secrets.token_bytes()` |
| Datos asociados autenticados | Contexto del reporte SEG-20, versión 1 |

AES-GCM proporciona confidencialidad y autenticación del contenido cifrado.

La etiqueta de autenticación permite detectar modificaciones y rechazar el descifrado cuando la clave o los datos no son correctos.

### 6.2. Formato del paquete

El paquete binario utiliza la estructura:

    VERSION | NONCE | CONTENIDO CIFRADO | TAG

| Componente | Longitud |
|---|---:|
| Identificador de versión `CUAA1` | 5 bytes |
| Nonce | 12 bytes |
| Contenido cifrado | Longitud del contenido original |
| Etiqueta de autenticación | 16 bytes |

Los datos asociados autenticados se definen en el código y no se almacenan como un campo adicional del paquete.

El nonce no necesita mantenerse en secreto, pero no debe reutilizarse con la misma clave.

### 6.3. Prueba real de cifrado y descifrado

Durante la ejecución del 02/12/2026 se obtuvieron:

| Indicador | Resultado |
|---|---:|
| Eventos sintéticos | 10 |
| Tamaño original | 1 858 bytes |
| Tamaño cifrado | 1 891 bytes |
| Incremento | 33 bytes |
| Descifrado | Satisfactorio |

Los 33 bytes adicionales corresponden al identificador de versión, nonce y etiqueta de autenticación.

SHA-256 del contenido original:

    3436d37ad257bb058a88889b35f1fdc4c618935ef99ad63d9644bbf0c95531ed

SHA-256 del contenido recuperado:

    3436d37ad257bb058a88889b35f1fdc4c618935ef99ad63d9644bbf0c95531ed

Se comprobó también la igualdad directa de los bytes originales y recuperados.

### 6.4. Pruebas positivas y negativas

| Comprobación | Resultado |
|---|---|
| El contenido cifrado difiere del original | Aprobada |
| Descifrado con la clave correcta | Aprobada |
| SHA-256 coincidente | Aprobada |
| Rechazo de una clave incorrecta | Aprobada |
| Rechazo de contenido cifrado alterado | Aprobada |
| Generación de nonces distintos | Aprobada |

Las pruebas unitarias complementarias también verifican el rechazo de paquetes truncados, versiones inválidas, longitudes de clave incorrectas y modificaciones del nonce, contenido cifrado o etiqueta de autenticación.

## 7. SEG-21 — Firma digital con par de llaves

### 7.1. Algoritmo seleccionado

Se utiliza Ed25519 mediante la biblioteca `cryptography`.

Se genera un par de llaves independiente de la clave AES y de las llaves utilizadas en SSH, TLS y JWT.

| Componente | Característica |
|---|---|
| Llave privada | Generada durante la ejecución |
| Llave pública | 32 bytes en formato raw |
| Firma digital | 64 bytes |
| Mensaje firmado | Bytes del reporte sintético original |

La llave privada permite generar la firma.

La llave pública permite verificarla sin conocer la llave privada.

Una firma digital no cifra el contenido. Su finalidad es acreditar integridad y autenticidad criptográfica respecto a una llave pública confiable.

### 7.2. Procedimiento

1. Generar un par de llaves Ed25519.
2. Firmar los bytes originales del reporte sintético.
3. Guardar la firma y la llave pública.
4. Recuperar ambos archivos.
5. Verificar la firma sobre el contenido recuperado mediante AES-GCM.
6. Alterar una copia del contenido y verificar su rechazo.
7. Alterar una copia de la firma y verificar su rechazo.
8. Generar una llave pública diferente y verificar su rechazo.

### 7.3. Resultados reales

| Comprobación | Resultado |
|---|---|
| Verificación de la firma original | Aprobada |
| Rechazo del contenido alterado | Aprobada |
| Rechazo de la firma alterada | Aprobada |
| Rechazo de una llave pública incorrecta | Aprobada |

Se obtuvieron una firma de 64 bytes y una llave pública de 32 bytes.

Las cuatro comprobaciones fueron satisfactorias.

## 8. Arquitectura de la implementación

El mecanismo criptográfico se encuentra en:

`backend/scripts/demostrar_criptografia.py`

| Función | Responsabilidad |
|---|---|
| `generar_clave_simetrica` | Generar clave AES-256 |
| `cifrar_dato` | Cifrar y autenticar contenido |
| `descifrar_dato` | Verificar y recuperar contenido |
| `generar_par_llaves` | Generar un par Ed25519 |
| `firmar_dato` | Firmar mediante llave privada |
| `verificar_firma` | Verificar mediante llave pública |
| `alterar_byte` | Modificar una copia para pruebas negativas |
| `generar_reporte_sintetico` | Obtener los eventos de SEG-17 |
| `rechaza_cifrado` | Comprobar rechazo de autenticación inválida |
| `main` | Coordinar la demostración y guardar resultados |

Se utiliza `cryptography` como dependencia de desarrollo existente.

No se implementaron primitivas criptográficas propias ni se incorporaron nuevos endpoints a FastAPI.

## 9. Manejo de llaves y archivos generados

Las claves simétricas y privadas se generan durante la ejecución.

No se guardan deliberadamente en archivos ni se imprimen en la terminal.

Los archivos resultantes se almacenan en:

`backend/generated/criptografia/`

| Archivo | Tamaño observado |
|---|---:|
| `reporte_auditoria.enc` | 1 891 bytes |
| `reporte_auditoria.sig` | 64 bytes |
| `publica_ed25519.bin` | 32 bytes |
| `resultados_criptografia.json` | 752 bytes |

El directorio se encuentra excluido de Git.

Únicamente se incorpora a la documentación el reporte sanitizado de resultados y las capturas correspondientes.

La clave AES y la llave privada no se conservan después de finalizar el proceso.

Esto limita la recuperación posterior del archivo cifrado, pero evita introducir almacenamiento persistente de secretos en el laboratorio.

## 10. Pruebas automatizadas

Se incorporó:

`backend/tests/test_seg20_seg21_criptografia.py`

| Grupo | Pruebas aprobadas |
|---|---:|
| Cifrado simétrico y validación de paquetes | 15 |
| Firma digital e integración criptográfica | 6 |
| Total | 21 |

La ejecución específica terminó con 21 pruebas aprobadas en 0.20 segundos.

Se comprobó:

- Longitud correcta de la clave AES.
- Cifrado y descifrado.
- Nonces distintos.
- Clave incorrecta.
- Alteración del nonce.
- Alteración del contenido cifrado.
- Alteración de la etiqueta de autenticación.
- Paquetes truncados.
- Versiones inválidas.
- Longitudes de clave incorrectas.
- Firma válida.
- Contenido alterado.
- Firma alterada o truncada.
- Llave pública incorrecta.
- Integración de cifrado y firma.

## 11. Cobertura y demostración de integración

| Indicador | Resultado |
|---|---:|
| Instrucciones del script criptográfico | 126 |
| Instrucciones cubiertas mediante pytest | 57 |
| Instrucciones pendientes de cobertura | 69 |
| Cobertura específica | 45 % |
| Comprobaciones de demostración | 10 |
| Comprobaciones aprobadas | 10 |
| Comprobaciones fallidas | 0 |

Las pruebas unitarias se concentran en las funciones criptográficas.

La ejecución independiente del script verifica adicionalmente la generación del reporte, manejo de archivos y presentación de resultados.

La demostración independiente no forma parte de la medición de cobertura obtenida mediante pytest.

No se afirma que exista cobertura completa del script.

## 12. SEG-22 — Gestión complementaria de secretos

Se actualizó `.env.example` con las variables de configuración utilizadas por los servicios FastAPI y los scripts de preparación local.

Se ampliaron las exclusiones de `.gitignore` para incluir archivos PKCS#12 y nombres habituales de llaves privadas SSH.

Se comprobaron siete rutas sensibles mediante `git check-ignore`.

También se realizaron búsquedas de nombres de archivos sensibles versionados, nombres históricos y encabezados de llaves privadas.

No se obtuvieron coincidencias en las búsquedas con los patrones evaluados.

La documentación específica se conserva en:

`docs/seguridad/seg22_secretos.md`

Estas verificaciones no garantizan detectar todos los posibles secretos del repositorio.

## 13. Verificaciones generales del backend

| Indicador | Resultado local |
|---|---:|
| Pruebas totales | 613 aprobadas |
| Pruebas fallidas | 0 |
| Advertencias | 1 |
| Tiempo de ejecución | 12.86 segundos |
| Instrucciones totales | 2 266 |
| Instrucciones cubiertas | 2 129 |
| Instrucciones pendientes | 137 |
| Cobertura general | 93.95 % |
| Cobertura mínima requerida | 60 % |

La suite incorpora las 21 nuevas pruebas criptográficas y las pruebas de funcionalidades previamente integradas.

La advertencia corresponde a la deprecación conocida de Starlette TestClient relacionada con httpx.

La cobertura general se mide sobre `cafeterias_api`, no sobre el nuevo script de laboratorio.

## 14. Análisis de calidad y seguridad

### 14.1. Ruff

Resultado:

    All checks passed!

### 14.2. Bandit sobre el backend

| Indicador | Resultado |
|---|---:|
| Líneas analizadas | 6 180 |
| Archivos omitidos | 0 |
| Líneas excluidas mediante #nosec | 0 |
| Hallazgos altos | 0 |
| Hallazgos medios | 0 |
| Hallazgos bajos | 4 |

Hallazgos preexistentes:

| Código | Archivo | Línea |
|---|---|---:|
| B101 | `dependencies.py` | 86 |
| B101 | `dependencies.py` | 100 |
| B101 | `dependencies.py` | 169 |
| B311 | `etl/generador_sintetico.py` | 42 |

Las aserciones corresponden a comprobaciones de DSN.

El generador pseudoaleatorio se utiliza para obtener datos sintéticos reproducibles, no para generar secretos criptográficos.

### 14.3. Bandit sobre el script criptográfico

| Indicador | Resultado |
|---|---:|
| Líneas analizadas | 280 |
| Hallazgos altos | 0 |
| Hallazgos medios | 0 |
| Hallazgos bajos | 2 |
| Líneas excluidas mediante #nosec | 0 |

| Código | Línea | Descripción |
|---|---:|---|
| B404 | 7 | Importación de subprocess |
| B603 | 146 | Ejecución de subproceso |

El uso de subprocess permite reutilizar la demostración de auditoría SEG-17.

El proceso ejecutado se construye mediante una lista fija de argumentos, utiliza `sys.executable` y una ruta determinada por el código.

No utiliza `shell=True` ni incorpora entradas arbitrarias del usuario al comando.

Se conservan los hallazgos y su justificación, sin silenciarlos.

La ejecución presupone que el intérprete, el repositorio y los scripts locales son confiables.

### 14.4. pip-audit

Resultado:

    No known vulnerabilities found

No se identificaron vulnerabilidades conocidas en las dependencias auditables.

El paquete interno `cafeterias-uaa-api` versión 0.1.0 no pudo auditarse mediante PyPI porque no se encuentra publicado en dicho repositorio.

## 15. Reproducción de pruebas

Desde el directorio `backend`, con el entorno virtual activado:

### SEG-19

    python -m pytest tests/test_seg14_autenticacion.py tests/test_inicio_sesion.py tests/test_api_registro.py -v

La inspección real de PostgreSQL debe limitarse a cuentas sintéticas y mostrar únicamente la clasificación y longitud de los hashes.

### SEG-20 y SEG-21

    python -m pytest tests/test_seg20_seg21_criptografia.py -v

### Cobertura específica

    python -m pytest tests/test_seg20_seg21_criptografia.py --cov=scripts.demostrar_criptografia --cov-report=term-missing

### Demostración criptográfica

    python scripts/demostrar_criptografia.py

### Verificaciones generales

    python -m ruff check src tests scripts

    python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60

    python -m bandit -r src/cafeterias_api

    python -m bandit scripts/demostrar_criptografia.py

    python -m pip_audit

La demostración criptográfica no requiere iniciar FastAPI, PostgreSQL ni Docker.

Los eventos incluyen marcas temporales y las claves se generan aleatoriamente, por lo que los hashes, firmas y contenidos cifrados pueden variar entre ejecuciones.

## 16. Limitaciones y riesgos residuales

### 16.1. Protección de contraseñas

- La inspección real se limita a diez cuentas sintéticas de una instancia PostgreSQL local.
- El prefijo Argon2id permite identificar el formato, pero no acredita individualmente la validez de todos los hashes.
- Se conservan las limitaciones de autenticación y gestión de sesiones documentadas en SEG-14.
- No se modificaron los parámetros criptográficos existentes de pwdlib.

### 16.2. Cifrado simétrico

- AES-256-GCM se aplica únicamente a un reporte sintético.
- No se acredita el cifrado automático de todas las bitácoras, bases de datos o archivos productivos.
- La clave simétrica se genera durante cada ejecución y no se conserva.
- El archivo cifrado no puede recuperarse posteriormente si la clave se ha perdido.
- No se implementa gestión persistente de claves, recuperación, rotación ni un servicio centralizado de custodia.
- Los nonces aleatorios de 96 bits reducen la probabilidad de repetición, pero un despliegue de gran volumen requiere gestionar explícitamente el ciclo de vida de claves y nonces.
- No se garantiza borrado seguro de secretos en la memoria del intérprete.

### 16.3. Firma digital

- La llave privada Ed25519 es temporal.
- No existe una infraestructura institucional de certificación o distribución confiable de llaves públicas.
- La verificación demuestra correspondencia con el par criptográfico utilizado, no una identidad institucional certificada.
- La llave pública y la firma no permiten verificar por sí solas un mensaje cuyo contenido original ya no está disponible.
- SHA-256 se utiliza para comparar contenidos; no sustituye la firma digital.

### 16.4. Alcance general

- La herramienta criptográfica es una demostración integrada al repositorio, no un servicio productivo de cifrado de bitácoras.
- No sustituye los mecanismos TLS, SSH ni LUKS2 previamente documentados.
- La revisión de secretos utiliza patrones seleccionados y no constituye una auditoría exhaustiva.
- Los hallazgos bajos de Bandit permanecen documentados.
- Las pruebas de cobertura no garantizan ausencia de vulnerabilidades.
- No se acredita la aplicación automática de estos mecanismos en Flutter ni en los nodos distribuidos.
- La revisión independiente y GitHub Actions deben completarse mediante el PR.

## 17. Índice de evidencias

Directorio:

`docs/seguridad/evidencias/issue_162/`

| Archivo | Contenido |
|---|---|
| `01_linea_base.png` | Pruebas iniciales |
| `02_biblioteca_criptografia.png` | Biblioteca y algoritmos disponibles |
| `03_pruebas_argon2id.png` | Pruebas reutilizadas de autenticación |
| `04_hashes_postgresql.png` | Clasificación de hashes |
| `05_pruebas_criptografia.png` | 21 pruebas nuevas aprobadas |
| `06_cobertura_criptografia.png` | Cobertura específica del 45 % |
| `07_cifrado_descifrado.png` | Cifrado AES-GCM y hashes coincidentes |
| `08_firma_digital.png` | Firma digital Ed25519 |
| `09_resultados_demostracion.png` | Diez comprobaciones satisfactorias |
| `10_archivos_generados.png` | Archivos resultantes |
| `11_exclusiones_git.png` | Protección de archivos sensibles |
| `12_revision_secretos.png` | Revisión de archivos versionados |
| `13_historial_secretos.png` | Revisión del historial |
| `resultados_criptografia.json` | Reporte de demostración |

Las evidencias anteriores de SEG-14, SEG-15, DAT-25 y DAT-26 se conservan en sus directorios originales.

## 18. Cumplimiento de la rúbrica

| Requisito | Resultado |
|---|---|
| SEG-19 | Hashing Argon2id respaldado mediante pruebas de autenticación e inspección PostgreSQL |
| SEG-20 | Cifrado y descifrado de un reporte sintético mediante AES-256-GCM |
| SEG-21 | Firma Ed25519 válida y rechazo de contenido, firma y llave pública incorrectos |
| SEG-22 | Plantilla actualizada, exclusiones verificadas y revisión complementaria de secretos |

La validación técnica local se considera satisfactoria dentro del alcance descrito.

## 19. Conclusiones

Se acreditó el almacenamiento seguro de contraseñas mediante los controles Argon2id existentes.

Se incorporó una herramienta de criptografía aplicada que utiliza AES-256-GCM para proteger información sintética del sistema y Ed25519 para firmar y verificar su integridad.

Se obtuvieron 21 pruebas automatizadas nuevas y diez comprobaciones de demostración satisfactorias.

La suite completa del backend alcanzó 613 pruebas aprobadas y una cobertura del 93.95 %.

Se actualizó la gestión de secretos y se conservaron las limitaciones correspondientes al entorno de laboratorio.

No fue necesario modificar la autenticación, los servicios de producción, Flutter ni el esquema PostgreSQL.

## 20. Trazabilidad

- Rúbrica: SEG-19, SEG-20, SEG-21 y revisión SEG-22.
- Issue: #162.
- Rama: `feature/seg-criptografia-secretos`.
- Decisión técnica: DEC-047.
- Script: `backend/scripts/demostrar_criptografia.py`.
- Pruebas: `backend/tests/test_seg20_seg21_criptografia.py`.
- Evidencias: `docs/seguridad/evidencias/issue_162/`.
- Gestión de secretos: `docs/seguridad/seg22_secretos.md`.
- Bitácora IA: `docs/bitacora_ia.md`.
- Estado: validado localmente; pendiente de integración.