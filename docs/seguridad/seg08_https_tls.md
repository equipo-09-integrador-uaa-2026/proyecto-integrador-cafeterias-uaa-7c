
# SEG-08 — Implementación y verificación de HTTPS/TLS

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA
**Materia:** Seguridad en Sistemas de Cómputo I
**Responsable original:** Valeria Bernal Salcedo
**Apoyo técnico y validación complementaria:** Vanessa Torres
**Fecha de implementación original:** 17 de noviembre de 2026
**Fecha de validación complementaria:** 1 de diciembre de 2026
**Issue:** #20
**Rama:** `feature/seg08-https-tls`
**Estado:** Implementación local validada; integración HTTPS Flutter ↔ API en el entorno compartido pendiente.

## 1. Objetivo

Implementar y verificar una configuración de HTTPS/TLS para proteger la comunicación con la API REST desarrollada en FastAPI.

La implementación permite generar certificados de demostración, iniciar el servidor mediante HTTPS y verificar la identidad del servidor utilizando un cliente Python.

La validación complementaria tiene como objetivos comprobar la implementación existente, verificar el comportamiento ante conexiones incorrectas, reproducir los controles de calidad del backend y preparar la integración segura con Flutter.

## 2. Arquitectura del sistema

La arquitectura prevista por el equipo contempla los siguientes componentes:

- Flutter como aplicación compartida para Android, web y escritorio.
- FastAPI como backend del sistema.
- PostgreSQL para los datos operativos distribuidos.
- MongoDB para información analítica.
- Docker como parte de la infraestructura del proyecto.

Durante el desarrollo local se utiliza Uvicorn con HTTPS en `127.0.0.1:8443`.

El despliegue definitivo mediante HTTPS todavía no tiene una dirección IP ni dominio acordado.

### 2.1. Propuesta de integración segura

Para el despliegue compartido se propone utilizar un proxy inverso con terminación TLS delante de FastAPI.

El cliente Flutter se conectaría mediante HTTPS al proxy, y este enviaría las solicitudes al servicio FastAPI dentro de una red privada de Docker.

Esta propuesta deberá validarse con el equipo antes del despliegue definitivo.

## 3. Implementación local original

El desarrollo original fue realizado por Valeria Bernal Salcedo mediante los siguientes archivos:

| Archivo | Función |
|---|---|
| `backend/scripts/generar_certificado_tls.py` | Generar certificado autofirmado y llave privada |
| `backend/scripts/verificar_https.py` | Verificar HTTPS utilizando un certificado confiado explícitamente |
| `backend/tests/test_tls_local.py` | Comprobar las propiedades del certificado y evitar su sobrescritura |
| `backend/pyproject.toml` | Declarar la dependencia cryptography |

Durante la validación complementaria se reutilizaron estos archivos sin modificar su implementación.

### 3.1. Características del certificado

- Tipo: autofirmado para desarrollo local.
- Algoritmo de llave: RSA de 3072 bits.
- Firma: SHA-256.
- Vigencia: siete días desde su generación, con una tolerancia inicial de cinco minutos.
- Nombres alternativos: `localhost` y `127.0.0.1`.
- Uso previsto: autenticación del servidor durante la demostración.
- Autoridad certificadora: no.

La llave privada se guarda sin contraseña para facilitar su utilización por Uvicorn en el entorno local controlado.

No debe distribuirse, incorporarse al repositorio ni reutilizarse en producción.

## 4. Procedimiento de ejecución

Los siguientes comandos se ejecutan desde la carpeta `backend`, utilizando el entorno virtual del proyecto.

### 4.1. Generación del certificado

```powershell
python scripts/generar_certificado_tls.py
```

El script genera:

- `generated/tls/localhost-cert.pem`
- `generated/tls/localhost-key.pem`

Si los archivos ya existen, el script impide sobrescribirlos automáticamente.

### 4.2. Inicio de FastAPI mediante HTTPS

```powershell
python -m uvicorn cafeterias_api.main:app --host 127.0.0.1 --port 8443 --ssl-keyfile generated/tls/localhost-key.pem --ssl-certfile generated/tls/localhost-cert.pem
```

