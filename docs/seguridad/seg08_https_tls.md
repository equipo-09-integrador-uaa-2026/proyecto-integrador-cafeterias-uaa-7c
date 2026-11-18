# SEG-08 — Implementación y verificación de HTTPS/TLS

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA
**Materia:** Seguridad en Sistemas de Cómputo I
**Responsable:** Valeria Bernal Salcedo
**Fecha:** 17 de noviembre de 2026
**Issue:** #20
**Rama:** `feature/seg08-https-tls`
**Estado:** Prototipo local implementado; integración Flutter ↔ API pendiente.

## 1. Objetivo

Implementar una configuración inicial de HTTPS/TLS para proteger la comunicación con la API REST desarrollada en FastAPI.

La implementación permite generar certificados de demostración, iniciar el servidor mediante HTTPS y verificar la identidad del servidor utilizando un cliente Python.

El desarrollo constituye una base técnica reutilizable para el posterior despliegue del sistema en Docker.

## 2. Arquitectura del sistema

La arquitectura prevista por el equipo contempla los siguientes componentes:

- Flutter como aplicación compartida para Android, web y escritorio.
- FastAPI ejecutándose dentro de un contenedor Docker.
- PostgreSQL para los datos operativos distribuidos del sistema.
- MongoDB para información analítica.

Durante el desarrollo se utiliza una dirección local de la API. Para dispositivos externos se empleará la dirección del equipo servidor.

El despliegue definitivo mediante HTTPS todavía no tiene una dirección IP ni dominio asignado.

La integración funcional Flutter ↔ FastAPI continúa pendiente de pruebas.

### Propuesta de integración segura

Para el despliegue compartido se propone utilizar un proxy inverso con terminación TLS delante de FastAPI.

El cliente Flutter se conectaría mediante HTTPS al proxy, y este enviaría las solicitudes al servicio FastAPI dentro de una red privada de Docker.

Esta propuesta deberá validarse con el equipo antes del despliegue definitivo.

## 3. Implementación local

El desarrollo se realizó dentro del backend Python mediante los siguientes archivos:

| Archivo | Función |
|---|---|
| `backend/scripts/generar_certificado_tls.py` | Generar certificado autofirmado y llave privada |
| `backend/scripts/verificar_https.py` | Verificar una conexión HTTPS utilizando un certificado confiado explícitamente |
| `backend/tests/test_tls_local.py` | Comprobar las propiedades del certificado y evitar su sobrescritura |
| `backend/pyproject.toml` | Incluir la biblioteca cryptography |

Los archivos generados se almacenan en `backend/generated/tls/`, una ubicación excluida del control de versiones.

### Características del certificado

- Tipo: autofirmado para desarrollo local.
- Algoritmo de llave: RSA de 3072 bits.
- Firma: SHA-256.
- Vigencia: siete días.
- Nombres alternativos: `localhost` y `127.0.0.1`.
- Uso previsto: autenticación del servidor durante la demostración.

La llave privada se guarda sin contraseña para facilitar su utilización por Uvicorn en el entorno local controlado. No debe distribuirse ni reutilizarse en producción.

## 4. Procedimiento de ejecución

Los siguientes comandos se ejecutan desde la carpeta `backend`.

### Generación del certificado

```powershell
python scripts/generar_certificado_tls.py
```

Si los archivos ya existen, el script impide sobrescribirlos automáticamente.

### Inicio de FastAPI con HTTPS

```powershell
python -m uvicorn cafeterias_api.main:app --host 127.0.0.1 --port 8443 --ssl-keyfile generated/tls/localhost-key.pem --ssl-certfile generated/tls/localhost-cert.pem
```

### Verificación del servidor

En otra terminal:

```powershell
python scripts/verificar_https.py
```

El cliente establece un contexto TLS que confía expresamente en el certificado de prueba y mantiene la verificación de identidad del servidor.

La respuesta esperada del endpoint `/health` contiene el estado `ok`, el modo de demostración y la indicación de que la persistencia todavía no está configurada.

**Resultado de la prueba HTTPS local:** [REGISTRAR RESULTADO OBSERVADO Y CAPTURA].

## 5. Pruebas automatizadas

Se incorporaron dos pruebas adicionales:

