# SEG-10 — Implementación y verificación de un túnel SSH cifrado

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA
**Materia:** Seguridad en Sistemas de Cómputo I
**Responsable:** Valeria Bernal Salcedo
**Fecha:** 18 de noviembre de 2026
**Issue:** #33
**Rama:** `feature/seg10-tunel-ssh`
**Estado:** Túnel SSH local probado satisfactoriamente; integración entre nodos reales pendiente.

## 1. Objetivo

Implementar y verificar un túnel SSH cifrado que permita comunicar un cliente con un servicio de prueba mediante reenvío seguro de puertos.

El objetivo es establecer una base técnica para proteger las conexiones entre los futuros nodos del sistema de cafeterías universitarias.

La práctica utiliza un laboratorio local formado por Windows y Ubuntu WSL2. No constituye todavía una implementación de VPN ni demuestra comunicación entre equipos remotos independientes.

## 2. Entorno utilizado

| Elemento | Configuración |
|---|---|
| Cliente | Windows, PowerShell y OpenSSH |
| Servidor SSH | Ubuntu 26.04.1 LTS mediante WSL2 |
| Usuario SSH | vaber |
| Dirección del servidor SSH | 127.0.0.1 |
| Puerto SSH | 2222 |
| Autenticación | Llave Ed25519 |
| Servicio de prueba | Servidor HTTP de Python |
| Puerto HTTP del servidor | 18765 |
| Puerto local del túnel | 18766 |
| Información utilizada | Datos ficticios |

La configuración SSH reutiliza el laboratorio de SEG-09, donde se comprobó el acceso mediante llaves y el rechazo de contraseñas.

## 3. Arquitectura de la demostración

El flujo de comunicación implementado es:

Windows → Puerto local 18766 → Túnel SSH cifrado → Ubuntu WSL2 → Servicio HTTP 18765.

El cliente Windows consulta `http://127.0.0.1:18766`, mientras que el servicio HTTP se encuentra en `127.0.0.1:18765` dentro de Ubuntu.

El cliente SSH establece el reenvío utilizando la conexión cifrada del protocolo SSH.

El servidor HTTP no utiliza TLS directamente. La protección del tramo reenviado se realiza mediante SSH.

## 4. Preparación del servicio de prueba

Se creó un directorio de laboratorio en Ubuntu:

```bash
mkdir -p ~/seg10-demo
```

Se generó un archivo de demostración con información ficticia:

```bash
printf '{"proyecto":"Cafeterias UAA","prueba":"SEG-10","estado":"ok","datos":"sinteticos"}\n' > ~/seg10-demo/index.html
```

El servidor HTTP se inició mediante:

```bash
python3 -m http.server 18765 --bind 127.0.0.1 --directory ~/seg10-demo
```

Se comprobó el funcionamiento del servicio desde Ubuntu:

```bash
curl http://127.0.0.1:18765/
```

El servidor quedó limitado a la interfaz local de Ubuntu y no se publicó en una interfaz de red externa.

## 5. Establecimiento del túnel SSH

Antes de crear el túnel, se comprobó desde PowerShell que el puerto local `18766` no estuviera ocupado:

```powershell
Test-NetConnection 127.0.0.1 -Port 18766
```

Posteriormente se estableció el reenvío utilizando autenticación mediante llave pública:

```powershell
ssh -N `
  -L 127.0.0.1:18766:127.0.0.1:18765 `
  -p 2222 `
  -i "$env:USERPROFILE\.ssh\seg09_uaa_ed25519" `
  -o IdentitiesOnly=yes `
  -o PreferredAuthentications=publickey `
  -o PasswordAuthentication=no `
  -o KbdInteractiveAuthentication=no `
  -o ExitOnForwardFailure=yes `
  vaber@localhost