### 4.3. Verificación del servidor

Desde otra terminal ubicada en `backend`:

```powershell
python scripts/verificar_https.py
```

```powershell
python scripts/verificar_https.py --url https://127.0.0.1:8443/health
```

El cliente establece un contexto TLS que confía expresamente en el certificado de prueba y mantiene la verificación de identidad del servidor.

Resultado observado en ambas ejecuciones:

```text
Certificado e identidad TLS verificados correctamente
```

```json
{
    "estado": "ok",
    "modo": "demostracion",
    "persistencia": "no_configurada"
}
```

La respuesta HTTP fue satisfactoria. El modo demostración indica que estas pruebas no acreditan la conexión con las bases de datos.

## 5. Pruebas automatizadas originales

La implementación original incorporó dos pruebas:

1. Generación de certificado y llave, comprobando los nombres alternativos.
2. Protección contra sobrescritura accidental.

En la primera ejecución de GitHub Actions correspondiente al commit `5c4fbee`, se registraron los siguientes resultados:

| Comprobación | Resultado histórico |
|---|---|
| pytest | 94 pruebas aprobadas |
| Cobertura | 98.06 % |
| Ruff | Aprobado |
| Bandit | Aprobado con los umbrales configurados |
| pip-audit | Fallido por vulnerabilidades en cryptography 46.0.7 |

Las pruebas TLS automatizadas comprueban el generador de certificados.

La comunicación HTTPS de extremo a extremo se verifica por separado mediante el script `verificar_https.py` y las pruebas dinámicas complementarias.

## 6. Hallazgo histórico y actualización de dependencias

La primera auditoría identificó siete avisos de vulnerabilidad asociados a `cryptography 46.0.7`.

La restricción original `cryptography>=44,<47` impedía actualizar a versiones corregidas.

Posteriormente se estableció la siguiente restricción:

```text
cryptography>=50.0.2,<51
```

Durante la validación complementaria se comprobó que la versión instalada era `50.0.2`.

La auditoría local mediante pip-audit no identificó vulnerabilidades conocidas en las dependencias auditadas y devolvió un código de salida igual a cero.

El paquete local `cafeterias-uaa-api (0.1.0)` fue excluido de la auditoría porque no se encuentra publicado en PyPI.

La ejecución actualizada de GitHub Actions deberá comprobarse después de publicar los cambios.

## 7. Protección del material criptográfico

Los certificados y llaves generados se almacenan en:

```text
backend/generated/tls/
```

La configuración `.gitignore` excluye `backend/generated/`.

Se comprobó mediante:

```powershell
git check-ignore -v backend/generated/tls/localhost-key.pem
git check-ignore -v backend/generated/tls/localhost-cert.pem
git ls-files backend/generated/tls/
```

Los archivos generados no se encontraron entre los archivos versionados.

También se verificó la ausencia de archivos versionados con las extensiones consultadas:

```powershell
git ls-files -- '*.pem' '*.key' '*.pfx' '*.p12'
```

Estas exclusiones evitan la incorporación accidental mediante un `git add` normal, pero no sustituyen una política integral de protección de secretos.

## 8. Validación técnica complementaria

La validación fue realizada el 1 de diciembre de 2026 en un entorno Windows con PowerShell.

Los registros expresados en UTC corresponden al 2 de diciembre de 2026.

Se ejecutaron nueve etapas de comprobación, sin modificar el código fuente de FastAPI, Flutter ni las configuraciones de Docker.

### 8.1. P01 — Diagnóstico inicial

Se recuperó la rama existente `feature/seg08-https-tls` y se sincronizó mediante fast-forward con `main`.

Se identificaron los scripts originales, las pruebas automatizadas y la documentación existente.

| Componente | Versión |
|---|---|
| Python | 3.13.15 |
| cryptography | 50.0.2 |
| Uvicorn | 0.55.0 |
| FastAPI | 0.165.0 |
| pytest | 9.2.0 |
| Ruff | 0.17.6 |
| Bandit | 1.9.4 |
| pip-audit | 2.10.1 |