1. Generación de los archivos de certificado y llave, comprobando los nombres alternativos.
2. Protección contra sobrescritura accidental de un certificado ya existente.

En la primera ejecución de GitHub Actions correspondiente al commit `5c4fbee` se obtuvieron los siguientes resultados:

| Comprobación | Resultado |
|---|---|
| pytest | 94 pruebas aprobadas |
| Cobertura | 98.06 % |
| Ruff | Aprobado |
| Bandit | Aprobado con los umbrales configurados |
| pip-audit | Fallido por vulnerabilidades en cryptography 46.0.7 |

Las pruebas TLS automatizadas comprueban el generador de certificados. La comunicación HTTPS de extremo a extremo se verifica por separado mediante el script `verificar_https.py`.

## 6. Hallazgo de seguridad y corrección

La primera auditoría del nuevo desarrollo identificó siete avisos de vulnerabilidad asociados a la dependencia `cryptography 46.0.7`.

La restricción original `cryptography>=44,<47` impedía actualizar a versiones corregidas.

Se propuso reemplazarla por `cryptography>=50.0.2,<51` y repetir la instalación y las comprobaciones de seguridad.

**Resultado de la auditoría posterior:** Certificado e identidad TLS verificados correctamente

La auditoría no debe considerarse aprobada hasta comprobar el resultado de pip-audit en GitHub Actions.

## 7. Protección del material criptográfico

Los certificados y llaves generados se guardan fuera de los archivos versionados, dentro de `backend/generated/tls/`.

La configuración `.gitignore` excluye este directorio.

Para comprobarlo se utiliza:

```powershell
git check-ignore -v backend/generated/tls/localhost-key.pem
git check-ignore -v backend/generated/tls/localhost-cert.pem
```

Estas exclusiones evitan incorporar accidentalmente los archivos mediante un `git add` normal, pero no sustituyen una política integral de protección de secretos.

## 8. Evidencias

Las capturas se almacenarán en `docs/seguridad/evidencias/`.

Se incluyen o se prepararán las siguientes evidencias:

- Generación del certificado de demostración.
- Inicio de Uvicorn con HTTPS.
- Verificación HTTPS con validación de certificado.
- Pruebas automatizadas y cobertura.
- Resultados de la auditoría de dependencias.
- Ejecución final de GitHub Actions.

Cada captura debe corresponder a una ejecución real.

## 9. Integración futura con Docker y Flutter

La configuración local utiliza Uvicorn con HTTPS en `127.0.0.1:8443`.

En el entorno compartido se propone:

1. Ejecutar FastAPI en un contenedor Docker.
2. Mantener el tráfico interno del backend en una red privada.
3. Configurar un proxy inverso para recibir solicitudes HTTPS.
4. Utilizar un certificado válido para la dirección o dominio definitivo del servidor.
5. Configurar Flutter para consumir los endpoints mediante HTTPS.
6. Comprobar la confianza en el certificado, las respuestas JSON y el funcionamiento desde los dispositivos de prueba.

No se utilizará el certificado autofirmado de localhost como certificado definitivo del servidor.

La configuración de red, los puertos y la terminación TLS deberán acordarse con las responsables de Flutter e Ingeniería de Datos.

## 10. Limitaciones y pendientes

- No existe todavía una dirección o dominio definitivo del servidor.
- La implementación Docker con terminación TLS aún no está configurada.
- No se ha demostrado la conexión real Flutter ↔ FastAPI mediante HTTPS.
- El certificado autofirmado es exclusivo del entorno local.
- No se ha probado la comunicación cifrada desde dispositivos externos.
- La seguridad de las conexiones con PostgreSQL y MongoDB requiere comprobaciones independientes.

## 11. Conclusión

Se desarrolló una base técnica para habilitar y verificar HTTPS/TLS en FastAPI mediante certificados digitales y pruebas automatizadas.

La implementación permite preparar el componente de seguridad de comunicaciones para la posterior integración del sistema.

El cumplimiento completo de SEG-08 requiere demostrar la conexión HTTPS desde Flutter hasta la API en el entorno compartido, con validación correcta del certificado y las evidencias correspondientes.

**Referencias:** Issue #20, documentación de Python CI y documentación oficial de FastAPI, Uvicorn y cryptography.