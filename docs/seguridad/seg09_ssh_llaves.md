# SEG-09 — Configuración de SSH mediante autenticación con llaves

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA
**Materia:** Seguridad en Sistemas de Cómputo I
**Responsable:** Valeria Bernal Salcedo
**Fecha:** 18 de noviembre de 2026
**Issue:** #24
**Rama:** `feature/seg09-ssh-llaves`
**Estado:** Configuración y pruebas locales realizadas satisfactoriamente en Ubuntu WSL2. Integración en el servidor definitivo pendiente.

## 1. Objetivo

Implementar un mecanismo seguro de administración remota utilizando OpenSSH y autenticación mediante llaves criptográficas, evitando el acceso SSH mediante contraseñas.

La práctica se desarrolla como base para proteger los servidores Linux que alojarán los contenedores Docker del sistema Cafeterías UAA.

## 2. Entorno utilizado

| Elemento | Configuración |
|---|---|
| Equipo cliente | Windows, PowerShell y cliente OpenSSH |
| Equipo servidor | Ubuntu 26.04.1 LTS mediante WSL2 |
| Administrador de servicios | systemd |
| Servicio | OpenSSH Server |
| Usuario Linux de prueba | vaber |
| Dirección de escucha | 127.0.0.1 |
| Puerto SSH | 2222 |
| Tipo de llave | Ed25519 |
| Método de autenticación | Llave pública |

El entorno utiliza Windows y Ubuntu en la misma computadora. La comunicación se limita al adaptador local y no expone SSH a la red externa.

## 3. Configuración del servidor OpenSSH

Se instaló el paquete `openssh-server` en Ubuntu y se comprobó su disponibilidad mediante:

```bash
dpkg -l openssh-server
```

Se utilizó systemd para administrar el servidor SSH.

La prueba se configuró mediante el archivo local:

`/etc/ssh/sshd_config.d/00-seg09-lab.conf`

La política del laboratorio contiene:

```text
Port 2222
ListenAddress 127.0.0.1

PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
AuthenticationMethods publickey

PermitRootLogin no
```

Esta configuración permite autenticación mediante llaves, deshabilita los métodos basados en contraseña e impide iniciar sesión directamente como root.

Antes de aplicar los cambios se verificó la sintaxis de la configuración:

```bash
sudo /usr/sbin/sshd -t
```

El servicio se administra con:

```bash
sudo systemctl status ssh.service --no-pager
sudo systemctl reload ssh.service
```

La comprobación del puerto mostró que OpenSSH escuchaba en `127.0.0.1:2222`.

## 4. Generación y autorización de las llaves

Desde PowerShell se generó un par de llaves Ed25519 mediante `ssh-keygen`, utilizando una frase de contraseña para proteger la llave privada.

La llave pública se autorizó en el archivo `~/.ssh/authorized_keys` del usuario Linux.

Se configuraron permisos restrictivos:

- Directorio `~/.ssh`: `700`.
- Archivo `authorized_keys`: `600`.

La llave privada permanece en Windows y no se incorpora al repositorio.

## 5. Prueba de acceso mediante llave pública

Desde PowerShell se ejecutó una conexión SSH utilizando el archivo de llave privada:

```powershell
ssh -p 2222 -i "$env:USERPROFILE\.ssh\seg09_uaa_ed25519" -o IdentitiesOnly=yes -o PreferredAuthentications=publickey -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no vaber@localhost
```

**Resultado observado:** conexión exitosa con Ubuntu 26.04.1 LTS.

Después de autenticarse mediante la llave, se ejecutó:

```bash
whoami
```

**Resultado:** `vaber`.

La conexión solicitó la frase de contraseña de la llave privada, no la contraseña de la cuenta Linux.

Esto demuestra que la autenticación por llave se encontraba operativa.

## 6. Prueba de rechazo de contraseña

Para comprobar que el servidor rechazaba la autenticación por contraseña, se ejecutó desde Windows:

```powershell
ssh -p 2222 -o PubkeyAuthentication=no -o PreferredAuthentications=password -o KbdInteractiveAuthentication=no vaber@localhost
```

**Resultado observado:**

```text
vaber@localhost: Permission denied (publickey).
```

El servidor rechazó la conexión porque el cliente no ofreció una llave pública válida.

Esta prueba confirma que, en el entorno evaluado, la autenticación por contraseña no estaba disponible.

## 7. Verificación de seguridad

| Control | Resultado |
|---|---|
| Servidor SSH activo | Verificado |
| Servicio limitado a localhost | Verificado |
| Autenticación mediante llave | Exitosa |
| Usuario Linux autenticado | Verificado |
| Rechazo de contraseña SSH | Verificado |
| Acceso directo de root | Deshabilitado en la configuración del laboratorio |
| Llave privada fuera del repositorio | Previsto; comprobar con Git antes del commit |
| Despliegue en servidor real | Pendiente |

Los resultados no implican que los futuros servidores del proyecto ya tengan aplicada esta configuración.

## 8. Recuperación ante errores

Antes de desactivar las contraseñas SSH, se conservó acceso directo a la terminal de Ubuntu mediante WSL2 y una copia de seguridad del archivo de configuración.

En caso de problemas, se puede restaurar la configuración previa:

```bash
sudo cp /etc/ssh/sshd_config.d/00-seg09-lab.conf.bak /etc/ssh/sshd_config.d/00-seg09-lab.conf
sudo /usr/sbin/sshd -t
sudo systemctl reload ssh.service
```

Este procedimiento corresponde al laboratorio local y requiere que exista previamente la copia `.bak`.

En servidores reales será obligatorio contar con una consola de recuperación o un método alternativo de administración antes de modificar SSH.

## 9. Evidencias

Las capturas se almacenan en `docs/seguridad/evidencias/` y muestran:

- Instalación y funcionamiento de OpenSSH Server.
- Servicio activo y puerto de escucha.
- Configuración de autenticación.
- Acceso exitoso mediante llave pública.
- Rechazo de autenticación mediante contraseña.

No se incluyen contraseñas ni llaves privadas.

## 10. Integración futura con la infraestructura

La arquitectura del proyecto contempla ejecutar FastAPI dentro de un contenedor Docker.

El control SSH debe aplicarse al servidor Linux que aloje Docker, no instalarse innecesariamente dentro del contenedor FastAPI.

Cuando el equipo disponga de su infraestructura definitiva será necesario:

1. Identificar los servidores Linux autorizados.
2. Generar o distribuir de forma segura las llaves públicas de las personas autorizadas.
3. Configurar permisos y cuentas administrativas.
4. Verificar el acceso mediante llaves desde equipos autorizados.
5. Restringir los accesos mediante firewall o VPN.
6. Deshabilitar los accesos SSH mediante contraseña después de asegurar una vía de recuperación.
7. Documentar las pruebas en los servidores reales.

La dirección `127.0.0.1` y el puerto `2222` corresponden únicamente al laboratorio.

## 11. Conclusión

Se implementó satisfactoriamente un servidor SSH en Ubuntu WSL2 con autenticación mediante llaves Ed25519.

Las pruebas realizadas demostraron que el acceso mediante llave pública funciona y que los intentos de autenticación por contraseña son rechazados.

Esta implementación constituye una base técnica para proteger los accesos administrativos a la infraestructura del proyecto.

La aplicación del control en los servidores definitivos permanece pendiente de coordinación con Ingeniería de Datos y de la disponibilidad de los nodos.

**Referencia:** Issue #24 — SEG-09.