Se confirmó:

- Disponibilidad del entorno virtual.
- Ausencia inicial de certificados locales.
- Exclusión de los archivos criptográficos mediante `.gitignore`.
- Ausencia de servicios en escucha en los puertos 8000 y 8443 durante la consulta inicial.
- Existencia de configuración de URL para Flutter.

**Resultado:** satisfactorio.

**Evidencias:** 01–03.

### 8.2. P02 — Generación y protección de certificados

Se ejecutó el generador original.

| Archivo | Tamaño |
|---|---:|
| `localhost-cert.pem` | 1436 bytes |
| `localhost-key.pem` | 2484 bytes |

Se verificó que ambos archivos permanecieran excluidos de Git.

La segunda ejecución del generador produjo:

```text
FileExistsError: Ya existe un certificado o una llave; no se sobrescriben
```

Código de salida: `1`.

El error corresponde al comportamiento esperado de protección contra sobrescritura.

**Resultado:** satisfactorio.

**Evidencias:** 04–08.

### 8.3. P03 — Validación criptográfica

Se inspeccionó directamente el certificado generado utilizando cryptography.

| Propiedad | Resultado observado |
|---|---|
| Sujeto | CN=localhost |
| Emisor | CN=localhost |
| Algoritmo de firma | SHA-256 |
| Tipo de llave | RSA |
| Longitud | 3072 bits |
| Inicio de vigencia UTC | 2026-12-02 05:19:30 |
| Fin de vigencia UTC | 2026-12-09 05:24:30 |
| Certificado vigente durante la prueba | True |
| SAN DNS | localhost |
| SAN IPv4 | 127.0.0.1 |
| Autoridad certificadora | False |
| Autenticación de servidor | True |
| Correspondencia certificado y llave privada | True |

La correspondencia criptográfica se comprobó comparando los componentes públicos derivados de la llave privada con la llave pública del certificado.

No se imprimió ni divulgó el contenido de la llave privada.

**Resultado:** satisfactorio.

**Evidencias:** 09–10.

### 8.4. P04 — Ejecución de FastAPI mediante HTTPS

Se inició Uvicorn con los archivos criptográficos generados.

| Comprobación | Resultado |
|---|---|
| Inicio de aplicación | Correcto |
| Dirección de escucha | 127.0.0.1 |
| Puerto | 8443 |
| Proceso inicial | 6752 |
| Estado del puerto | Listen |
| Conectividad TCP | True |
| Interfaz | Loopback |

El PID de Uvicorn coincidió con el proceso propietario del puerto.

**Resultado:** satisfactorio.

**Evidencias:** 11–14.

### 8.5. P05 — Confianza e identidad TLS

Se ejecutó el verificador original utilizando ambas identidades incluidas en el certificado.

| Dirección | Resultado |
|---|---|
| `https://localhost:8443/health` | HTTP 200 |
| `https://127.0.0.1:8443/health` | HTTP 200 |

Se estableció adicionalmente una conexión mediante los módulos socket y ssl de Python.

| Propiedad | Resultado |
|---|---|
| Protocolo negociado | TLS 1.3 |
| Suite criptográfica | TLS_AES_256_GCM_SHA384 |
| Bits de cifrado simétrico | 256 |
| Verificación de identidad | True |
| Certificado obligatorio | True |

Se mantuvo habilitada la verificación del certificado y de la identidad del servidor.

No se utilizaron mecanismos para omitir la validación TLS.

**Resultado:** satisfactorio.

**Evidencias:** 15–17.

### 8.6. P06 — Pruebas negativas de TLS

Se evaluaron tres escenarios incorrectos.

| ID | Escenario | Resultado observado |
|---|---|---|
| P06-A | Certificado autofirmado sin confianza explícita | SSLCertVerificationError: self-signed certificate |
| P06-B | Identidad de servidor incorrecta | SSLCertVerificationError: Hostname mismatch |
| P06-C | Solicitud HTTP sobre el puerto HTTPS | RemoteDisconnected |

Las dos primeras pruebas acreditan el rechazo del cliente ante certificados no confiables o identidades incorrectas.

