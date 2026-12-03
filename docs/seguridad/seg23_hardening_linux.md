# SEG-23 — Endurecimiento de servidores Linux

**Proyecto:** Cafeterías UAA.
**Materia:** Seguridad en Sistemas de Cómputo.
**Responsable:** Valeria Bernal Salcedo.
**Fecha:** 03/12/2026.
**Issue:** #171.
**Rama:** `feature/seg23-seg24-hardening-ids`.
**Decisión técnica:** DEC-052.

## 1. Objetivo

Aplicar y verificar medidas de endurecimiento sobre Ubuntu WSL2 y el servidor FastAPI ejecutado mediante contenedores Linux.

El requisito comprende actualización de paquetes, revisión de servicios, cuentas con privilegios mínimos y configuraciones seguras.

## 2. Alcance

Se utilizaron exclusivamente entornos locales de desarrollo y datos sintéticos.

No se modificaron servidores institucionales ni los contenedores existentes de Ingeniería de Datos.

Se reutilizaron los antecedentes de SEG-09, SEG-10, SEG-11, SEG-22 y SEG-30.

## 3. Diagnóstico y actualización de Ubuntu

Se realizó un inventario del sistema operativo, servicios activos, puertos en escucha, cuentas privilegiadas y permisos de archivos sensibles.

Se ejecutó la revisión y actualización de paquetes mediante APT, siguiendo los procedimientos de diagnóstico, simulación y comprobación posterior.

Las capturas 01 a 05 contienen las comprobaciones correspondientes.

La cantidad exacta de paquetes actualizados y los posibles paquetes retenidos deben interpretarse conforme a dichas evidencias.

## 4. Endurecimiento de OpenSSH

Se identificó OpenSSH Server versión `1:10.2p1-2ubuntu3.8`.

Se conservó la configuración previa de SEG-09 y se instaló:

`/etc/ssh/sshd_config.d/00-00-seg23-hardening.conf`

La configuración versionada se encuentra en:

`docs/seguridad/configuraciones/seg23/00-00-seg23-hardening.conf`

Se establecieron restricciones de autenticación por contraseña, acceso directo como root, contraseñas vacías, intentos de autenticación, tiempo de autenticación, reenvío X11 y reenvío del agente SSH.

Se conservó la posibilidad de utilizar túneles SSH conforme a las necesidades de SEG-10.

### Resultados comprobados

| Comprobación | Resultado |
|---|---|
| Validación de sintaxis `sshd -t` | Sin errores |
| ssh.service | Inactivo |
| Inicio automático ssh.service | Deshabilitado |
| ssh.socket | Inactivo |
| Inicio automático ssh.socket | Deshabilitado |
| Puerto 2222 | Sin escucha |
| Configuración anterior SEG-09 | Conservada |

No fue posible recargar el servicio porque estaba detenido.

El intento de conexión produjo Connection refused. Este resultado acredita que no había un servicio SSH accesible en el puerto comprobado, pero no constituye una prueba de autenticación por llave ni de rechazo de contraseña.

Se conservaron las evidencias previas de SEG-09 como antecedente de autenticación segura. No se habilitó innecesariamente el servidor SSH.

## 5. Servicios y puertos

La revisión final identificó 13 unidades de servicio activas y 35 archivos de unidad habilitados.

Se conservaron los servicios de administración del sistema, resolución DNS, sincronización horaria, registro de eventos y actualizaciones automáticas.

| Puerto | Observación |
|---|---|
| TCP 8001 | FastAPI existente, publicado en loopback |
| TCP/UDP 53 | Resolución de nombres y componentes de WSL |
| UDP 323 | chronyd, interfaces loopback |
| TCP 2222 | Sin escucha |

No se realizaron cierres indiscriminados de servicios.

OpenSSH permaneció inactivo y deshabilitado.

## 6. Endurecimiento del servidor FastAPI

Se construyó la imagen `cafeterias-seg23-base:local` utilizando el Dockerfile existente del backend, basado en Python 3.11 slim Bookworm.

Posteriormente se construyó `cafeterias-seg23-api:local`, incorporando la ejecución de apt-get update y apt-get upgrade durante la construcción.

El Dockerfile complementario se encuentra en:

`docs/seguridad/configuraciones/seg23/Dockerfile`

Se creó la red Docker interna `seg23-24-net` y el contenedor `seg23-24-api`, sin publicar puertos al anfitrión.

FastAPI se ejecutó en modo demostración, sin configurar persistencia real.

## 7. Lista de hardening aplicado