```

La opción `-L` establece el reenvío local de puertos.

La opción `-N` mantiene la conexión SSH sin abrir una sesión de comandos remota.

La autenticación se realizó mediante la llave Ed25519 configurada durante SEG-09, sin utilizar la contraseña de la cuenta Linux.

## 6. Pruebas y resultados

### Prueba 1. Servicio HTTP disponible en Ubuntu

**Acción:** ejecutar `curl` sobre el puerto `18765` desde Ubuntu.

**Resultado informado:** el servicio respondió satisfactoriamente con los datos ficticios preparados.

### Prueba 2. Establecimiento del túnel

**Acción:** iniciar SSH con el reenvío del puerto `18766` hacia el servicio HTTP en Ubuntu.

**Resultado informado:** el túnel se estableció correctamente y permaneció activo durante las pruebas.

### Prueba 3. Disponibilidad del puerto reenviado

**Acción:**

```powershell
Test-NetConnection 127.0.0.1 -Port 18766
```

**Resultado observado:** `TcpTestSucceeded : True` con el túnel activo.

### Prueba 4. Consulta mediante el túnel

**Acción:**

```powershell
Invoke-WebRequest -Uri "http://127.0.0.1:18766/" -UseBasicParsing
```

**Resultado informado:** se recibió correctamente el contenido de demostración:

```json
{
  "proyecto": "Cafeterias UAA",
  "prueba": "SEG-10",
  "estado": "ok",
  "datos": "sinteticos"
}
```

Esto comprueba el funcionamiento del reenvío hacia el servicio de prueba.

### Prueba 5. Cierre del túnel

**Acción:** finalizar la conexión SSH mediante `Ctrl + C`.

Se comprobó nuevamente el puerto:

```powershell
Test-NetConnection 127.0.0.1 -Port 18766
```

**Resultado observado:** `TcpTestSucceeded : False`.

El puerto local dejó de responder después de cerrar el túnel.

## 7. Controles de seguridad

Se utilizaron las siguientes medidas:

- Autenticación SSH mediante llave Ed25519.
- Autenticación SSH por contraseña deshabilitada en el laboratorio de SEG-09.
- Reenvío limitado a `127.0.0.1`.
- Servicio HTTP de demostración limitado a loopback.
- Información completamente ficticia.
- Llave privada conservada exclusivamente en Windows.
- Ausencia de credenciales y archivos privados en el repositorio.

El cifrado del transporte reenviado es proporcionado por SSH. No se realizó una captura independiente de paquetes para analizar el contenido cifrado.

## 8. Alcance y limitaciones

La demostración utiliza Windows y Ubuntu WSL2 en la misma computadora.

Por ello, no se ha demostrado todavía comunicación cifrada entre dos servidores físicos o virtuales independientes del proyecto.

WSL2 puede proporcionar mecanismos propios de reenvío de puertos locales, por lo que las pruebas deben interpretarse como una verificación funcional del puerto reenviado y la conexión SSH configurada, no como una evaluación completa de aislamiento de red.

Un túnel SSH protege el transporte de conexiones específicas. No sustituye automáticamente una VPN destinada a conectar redes completas.

No se utilizaron PostgreSQL, MongoDB ni información real de los usuarios.

## 9. Evidencias

Las capturas de pantalla se conservan en `docs/seguridad/evidencias/`.

Se documentan:

- Inicio del servidor HTTP.
- Establecimiento del túnel SSH.
- Disponibilidad del puerto reenviado.
- Respuesta JSON obtenida a través del túnel.
- Cierre de la conexión SSH y puerto local inaccesible.

Las evidencias corresponden al entorno de laboratorio controlado.

## 10. Integración futura entre nodos

La arquitectura del proyecto contempla FastAPI, PostgreSQL y MongoDB distribuidos en servidores o contenedores.

Cuando el equipo disponga de los nodos definitivos, será necesario:

1. Identificar las máquinas, interfaces y servicios que deban comunicarse.
2. Definir cuáles conexiones requieren protección.
3. Determinar si resulta más adecuado utilizar túneles SSH específicos o una VPN como WireGuard.
4. Configurar las reglas de firewall y control de acceso.
5. Implementar el mecanismo seleccionado entre nodos reales.
6. Verificar establecimiento, cifrado, disponibilidad y restricciones de acceso.
7. Registrar capturas y resultados reproducibles.

No deben utilizarse las direcciones y puertos del laboratorio como configuración definitiva sin revisar la infraestructura real.

## 11. Recuperación y finalización del laboratorio

El túnel se cierra finalizando el proceso SSH desde PowerShell mediante `Ctrl + C`.

El servicio HTTP de prueba puede detenerse en Ubuntu mediante `Ctrl + C`.

No se requiere eliminar la configuración de SSH utilizada en SEG-09, ya que constituye un laboratorio independiente de administración segura.

No se instalaron servicios VPN persistentes ni se modificaron las rutas de red del sistema.

## 12. Conclusión

Se desarrolló una demostración local satisfactoria de reenvío de puertos mediante un túnel SSH autenticado con llaves criptográficas.

Las pruebas confirmaron que el cliente pudo consultar un servicio HTTP ficticio a través del puerto reenviado y que dicho puerto dejó de estar disponible después de finalizar el túnel.

Este avance constituye una base técnica reproducible para SEG-10.

El cumplimiento integral del requisito permanece pendiente hasta implementar y verificar la protección de comunicaciones entre nodos reales de la infraestructura del proyecto.

**Referencia:** Issue #33 — SEG-10.