La tercera acredita el cierre de una conexión HTTP sin TLS en el puerto HTTPS evaluado.

Los rechazos fueron esperados y no se consideran incidencias.

**Resultado:** tres de tres pruebas satisfactorias.

**Evidencias:** 18–20.

### 8.7. P07 — Pruebas automatizadas y controles de calidad

Se reprodujeron localmente los comandos definidos en `.github/workflows/python-ci.yml`.

```powershell
python -m pip check
python -m pytest tests/test_tls_local.py -v
python -m pytest -v
python -m ruff check .
python -m pytest --cov=cafeterias_api --cov-report=term-missing --cov-fail-under=60
python -m bandit -r src/cafeterias_api -ll -ii
python -m pip_audit --local
```

| Comprobación | Resultado |
|---|---|
| Consistencia de dependencias | Sin conflictos |
| Pruebas específicas TLS | 2 aprobadas |
| Pruebas generales | 422 aprobadas |
| Pruebas fallidas | 0 |
| Pruebas omitidas | 0 |
| Advertencias | 1 |
| Duración de pruebas generales | 11.38 segundos |
| Cobertura mínima requerida | 60 % |
| Cobertura obtenida | 94.16 % |
| Sentencias evaluadas | 2107 |
| Sentencias sin cobertura | 123 |
| Ruff | All checks passed |
| Bandit | Código de salida 0 |
| pip-audit | Código de salida 0 |

Las dos pruebas específicas de TLS están incluidas en el total de 422 pruebas generales.

#### Resultados de Bandit

| Indicador | Resultado |
|---|---:|
| Líneas analizadas | 5434 |
| Líneas omitidas mediante nosec | 0 |
| Hallazgos de severidad baja | 4 |
| Hallazgos de severidad media | 0 |
| Hallazgos de severidad alta | 0 |

Bandit aprobó los umbrales configurados en CI. Los cuatro hallazgos de severidad baja no fueron corregidos ni evaluados individualmente durante esta actividad.

#### Resultados de pip-audit

No se identificaron vulnerabilidades conocidas en las dependencias auditadas.

El paquete local `cafeterias-uaa-api (0.1.0)` no pudo ser auditado mediante PyPI.

#### Advertencia de compatibilidad

Durante pytest se registró una `StarletteDeprecationWarning` relacionada con el uso de httpx en Starlette TestClient.

La advertencia no provocó fallos.

No se modificaron las dependencias para evitar introducir cambios ajenos al alcance de SEG-08.

Los resultados corresponden a una ejecución local en Windows con Python 3.13.15. El workflow de GitHub Actions utiliza Ubuntu y Python 3.11, por lo que se requiere comprobar su ejecución independientemente.

**Resultado:** controles locales aprobados.

**Evidencias:** 21–28.

### 8.8. P08 — Preparación de Flutter y validación de CORS

Se revisaron los siguientes componentes sin modificarlos:

- `app_flutter/lib/main.dart`
- Repositorios de consumo de API de Flutter.
- `backend/src/cafeterias_api/security/cors.py`
- `backend/tests/test_cors_flutter.py`

Se confirmó que Flutter obtiene la dirección de la API mediante:

```dart
const String urlApi = String.fromEnvironment('URL_API');
```

Los cinco repositorios reciben dicha dirección:

- Catálogo.
- Autenticación.
- Administración.
- Pedidos.
- Foros.

Se identificó el uso de `package:http` en los repositorios.

La búsqueda realizada no encontró mecanismos explícitos de desactivación de la validación TLS en los archivos consultados.

#### Política CORS

FastAPI permite configurar los orígenes autorizados mediante:

```text
CAFETERIAS_CORS_ORIGINS
```

La política existente:

- Requiere orígenes explícitos.
- Rechaza el comodín `*`.
- Permite GET, POST, PUT, PATCH y DELETE.
- Permite las cabeceras Authorization y Content-Type.
- Mantiene deshabilitada la opción allow_credentials.

Las cuatro pruebas automatizadas de CORS existentes fueron aprobadas durante P07.

#### Validación dinámica de CORS sobre HTTPS