| Control | Resultado observado | Clasificación |
|---|---|---|
| Inventario del sistema operativo | Revisado | Diagnóstico |
| Paquetes Ubuntu | Revisados y actualizados conforme a evidencias APT | Actualización |
| Paquetes de imagen Linux | Construcción con actualización satisfactoria | Aplicado |
| Servicios y puertos | Inventario y revisión realizados | Verificado |
| SSH inactivo y deshabilitado | Servicio y socket inactivos | Verificado |
| Configuración complementaria SSH | Archivo instalado y sintaxis válida | Aplicado |
| Cuentas y permisos Linux | Revisados conforme a capturas | Verificado |
| Usuario del contenedor | 10001:10001 | Control existente verificado |
| Root filesystem | Solo lectura | Aplicado |
| Modo privilegiado | False | Verificado |
| CapDrop | ALL | Aplicado |
| CapEff | 0000000000000000 | Verificado |
| NoNewPrivs | 1 | Aplicado y verificado |
| Límite de procesos | 128 | Aplicado |
| Límite de memoria | 536870912 bytes | Aplicado |
| Puertos publicados | Ninguno | Aplicado |
| Red Docker interna | seg23-24-net | Aplicado |
| Escritura en /app | Rechazada | Verificado |
| Escritura temporal en /tmp | Permitida | Verificado |
| Funcionamiento FastAPI | HTTP 200 en /health | Verificado |

Los resultados de UID, GID, CapEff y NoNewPrivs fueron comprobados directamente mediante `/proc/1/status`.

## 8. Pruebas funcionales

La consulta interna a /health produjo:

    {"estado":"ok","modo":"demostracion","persistencia":"no_configurada"}

Uvicorn inició correctamente y respondió HTTP 200.

La escritura en `/app/prueba_seg23` fue rechazada por el sistema de archivos de solo lectura.

La creación y eliminación de `/tmp/prueba_seg23` fue satisfactoria.

Estos resultados demuestran que las restricciones de ejecución se aplicaron sin impedir las operaciones legítimas evaluadas.

## 9. Verificaciones generales

- Ruff: All checks passed.
- pytest: 632 pruebas aprobadas.
- Fallos: 0.
- Advertencias: 1, correspondiente a Starlette TestClient.
- Cobertura general: 94.00 %.
- Instrucciones cubiertas: 2130 de 2266.
- Tiempo: 19.12 segundos.

No se modificaron módulos de producción del backend.

## 10. Finalización del laboratorio

Se detuvo el contenedor `seg23-24-api`, con código de salida 0.

El contenedor original `cafeterias-python-api-1` permaneció activo y saludable, publicado en 127.0.0.1:8001.

Se conservaron las configuraciones aplicadas a Ubuntu y los recursos Docker del laboratorio para futuras comprobaciones.

## 11. Limitaciones

- Ubuntu WSL2 es un entorno de desarrollo y no representa el servidor institucional definitivo.
- El hardening del contenedor no sustituye el endurecimiento del anfitrión.
- No se verificó una nueva autenticación SSH mediante llaves porque el servicio estaba detenido.
- La validación de sintaxis SSH no sustituye una prueba funcional de autenticación.
- La revisión no acredita que todos los servicios habilitados sean imprescindibles.
- Las actualizaciones deben revisarse periódicamente.
- El servidor de laboratorio utiliza datos DEMO y no conexiones reales a bases de datos.
- Los controles del contenedor deberán trasladarse y revalidarse en la configuración definitiva de despliegue.
- No se acredita ausencia absoluta de vulnerabilidades.

## 12. Evidencias

Directorio: `docs/seguridad/evidencias/issue_171/`.

| Archivo | Contenido |
|---|---|
| 01_entorno_linux.png | Entorno Linux |
| 02_servicios_puertos_antes.png | Diagnóstico inicial |
| 03_cuentas_permisos_antes.png | Cuentas y permisos |
| 04_paquetes_antes.png | Revisión de actualizaciones |
| 05_paquetes_despues.png | Resultado de actualización |
| 06_ssh_configuracion_antes.png | Configuración inicial |
| 07_ssh_configuracion_despues.png | Configuración complementaria |
| 08_validacion_estado_ssh.png | Sintaxis y estado de servicio/socket |
| 09_servicios_puertos_despues.png | Revisión final de servicios |
| 10_actualizacion_imagen_linux.png | Construcción de imagen |
| 11_fastapi_hardening_aplicado.png | Restricciones efectivas |
| 12_restricciones_escritura.png | Pruebas negativas y positivas |
| 19_limpieza_laboratorio.png | Estado final |
| 20_verificaciones_backend.png | Ruff, pytest y cobertura |

## 13. Conclusión

Se aplicaron medidas de endurecimiento al entorno Linux y a un contenedor independiente de FastAPI.

La lista de controles incluye actualización de paquetes, revisión de servicios, configuración SSH, ejecución sin privilegios de root, aislamiento, restricciones de escritura y límites de recursos.

Las pruebas funcionales y automatizadas fueron satisfactorias dentro del alcance de laboratorio.

**Estado:** Validado localmente; pendiente de integración del Issue #171.