Se configuró temporalmente el siguiente origen:

```powershell
$env:CAFETERIAS_CORS_ORIGINS = "http://localhost:8080"
```

Se reinició Uvicorn utilizando HTTPS.

Posteriormente se ejecutaron las solicitudes preflight con curl, manteniendo la validación del certificado.

Los comandos siguientes se ejecutaron desde la raíz del repositorio.

**Origen autorizado:**

```powershell
curl.exe --max-time 15 --cacert backend/generated/tls/localhost-cert.pem -i -X OPTIONS "https://127.0.0.1:8443/health" -H "Origin: http://localhost:8080" -H "Access-Control-Request-Method: GET" -H "Access-Control-Request-Headers: authorization"
```

**Origen no autorizado:**

```powershell
curl.exe --max-time 15 --cacert backend/generated/tls/localhost-cert.pem -i -X OPTIONS "https://127.0.0.1:8443/health" -H "Origin: http://localhost:9090" -H "Access-Control-Request-Method: GET" -H "Access-Control-Request-Headers: authorization"
```

| Prueba | Resultado |
|---|---|
| Preflight desde origen autorizado | HTTP 200 OK |
| Access-Control-Allow-Origin autorizado | http://localhost:8080 |
| Preflight desde origen no autorizado | HTTP 400 Bad Request |
| Mensaje de rechazo | Disallowed CORS origin |
| Access-Control-Allow-Origin no autorizado | Ausente |
| Verificación HTTPS posterior | Correcta |

#### Incidencia INC-SEG08-01

Durante el primer intento de validación dinámica se produjo un timeout de lectura.

Las comprobaciones HTTPS posteriores presentaron un timeout durante la negociación TLS.

En la terminal del servidor se observó el registro de una solicitud OPTIONS con HTTP 200 y, posteriormente, un AssertionError de asyncio durante el apagado.

**Acciones realizadas:**

1. Detener Uvicorn.
2. Comprobar la liberación del puerto 8443.
3. Reiniciar Uvicorn con la configuración CORS y nivel de registro debug.
4. Repetir la verificación HTTPS.
5. Ejecutar las pruebas CORS mediante curl.
6. Comprobar nuevamente HTTPS después de las solicitudes preflight.

El servicio recuperó su funcionamiento y las pruebas posteriores fueron satisfactorias.

No fue necesario modificar código, regenerar certificados ni alterar la infraestructura.

La causa raíz del timeout no pudo confirmarse. El AssertionError se registra como un hallazgo asociado temporalmente a la incidencia, sin atribuirle causalidad.

**Resultado:** pruebas dinámicas de CORS aprobadas; servicio recuperado.

**Evidencias:** 29–46.

### 8.9. P09 — Conciliación final

Se detuvo Uvicorn correctamente y se eliminó la variable temporal de CORS.

```powershell
Remove-Item Env:CAFETERIAS_CORS_ORIGINS -ErrorAction SilentlyContinue
```

Se verificó:

- Liberación del puerto 8443.
- Permanencia en la rama feature/seg08-https-tls.
- Ausencia de modificaciones al código fuente.
- Exclusión del material criptográfico mediante Git.
- Conservación de las seis evidencias originales.
- Correspondencia de los hashes Git de las evidencias originales antes y después de su reubicación.

**Resultado:** satisfactorio.

**Evidencias:** 47–52.

## 9. Resumen de resultados

| Etapa | Descripción | Estado |
|---|---|---|
| P01 | Diagnóstico inicial | Satisfactorio |
| P02 | Generación y protección de certificados | Satisfactorio |
| P03 | Validación criptográfica | Satisfactorio |
| P04 | Ejecución HTTPS | Satisfactorio |
| P05 | Confianza e identidad TLS | Satisfactorio |
| P06 | Pruebas negativas | Satisfactorio |
| P07 | Pruebas automatizadas y calidad local | Satisfactorio |
| P08 | Preparación de Flutter y CORS | Satisfactorio después de recuperación |
| P09 | Conciliación final | Satisfactorio |

Las nueve etapas corresponden al alcance de la validación técnica local complementaria.

Su finalización no implica el cumplimiento completo de SEG-08.

## 10. Evidencias

Las evidencias se encuentran centralizadas en:

```text
docs/seguridad/evidencias/issue_20/
```

### 10.1. Evidencias originales

Se conservaron las seis imágenes correspondientes a la implementación original de Valeria Bernal Salcedo.

- [GitHub Actions original](evidencias/issue_20/seg08_actions.png)
- [Certificado original](evidencias/issue_20/seg08_certificado.png)
- [Auditoría original](evidencias/issue_20/seg08_pip_audit.png)
- [Pruebas originales](evidencias/issue_20/seg08_pruebas.png)
- [Uvicorn HTTPS original](evidencias/issue_20/seg08_uvicorn_https.png)
- [Verificación TLS original](evidencias/issue_20/seg08_verificacion_tls.png)

Las imágenes fueron reubicadas sin cambiar su contenido.

### 10.2. Evidencias complementarias

| Etapa | Rango de evidencias | Cantidad |
|---|---|---:|
| P01 | 01–03 | 3 |
| P02 | 04–08 | 5 |
| P03 | 09–10 | 2 |
| P04 | 11–14 | 4 |
| P05 | 15–17 | 3 |
| P06 | 18–20 | 3 |
| P07 | 21–28 | 8 |
| P08 | 29–46 | 18 |
| P09 | 47–52 | 6 |
| Total complementarias | 01–52 | 52 |
| Total originales y complementarias | | 58 |

Las 52 evidencias complementarias fueron clasificadas y renombradas sin modificar su contenido. Se verificó su integridad mediante SHA-256 durante el proceso de organización.

### 10.3. Evidencias representativas

- [Generación del certificado](evidencias/issue_20/issue20_04_p02_generacion_certificados.png)
- [Propiedades y vigencia](evidencias/issue_20/issue20_09_p03_propiedades_vigencia_certificado.png)
- [Correspondencia criptográfica](evidencias/issue_20/issue20_10_p03_correspondencia_certificado_llave.png)
- [Inicio de Uvicorn](evidencias/issue_20/issue20_11_p04_inicio_uvicorn_https.png)
- [HTTPS mediante localhost](evidencias/issue_20/issue20_15_p05_https_localhost.png)
- [HTTPS mediante IPv4](evidencias/issue_20/issue20_16_p05_https_ipv4.png)
- [Negociación TLS 1.3](evidencias/issue_20/issue20_17_p05_negociacion_tls13.png)
- [Rechazo de certificado no confiable](evidencias/issue_20/issue20_18_p06_certificado_no_confiable.png)
- [Rechazo de identidad incorrecta](evidencias/issue_20/issue20_19_p06_identidad_incorrecta.png)
- [Rechazo de HTTP sin TLS](evidencias/issue_20/issue20_20_p06_rechazo_http_sin_tls.png)
- [Pruebas generales](evidencias/issue_20/issue20_22_p07_pytest_general_resultado.png)
- [Cobertura](evidencias/issue_20/issue20_26_p07_cobertura_resultado.png)
- [Bandit](evidencias/issue_20/issue20_27_p07_bandit_resultado.png)
- [pip-audit](evidencias/issue_20/issue20_28_p07_pip_audit_codigos_salida.png)
- [Configuración de URL de Flutter](evidencias/issue_20/issue20_31_p08_flutter_url_api.png)
- [Incidencia de timeout](evidencias/issue_20/issue20_39_p08_inc01_timeout_lectura.png)
- [AssertionError durante apagado](evidencias/issue_20/issue20_40_p08_inc01_apagado_assertionerror.png)
- [Recuperación de HTTPS](evidencias/issue_20/issue20_43_p08_inc01_https_recuperado.png)
- [CORS autorizado](evidencias/issue_20/issue20_44_p08_cors_origen_autorizado_200.png)
- [CORS no autorizado](evidencias/issue_20/issue20_45_p08_cors_origen_no_autorizado_400.png)
- [Verificación HTTPS posterior](evidencias/issue_20/issue20_46_p08_https_verificacion_posterior.png)
- [Protección del material TLS](evidencias/issue_20/issue20_51_p09_proteccion_material_tls.png)
- [Integridad de evidencias originales](evidencias/issue_20/issue20_52_p09_integridad_evidencias_originales.png)

## 11. Instrucciones para integración con Flutter

### 11.1. Preparación local del backend

Cada integrante deberá generar sus propios archivos criptográficos para las pruebas realizadas en su computadora.

Desde `backend`:

```powershell
python scripts/generar_certificado_tls.py
```

Si se utilizan certificados existentes, deberá comprobarse previamente su vigencia.

Para Flutter Web se propone el puerto 8080:

```powershell
$env:CAFETERIAS_CORS_ORIGINS = "http://localhost:8080"
```

```powershell
python -m uvicorn cafeterias_api.main:app --host 127.0.0.1 --port 8443 --ssl-keyfile generated/tls/localhost-key.pem --ssl-certfile generated/tls/localhost-cert.pem
```

### 11.2. Flutter Web

Una vez configurada correctamente la confianza del certificado en el navegador, ejecutar desde `app_flutter`:

```powershell
flutter run -d chrome --web-hostname localhost --web-port 8080 --dart-define=URL_API=https://localhost:8443
```

El origen del cliente debe coincidir con el origen autorizado en CORS.

### 11.3. Flutter Windows

Una vez comprobada la confianza del certificado desde el cliente nativo:

```powershell
flutter run -d windows --dart-define=URL_API=https://localhost:8443
```

La configuración de confianza deberá verificarse según el comportamiento de la plataforma y del cliente HTTP utilizado.

### 11.4. Flutter Android

Para Android se requiere determinar una dirección de servidor accesible desde el emulador o dispositivo físico.

El certificado deberá incluir la identidad correspondiente a dicha dirección.

El certificado actual de localhost no debe reutilizarse para direcciones externas que no estén incluidas en sus SAN.

También deberá comprobarse la confianza del certificado desde Android.

### 11.5. Validaciones pendientes

- Establecer una conexión HTTPS real desde Flutter.
- Confirmar el consumo de endpoints y recepción de respuestas JSON.
- Verificar el funcionamiento de autenticación y consultas autorizadas.
- Comprobar la validación del certificado y de la identidad del servidor.
- Registrar evidencias del funcionamiento en las plataformas correspondientes.
- Validar las conexiones desde los dispositivos del entorno compartido.

No se deberá utilizar `badCertificateCallback` para aceptar indiscriminadamente certificados, desactivar la validación TLS ni compartir las llaves privadas.

Los comandos de Flutter son instrucciones propuestas y todavía no constituyen evidencias de ejecución satisfactoria.

### 11.6. Resultado de la integración con Flutter Web

**Responsable:** Valeria Paola Chávez Flores
**Fecha:** 2 de diciembre de 2026
**Equipo:** macOS (Apple Silicon), Chrome, Flutter 3.47.7.

Se siguió el procedimiento de las secciones 11.1 y 11.2 con un certificado generado localmente y la API conectada a PostgreSQL local.

1. `verificar_https.py` confirmó el certificado y la identidad TLS de `https://localhost:8443/health`.
2. Se agregó temporalmente el certificado de prueba como confiable, solo para SSL, en el llavero del usuario de macOS (`security add-trusted-cert -r trustRoot -p ssl -k ~/Library/Keychains/login.keychain-db`). No se desactivó la validación TLS en Flutter ni se usó `badCertificateCallback`.
3. Flutter Web se ejecutó con `--web-hostname localhost --web-port 8080 --dart-define=URL_API=https://localhost:8443`.

| Prueba | Resultado | Evidencia |
|---|---|---|
| Chrome acepta el certificado confiado explícitamente | Conexión segura | `issue20_flutter_01_certificado_confiable.png` |
| Catálogo (campus, cafeterías, establecimientos y productos) desde la API | Correcto | `issue20_flutter_02_catalogo_https.png` |
| Las peticiones de la app se dirigen a `https://localhost:8443` | Correcto | `issue20_flutter_03_peticion_https.png` |
| Consola sin errores de certificado ni de CORS | Correcto | `issue20_flutter_04_consola_sin_errores.png` |
| Inicio de sesión con usuario de prueba mediante HTTPS | Correcto | `issue20_flutter_05_login_https.png` |
| Sin la confianza explícita, Chrome rechaza el certificado | Rechazado (esperado) | `issue20_flutter_06_sin_confianza_rechazado.png` |

Al terminar, se eliminó el certificado del llavero mediante su huella SHA-1 (`security delete-certificate -Z`) y su ajuste de confianza (`security remove-trusted-cert`), y el navegador volvió a rechazarlo como no confiable.

La aplicación web se sirvió desde el servidor de desarrollo de Flutter en `http://localhost:8080`; la protección TLS evaluada corresponde a la comunicación con la API. La publicación de la app web con HTTPS forma parte de FL-38.

**Pendientes:** Flutter Windows (11.3), Flutter Android (11.4) y entorno compartido (sección 12).

## 12. Integración futura con Docker y entorno compartido

Para el entorno compartido se propone:

1. Ejecutar FastAPI dentro de un contenedor Docker.
2. Mantener el tráfico interno del backend en una red privada.
3. Configurar un proxy inverso con terminación TLS.
4. Utilizar un certificado válido para la dirección o dominio definitivo del servidor.
5. Configurar Flutter para consumir la API mediante HTTPS.
6. Establecer los orígenes CORS explícitamente autorizados.
7. Acordar la configuración de puertos, firewall y acceso desde los dispositivos.
8. Verificar la comunicación real y registrar las evidencias correspondientes.

Esta arquitectura continúa siendo una propuesta pendiente de validación por el equipo.

No se realizaron cambios en Docker, firewall ni almacenes de certificados durante la validación complementaria.

## 13. Limitaciones y pendientes

- La validación HTTPS se realizó exclusivamente en localhost.
- FastAPI se ejecutó en modo demostración, sin persistencia configurada.
- La comunicación HTTPS real desde Flutter se demostró en Flutter Web en localhost (sección 11.6); faltan Windows, Android y el entorno compartido.
- No se ha establecido la dirección definitiva del servidor compartido.
- La arquitectura con proxy inverso y terminación TLS continúa pendiente de implementación y validación.
- No se ha comprobado la comunicación cifrada desde dispositivos externos.
- La seguridad de las conexiones con PostgreSQL y MongoDB requiere comprobaciones independientes.
- Se registraron cuatro hallazgos de severidad baja en Bandit.
- El paquete local fue excluido de pip-audit.
- Se registró una advertencia de compatibilidad durante pytest.
- La causa raíz de la incidencia INC-SEG08-01 no fue confirmada.
- Está pendiente verificar la ejecución actualizada de GitHub Actions.
- Está pendiente la revisión independiente antes de integrar los cambios.

El issue #20 deberá permanecer abierto mientras no se acrediten los criterios de integración y revisión pendientes.

## 14. Conclusión

La implementación original de HTTPS/TLS fue reutilizada y validada satisfactoriamente mediante nueve etapas de comprobación local.

Se confirmó la generación y protección de certificados, la correspondencia criptográfica, el establecimiento de conexiones TLS 1.3, la verificación de identidad, el rechazo de conexiones incorrectas y el comportamiento de CORS sobre HTTPS.

Se aprobaron 422 pruebas automatizadas, con una cobertura de código del 94.16 %, además de los controles locales de Ruff, Bandit y pip-audit bajo sus respectivos alcances.

La validación complementaria proporciona una base técnica comprobada para continuar la integración segura entre Flutter y FastAPI.

El cumplimiento completo de SEG-08 requiere demostrar la comunicación HTTPS desde Flutter en el entorno compartido, verificar GitHub Actions y realizar la revisión independiente correspondiente.

## 15. Referencias

- Issue #20.
- Implementación original de SEG-08.
- `.github/workflows/python-ci.yml`.
- `backend/pyproject.toml`.
- Documentación oficial de FastAPI, Uvicorn y cryptography.
- Evidencias de implementación original y validación complementaria.
