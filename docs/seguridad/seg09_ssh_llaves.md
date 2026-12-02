
# SEG-09 — Configuración de SSH mediante autenticación con llaves

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA.

**Materia:** Seguridad en Sistemas de Cómputo I.

**Responsable de la implementación original:** Valeria Bernal Salcedo.

**Apoyo técnico y validación complementaria:** Vanessa Carolina Torres Rojas.

**Fecha de implementación original:** 18 de noviembre de 2026.

**Fecha de validación complementaria:** 2 de diciembre de 2026.

**Issue:** #24.

**Rama:** `feature/seg09-ssh-llaves`.

**Estado:** Implementación original y validación complementaria local satisfactorias. Aplicación en servidores definitivos pendiente.

## 1. Objetivo

Implementar y verificar un mecanismo seguro de administración remota mediante OpenSSH y autenticación con llaves criptográficas.

La actividad establece una base técnica para proteger los accesos administrativos a los servidores Linux que alojarán los servicios y contenedores del sistema Cafeterías UAA.

La validación complementaria busca:

- Reproducir los controles de seguridad de la implementación original.
- Comprobar la autenticación mediante llaves Ed25519.
- Validar la identidad criptográfica del servidor.
- Verificar la restricción de métodos de autenticación.
- Conservar una vía alternativa de recuperación.
- Comprobar el rechazo de conexiones no autorizadas.
- Conservar los servicios existentes.
- Preparar un entorno reutilizable para SEG-10.

## 2. Antecedentes de la implementación original

El 18 de noviembre de 2026, Valeria Bernal Salcedo realizó una demostración local de administración SSH mediante llaves en un entorno Windows y Ubuntu WSL2.

### 2.1. Entorno original

| Elemento | Configuración |
|---|---|
| Cliente | Windows, PowerShell y OpenSSH |
| Servidor | Ubuntu 26.04.1 LTS mediante WSL2 |
| Administrador de servicios | systemd |
| Servicio | OpenSSH Server |
| Usuario Linux | vaber |
| Dirección de escucha | 127.0.0.1 |
| Puerto SSH | 2222 |
| Tipo de llave | Ed25519 |
| Método de autenticación | Llave pública |

### 2.2. Configuración original

La implementación original utilizó el archivo:

`/etc/ssh/sshd_config.d/00-seg09-lab.conf`

Con las siguientes directivas:

```text
Port 2222
ListenAddress 127.0.0.1

PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
AuthenticationMethods publickey

PermitRootLogin no
```

La configuración fue validada mediante:

```bash
sudo /usr/sbin/sshd -t
```

El servidor se administró mediante systemd.

La llave pública fue incorporada al archivo authorized_keys, conservando permisos 700 para el directorio .ssh y 600 para el archivo de autorizaciones.

### 2.3. Resultados originales

La documentación original reportó:

- Instalación y funcionamiento de OpenSSH Server.
- Servicio restringido a localhost.
- Generación de llaves Ed25519.
- Autenticación satisfactoria mediante llave pública.
- Identificación del usuario autenticado.
- Rechazo de autenticación por contraseña.
- Desactivación del acceso directo como root.
- Disponibilidad de una vía alternativa de recuperación mediante WSL2.

La implementación original constituye una demostración local y no acredita la configuración de los servidores definitivos del proyecto.

### 2.4. Evidencias originales

Las cuatro evidencias originales fueron conservadas íntegramente durante la validación complementaria.

- [Servidor SSH original](evidencias/issue_24/seg09_servidor.png)
- [Configuración original](evidencias/issue_24/seg09_configuracion.png)
- [Acceso mediante llave](evidencias/issue_24/seg09_acceso_llave.png)
- [Rechazo de contraseña](evidencias/issue_24/seg09_rechazo_password.png)

Las imágenes fueron reubicadas a la carpeta issue_24 sin modificar sus nombres ni contenido.

## 3. Validación complementaria

La validación complementaria se realizó el 2 de diciembre de 2026 utilizando una computadora diferente a la empleada en la implementación original.

Se identificó que el entorno ya contaba con OpenSSH Server activo y archivos SSH utilizados anteriormente.

Por ello, se decidió implementar una instancia independiente de OpenSSH para SEG-09.

Esta decisión permite conservar la configuración anterior del sistema, evitando modificar directamente el servicio SSH existente y sus autorizaciones.

### 3.1. Entorno utilizado

| Elemento | Configuración |
|---|---|
| Sistema operativo anfitrión | Windows 10.0.26300.10075 |
| WSL | 2.5.7.0 |
| Distribución Linux | Ubuntu 24.04.2 LTS |
| Arquitectura | amd64 |
| Kernel | 6.6.87.1-microsoft-standard-WSL2 |
| Administrador de servicios | systemd |
| Cliente SSH Windows | OpenSSH 9.5p2 |
| Biblioteca criptográfica del cliente | LibreSSL 3.8.2 |
| Servidor SSH | OpenSSH 9.6p1 |
| Usuario Linux | vanessa |
| Dirección del laboratorio | 127.0.0.1 |
| Puerto SSH original | 22 |
| Puerto SSH SEG-09 | 2222 |
| Algoritmo de autenticación | Ed25519 |
| Infraestructura complementaria | Docker Desktop y Apache |

### 3.2. Arquitectura de laboratorio

La arquitectura utiliza dos instancias SSH independientes dentro del mismo entorno Ubuntu WSL2.

```mermaid
flowchart TD
    W[Windows - Cliente OpenSSH]
    K[Llave privada Ed25519]
    W --> K

    subgraph U[Ubuntu WSL2]
        S1[OpenSSH original - Puerto 22]
        A1[authorized_keys]
        S2[OpenSSH SEG-09 - Puerto 2222]
        A2[authorized_keys_seg09]
        C2[sshd_config_seg09]
        L2[sshd-seg09.log]

        S1 --> A1
        S2 --> A2
        S2 --> C2
        S2 --> L2
    end

    W -->|SSH mediante llave y validacion de identidad| S2
```

La instancia original conserva su configuración y archivos.

La instancia de SEG-09 utiliza una configuración, archivo de autorizaciones, PID y registro independientes.

Ambas instancias reutilizan la llave de identidad Ed25519 existente del servidor Ubuntu.

La separación es operativa y de configuración; no constituye aislamiento mediante máquinas virtuales independientes.

### 3.3. Alcance

Se utilizaron exclusivamente recursos locales autorizados.

No se configuraron servidores externos, conexiones públicas, reglas de firewall ni mecanismos de exposición hacia Internet.

No se modificaron las bases de datos ni la aplicación Flutter o FastAPI.

## 4. P01 — Diagnóstico del entorno

Desde Windows PowerShell se ejecutaron:

```powershell
wsl --version
wsl --list --verbose
ssh -V
Get-Command ssh, ssh-keygen
```

Se verificaron los puertos SSH existentes:

```powershell
Get-NetTCPConnection -State Listen |
    Where-Object { $_.LocalPort -in @(22, 2222) } |
    Format-Table LocalAddress, LocalPort, State, OwningProcess
```

Desde Ubuntu se comprobó el entorno mediante:

```bash
whoami
hostname
cat /etc/os-release
uname -r
ps -p 1 -o comm=
```

También se verificó OpenSSH Server:

```bash
command -v sshd
dpkg -l openssh-server
systemctl status ssh.service --no-pager
systemctl status ssh.socket --no-pager
sudo ss -lntp
```

### 4.1. Resultados

- Ubuntu WSL2 disponible y en ejecución.
- OpenSSH Server instalado.
- Servicio ssh.service activo.
- Unidad ssh.socket activa.
- Puerto 22 en escucha.
- Puerto 2222 sin escucha observada.
- Acceso administrativo mediante sudo disponible.
- Servicio Apache existente en el puerto 80.

En Windows se observaron publicaciones locales del puerto 22 mediante 127.0.0.1 y ::1.

En Ubuntu, SSH escuchaba en todas las interfaces IPv4 e IPv6.

Esta condición no demuestra por sí sola accesibilidad desde Internet.

### 4.2. Evidencias principales

- [Versiones WSL y OpenSSH](evidencias/issue_24/issue24_01_p01_versiones_wsl_openssh_windows.png)
- [Puertos iniciales Windows](evidencias/issue_24/issue24_02_p01_puertos_ssh_windows_iniciales.png)
- [Identificación Ubuntu](evidencias/issue_24/issue24_03_p01_identificacion_ubuntu_systemd.png)
- [Servicio y socket SSH](evidencias/issue_24/issue24_04_p01_openssh_server_servicio_socket.png)
- [Puertos iniciales Linux](evidencias/issue_24/issue24_05_p01_puertos_linux_iniciales.png)

**Resultado P01:** satisfactorio.

## 5. P02 — Diagnóstico de OpenSSH

Se revisó la configuración efectiva del servidor existente:

```bash
sudo /usr/sbin/sshd -T
```

Se inspeccionaron los archivos de configuración:

```bash
ls -la /etc/ssh/sshd_config.d/

sudo grep -nE '^[[:space:]]*[^#[:space:]]' \
    /etc/ssh/sshd_config
```

También se revisaron las unidades systemd:

```bash
systemctl cat ssh.socket
systemctl cat ssh.service
```

La sintaxis de la configuración original fue validada:

```bash
sudo /usr/sbin/sshd -t
echo "Codigo de salida: $?"
```

### 5.1. Configuración original observada

| Directiva | Valor |
|---|---|
| port | 22 |
| listenaddress IPv4 | 0.0.0.0:22 |
| listenaddress IPv6 | [::]:22 |
| pubkeyauthentication | yes |
| passwordauthentication | yes |
| kbdinteractiveauthentication | no |
| authenticationmethods | any |
| permitrootlogin | without-password |
| strictmodes | yes |
| allowtcpforwarding | yes |
| maxauthtries | 6 |
| loglevel | INFO |

Se comprobó que el directorio .ssh ya existía dentro de Ubuntu y contenía autorizaciones y llaves correspondientes a actividades anteriores.

No se inspeccionó el contenido de las llaves privadas existentes.

### 5.2. Decisión de conservación

Se decidió no modificar directamente el servicio original debido a que podía ser utilizado por otras actividades.

La instancia SEG-09 se configuraría mediante un archivo independiente y un puerto diferente.

### 5.3. Evidencias principales

- [Configuración efectiva original](evidencias/issue_24/issue24_06_p02_configuracion_efectiva_ssh_original.png)
- [Archivos y directivas existentes](evidencias/issue_24/issue24_07_p02_archivos_directivas_originales.png)
- [Unidades systemd](evidencias/issue_24/issue24_08_p02_unidades_systemd_ssh.png)
- [Validación de sintaxis](evidencias/issue_24/issue24_09_p02_sintaxis_configuracion_original.png)
- [Inventario SSH Linux](evidencias/issue_24/issue24_10_p02_inventario_ssh_linux.png)

**Resultado P02:** satisfactorio.

## 6. P03 — Generación y protección de llaves Ed25519

La generación se realizó desde Windows PowerShell.

Inicialmente se identificó que el directorio .ssh no existía en el perfil de Windows.

Se creó mediante:

```powershell
$directorioSSH = Join-Path $env:USERPROFILE ".ssh"

New-Item -ItemType Directory -Path $directorioSSH -Force

$llaveSEG09 = Join-Path $directorioSSH "seg09_uaa_ed25519"

Test-Path $llaveSEG09
Test-Path "$llaveSEG09.pub"
```

Después de comprobar que ambas rutas estaban disponibles, se generó el par de llaves:

```powershell
ssh-keygen -t ed25519 -a 100 `
    -C "cafeterias-uaa-seg09" `
    -f $llaveSEG09
```

La llave privada se protegió mediante una frase de contraseña.

### 6.1. Resultados

| Indicador | Resultado |
|---|---|
| Algoritmo | Ed25519 |
| Longitud reportada | 256 bits |
| Rondas KDF solicitadas | 100 |
| Archivo privado | seg09_uaa_ed25519 |
| Tamaño del archivo privado | 464 bytes |
| Archivo público | seg09_uaa_ed25519.pub |
| Tamaño del archivo público | 103 bytes |
| Frase de contraseña | Configurada |

La huella digital se verificó mediante:

```powershell
ssh-keygen -lf "$llaveSEG09.pub" -E sha256
```

Los permisos de la llave privada se inspeccionaron mediante:

```powershell
icacls "$llaveSEG09"
```

La ACL observada concedía acceso al usuario de Windows, administradores y SYSTEM.

No se modificaron dichos permisos.

La llave privada permaneció fuera del repositorio.

### 6.2. Evidencias principales

- [Generación Ed25519](evidencias/issue_24/issue24_14_p03_generacion_ed25519.png)
- [Archivos generados](evidencias/issue_24/issue24_15_p03_archivos_llave_generados.png)
- [Huella digital de usuario](evidencias/issue_24/issue24_16_p03_huella_sha256_usuario.png)
- [Permisos de llave privada](evidencias/issue_24/issue24_17_p03_permisos_llave_privada_windows.png)

**Resultado P03:** satisfactorio.

## 7. P04 — Autorización de llave pública

Se conservó el archivo original:

`~/.ssh/authorized_keys`

Antes de preparar el laboratorio se generó una copia de seguridad:

```bash
respaldo="$HOME/.ssh/authorized_keys.seg09.$(date +%Y%m%d_%H%M%S).bak"

cp -p ~/.ssh/authorized_keys "$respaldo"

sha256sum ~/.ssh/authorized_keys "$respaldo"
```

Se identificó la llave pública generada en Windows:

```bash
llave_publica="/mnt/c/Users/vanes/.ssh/seg09_uaa_ed25519.pub"

ssh-keygen -lf "$llave_publica" -E sha256
```

Se creó un archivo independiente para las autorizaciones de SEG-09:

```bash
archivo_lab="$HOME/.ssh/authorized_keys_seg09"

(
    umask 077
    set -o noclobber
    tr -d '\r' < "$llave_publica" > "$archivo_lab"
)

chmod 600 "$archivo_lab"
```

El procedimiento presupone que el archivo de destino no existe previamente.

La ruta de Windows corresponde al entorno utilizado y deberá adaptarse al reproducir el laboratorio en otra computadora.

### 7.1. Validaciones

```bash
stat -c '%a %U %G %n' ~/.ssh "$archivo_lab"

ssh-keygen -lf "$archivo_lab" -E sha256

wc -l "$archivo_lab"

cmp -s ~/.ssh/authorized_keys "$respaldo" \
    && echo "OK: archivo original conservado"
```

### 7.2. Resultados

| Indicador | Resultado |
|---|---|
| Respaldo de autorizaciones originales | Creado |
| Integridad SHA-256 del respaldo | Coincidente |
| Huella de llave pública Windows y Ubuntu | Coincidente |
| Archivo independiente | authorized_keys_seg09 |
| Permisos del directorio .ssh | 700 |
| Permisos del archivo independiente | 600 |
| Llaves autorizadas en SEG-09 | 1 |
| Archivo original conservado | Sí |
| Llave privada transferida | No |

El hash del archivo original y su respaldo fue:

```text
ca0214173676823fc3e29715b907c42e26af1a987f074deb98a1dbe88c2c4a1a
```

### 7.3. Evidencias principales

- [Respaldo e integridad](evidencias/issue_24/issue24_18_p04_respaldo_integridad_authorized_keys.png)
- [Huella digital Windows y Ubuntu](evidencias/issue_24/issue24_19_p04_huella_llave_publica_windows_ubuntu.png)
- [Autorización independiente](evidencias/issue_24/issue24_20_p04_creacion_autorizacion_independiente.png)
- [Permisos y cantidad de llaves](evidencias/issue_24/issue24_21_p04_permisos_huella_conteo_autorizacion.png)
- [Conservación de autorizaciones originales](evidencias/issue_24/issue24_22_p04_conservacion_authorized_keys_original.png)

**Resultado P04:** satisfactorio.

## 8. P05 — Preparación de instancia independiente y conexión SSH

Se comprobó la disponibilidad del puerto 2222 y de las rutas correspondientes a la configuración y PID del laboratorio.

```bash
sudo ss -lntp 'sport = :2222'
```

Se creó el archivo:

`/etc/ssh/sshd_config_seg09`

### 8.1. Configuración inicial

```text
# Cafeterias UAA - SEG-09
# Instancia independiente de laboratorio

Port 2222
AddressFamily inet
ListenAddress 127.0.0.1

PidFile /run/sshd-seg09.pid

HostKey /etc/ssh/ssh_host_ed25519_key

PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys_seg09

PasswordAuthentication yes
KbdInteractiveAuthentication no
AuthenticationMethods any

PermitRootLogin no
AllowUsers vanessa

StrictModes yes
UsePAM yes
MaxAuthTries 6

AllowTcpForwarding yes
X11Forwarding no
AllowAgentForwarding no
GatewayPorts no

LogLevel VERBOSE

Subsystem sftp internal-sftp
```

El usuario autorizado corresponde al entorno experimental y deberá adaptarse para otras instalaciones.

La autenticación mediante contraseña se conservó temporalmente durante esta etapa para comprobar primero la disponibilidad de acceso mediante llave.

### 8.2. Validación y arranque

```bash
sudo chmod 600 /etc/ssh/sshd_config_seg09

sudo /usr/sbin/sshd -t -f /etc/ssh/sshd_config_seg09

sudo /usr/sbin/sshd -T -f /etc/ssh/sshd_config_seg09
```

El servidor independiente se inició mediante:

```bash
sudo /usr/sbin/sshd \
    -f /etc/ssh/sshd_config_seg09 \
    -E /var/log/sshd-seg09.log
```

Se comprobó la identidad del proceso:

```bash
sudo cat /run/sshd-seg09.pid

sudo ps -p "$(sudo cat /run/sshd-seg09.pid)" \
    -o pid,ppid,user,args
```

También se verificó la interfaz de escucha:

```bash
sudo ss -lntp 'sport = :2222'
```

### 8.3. Identidad criptográfica

La huella del servidor fue consultada directamente desde Ubuntu:

```bash
sudo ssh-keygen \
    -lf /etc/ssh/ssh_host_ed25519_key.pub \
    -E sha256
```

Desde Windows se utilizaron las siguientes rutas:

```powershell
$llaveSEG09 = Join-Path $env:USERPROFILE ".ssh\seg09_uaa_ed25519"

$knownHostsSEG09 = Join-Path $env:USERPROFILE ".ssh\known_hosts_seg09"
```

La primera conexión se realizó mediante:

```powershell
ssh -p 2222 `
    -i "$llaveSEG09" `
    -o "UserKnownHostsFile=$knownHostsSEG09" `
    -o StrictHostKeyChecking=ask `
    -o IdentitiesOnly=yes `
    -o PreferredAuthentications=publickey `
    -o PasswordAuthentication=no `
    -o KbdInteractiveAuthentication=no `
    vanessa@127.0.0.1
```

La huella ofrecida por el servidor coincidió con la consultada previamente desde Ubuntu.

Después de verificarla, se incorporó al archivo known_hosts_seg09.

No se deshabilitó la comprobación de identidad del servidor.

### 8.4. Segunda conexión

La segunda conexión se realizó utilizando:

```powershell
ssh -p 2222 `
    -i "$llaveSEG09" `
    -o "UserKnownHostsFile=$knownHostsSEG09" `
    -o StrictHostKeyChecking=yes `
    -o IdentitiesOnly=yes `
    -o PreferredAuthentications=publickey `
    -o PasswordAuthentication=no `
    -o KbdInteractiveAuthentication=no `
    vanessa@127.0.0.1
```

Se comprobó la sesión mediante:

```bash
whoami
hostname
echo "$SSH_CONNECTION"
echo "$SSH_CLIENT"
tty
```

Desde la terminal directa de Ubuntu se verificaron las conexiones simultáneas:

```bash
sudo ss -ntp state established 'sport = :2222'

who

sudo tail -n 30 /var/log/sshd-seg09.log
```

### 8.5. Resultados

| Indicador | Resultado |
|---|---|
| Puerto disponible inicialmente | 2222 |
| Dirección de escucha | 127.0.0.1:2222 |
| PID inicial del laboratorio | 1681 |
| Identidad del servidor | Verificada |
| Primera conexión | Exitosa |
| Segunda conexión | Exitosa |
| Validación estricta de identidad | Exitosa |
| Sesiones simultáneas | 2 |
| Registros Accepted publickey | 2 |

Las conexiones fueron identificadas mediante los puertos de cliente 45680 y 40648.

Los registros del servidor acreditaron la autenticación mediante la llave Ed25519 autorizada.

### 8.6. Evidencias principales

- [Disponibilidad del puerto](evidencias/issue_24/issue24_23_p05_disponibilidad_puerto_rutas.png)
- [Configuración efectiva](evidencias/issue_24/issue24_25_p05_configuracion_efectiva_laboratorio.png)
- [Identidad del servidor](evidencias/issue_24/issue24_26_p05_huella_servidor_ed25519.png)
- [Inicio de instancia independiente](evidencias/issue_24/issue24_27_p05_inicio_instancia_pid.png)
- [Coexistencia de servidores SSH](evidencias/issue_24/issue24_28_p05_coexistencia_servidores_22_2222.png)
- [Primera conexión](evidencias/issue_24/issue24_30_p05_primera_conexion_identidad_servidor.png)
- [Segunda conexión](evidencias/issue_24/issue24_32_p05_segunda_conexion_identidad_estricta.png)
- [Sesiones simultáneas y registros](evidencias/issue_24/issue24_34_p05_sesiones_simultaneas_registros_publickey.png)

**Resultado P05:** satisfactorio.

## 9. P06 — Restricción de métodos de autenticación

Después de establecer dos conexiones mediante llave, se conservó la terminal directa de Ubuntu como mecanismo alternativo de recuperación.

Se respaldó la configuración inicial:

```bash
sudo cp -a --no-clobber \
    /etc/ssh/sshd_config_seg09 \
    /etc/ssh/sshd_config_seg09.bak
```

Se verificó la igualdad de los hashes SHA-256:

```bash
sudo sha256sum \
    /etc/ssh/sshd_config_seg09 \
    /etc/ssh/sshd_config_seg09.bak
```

El hash inicial y el respaldo coincidieron:

```text
c7736fdfe76f86b9ba9e28ef8e5e738a2d6240394ac392ef3e9b5264ff1f2d01
```

### 9.1. Aplicación de la política

```bash
sudo sed -i \
    -e 's/^PasswordAuthentication yes$/PasswordAuthentication no/' \
    -e 's/^AuthenticationMethods any$/AuthenticationMethods publickey/' \
    /etc/ssh/sshd_config_seg09
```

Se comprobaron las diferencias:

```bash
sudo diff -u \
    /etc/ssh/sshd_config_seg09.bak \
    /etc/ssh/sshd_config_seg09
```

Los únicos cambios observados fueron:

```diff
-PasswordAuthentication yes
+PasswordAuthentication no

-AuthenticationMethods any
+AuthenticationMethods publickey
```

### 9.2. Validación y recarga

```bash
sudo /usr/sbin/sshd -t -f /etc/ssh/sshd_config_seg09
```

Se obtuvo código de salida 0.

Después se identificó el proceso independiente:

```bash
pid_lab=$(sudo cat /run/sshd-seg09.pid)

sudo ps -p "$pid_lab" -o pid,ppid,user,args
```

Tras comprobar que correspondía al laboratorio SEG-09, se aplicó la recarga:

```bash
sudo kill -HUP "$pid_lab"
```

Se comprobó el resultado mediante:

```bash
sudo ss -lntp 'sport = :2222'

sudo tail -n 15 /var/log/sshd-seg09.log
```

### 9.3. Configuración efectiva final

| Directiva | Valor |
|---|---|
| port | 2222 |
| listenaddress | 127.0.0.1:2222 |
| pubkeyauthentication | yes |
| passwordauthentication | no |
| kbdinteractiveauthentication | no |
| authenticationmethods | publickey |
| permitrootlogin | no |
| allowusers | vanessa |
| strictmodes | yes |
| allowtcpforwarding | yes |
| loglevel | VERBOSE |

### 9.4. Resultados de recarga

| Indicador | Resultado |
|---|---|
| Sintaxis válida | Sí |
| Código de salida de SIGHUP | 0 |
| PID anterior | 1681 |
| PID posterior | 2005 |
| Puerto posterior a la recarga | 2222 |
| Sesiones anteriores conservadas | 2 |
| Servicio SSH original | Activo |
| Socket SSH original | Activo |

La instancia del puerto 22 conservó sus políticas originales.

No se reinició ssh.service ni ssh.socket.

### 9.5. Evidencias principales

- [Respaldo de configuración](evidencias/issue_24/issue24_36_p06_respaldo_configuracion_sha256.png)
- [Configuración endurecida](evidencias/issue_24/issue24_40_p06_configuracion_efectiva_endurecida.png)
- [Recarga SIGHUP](evidencias/issue_24/issue24_42_p06_recarga_sighup.png)
- [Registro de recarga](evidencias/issue_24/issue24_44_p06_registro_recarga_servidor.png)
- [Conservación del servicio original](evidencias/issue_24/issue24_45_p06_conservacion_ssh_original.png)
- [Diferencias de política](evidencias/issue_24/issue24_46_p06_diff_corregido_politica.png)

**Resultado P06:** satisfactorio.

## 10. P07 — Pruebas positivas y negativas

Las pruebas se realizaron después de aplicar la política restrictiva.

### 10.1. Conservación de conexiones anteriores

Desde Ubuntu:

```bash
sudo ss -ntp state established 'sport = :2222'

who
```

Se observaron las dos sesiones establecidas antes de la recarga.

### 10.2. Prueba positiva mediante llave autorizada

Se inició una nueva conexión desde PowerShell:

```powershell
ssh -p 2222 `
    -i "$llaveSEG09" `
    -o "UserKnownHostsFile=$knownHostsSEG09" `
    -o StrictHostKeyChecking=yes `
    -o IdentitiesOnly=yes `
    -o PreferredAuthentications=publickey `
    -o PasswordAuthentication=no `
    -o KbdInteractiveAuthentication=no `
    vanessa@127.0.0.1
```

La conexión fue exitosa.

Se verificó la sesión:

```bash
whoami
hostname
echo "$SSH_CONNECTION"
tty
```

La sesión correspondió al puerto de cliente 43712 y terminal pts/7.

Después se cerró mediante exit.

### 10.3. Prueba negativa de autenticación por contraseña

```powershell
ssh -p 2222 `
    -o "UserKnownHostsFile=$knownHostsSEG09" `
    -o StrictHostKeyChecking=yes `
    -o PubkeyAuthentication=no `
    -o PreferredAuthentications=password `
    -o PasswordAuthentication=yes `
    -o KbdInteractiveAuthentication=no `
    vanessa@127.0.0.1

Write-Host "Codigo de salida: $LASTEXITCODE"
```

Resultado:

```text
Permission denied (publickey).
Codigo de salida: 255
```

El servidor no ofreció autenticación mediante contraseña.

No fue necesario introducir la contraseña de Ubuntu.

### 10.4. Prueba negativa de autenticación interactiva

```powershell
ssh -p 2222 `
    -o "UserKnownHostsFile=$knownHostsSEG09" `
    -o StrictHostKeyChecking=yes `
    -o PubkeyAuthentication=no `
    -o PasswordAuthentication=no `
    -o KbdInteractiveAuthentication=yes `
    -o PreferredAuthentications=keyboard-interactive `
    vanessa@127.0.0.1

Write-Host "Codigo de salida: $LASTEXITCODE"
```

Resultado:

```text
Permission denied (publickey).
Codigo de salida: 255
```

### 10.5. Prueba negativa de acceso como root

```powershell
ssh -p 2222 `
    -i "$llaveSEG09" `
    -o "UserKnownHostsFile=$knownHostsSEG09" `
    -o StrictHostKeyChecking=yes `
    -o IdentitiesOnly=yes `
    -o PreferredAuthentications=publickey `
    -o PasswordAuthentication=no `
    -o KbdInteractiveAuthentication=no `
    root@127.0.0.1

Write-Host "Codigo de salida: $LASTEXITCODE"
```

Resultado:

```text
Permission denied (publickey).
Codigo de salida: 255
```

El registro del servidor indicó que root no estaba incluido en AllowUsers.

Adicionalmente, la configuración efectiva establece PermitRootLogin no.

La prueba confirma el rechazo conjunto de acceso como root, sin aislar experimentalmente el efecto individual de cada directiva.

### 10.6. Matriz de resultados

| ID | Comprobación | Resultado |
|---|---|---|
| P07.1 | Conservación de sesiones anteriores | Satisfactorio |
| P07.2 | Acceso mediante llave autorizada | Permitido |
| P07.3 | Autenticación por contraseña | Rechazada |
| P07.4 | Autenticación interactiva | Rechazada |
| P07.5 | Acceso directo root | Rechazado |
| P07.6 | Identificación de eventos en registros | Satisfactorio |

Se obtuvieron seis comprobaciones satisfactorias.

Las tres pruebas negativas devolvieron código 255.

### 10.7. Evidencias principales

- [Sesiones conservadas](evidencias/issue_24/issue24_47_p07_sesiones_conservadas_tras_recarga.png)
- [Conexión posterior al endurecimiento](evidencias/issue_24/issue24_48_p07_conexion_publickey_posterior_recarga.png)
- [Identificación de sesión](evidencias/issue_24/issue24_49_p07_identificacion_sesion_posterior_recarga.png)
- [Rechazo de contraseña](evidencias/issue_24/issue24_51_p07_rechazo_password_codigo_255.png)
- [Rechazo de autenticación interactiva](evidencias/issue_24/issue24_52_p07_rechazo_keyboard_interactive_codigo_255.png)
- [Rechazo de root](evidencias/issue_24/issue24_53_p07_rechazo_root_codigo_255.png)
- [Registros de autenticaciones y rechazos](evidencias/issue_24/issue24_54_p07_registros_autenticaciones_rechazos.png)

**Resultado P07:** satisfactorio.

## 11. P08 — Registros, seguridad y recuperación

### 11.1. Auditoría de eventos

Se consultó el archivo independiente:

`/var/log/sshd-seg09.log`

Mediante:

```bash
sudo grep -c 'Accepted publickey for' \
    /var/log/sshd-seg09.log

sudo grep -c 'Received SIGHUP' \
    /var/log/sshd-seg09.log

sudo grep -c 'not allowed because not listed in AllowUsers' \
    /var/log/sshd-seg09.log
```

### 11.2. Resultados observados

| Evento | Cantidad |
|---|---:|
| Autenticaciones exitosas mediante llave | 3 |
| Recargas SIGHUP | 1 |
| Rechazos de root mediante AllowUsers | 1 |

Dos autenticaciones exitosas ocurrieron antes del endurecimiento y una después.

Los otros dos intentos negativos se identificaron mediante sus resultados en el cliente y eventos de cierre durante la fase de autenticación.

No se presentaron como contraseñas incorrectas introducidas por el usuario.

### 11.3. Permisos de archivos

| Archivo o directorio | Permisos | Propietario |
|---|---|---|
| sshd_config_seg09 | 600 | root |
| sshd_config_seg09.bak | 600 | root |
| sshd-seg09.log | 600 | root |
| ~/.ssh | 700 | vanessa |
| authorized_keys | 600 | vanessa |
| authorized_keys_seg09 | 600 | vanessa |

### 11.4. Integridad y recuperación

Se comprobó nuevamente la igualdad entre el archivo de autorizaciones original y su respaldo.

Se verificó el hash de la configuración inicial respaldada y se validó su sintaxis:

```bash
sudo sha256sum /etc/ssh/sshd_config_seg09.bak

sudo /usr/sbin/sshd -t \
    -f /etc/ssh/sshd_config_seg09.bak
```

El respaldo permaneció íntegro y su validación devolvió código 0.

No se realizó una restauración experimental completa, debido a que implicaría volver a habilitar temporalmente la autenticación por contraseña.

Ante una incidencia futura deberá conservarse la terminal directa de WSL, identificar la instancia afectada y validar cualquier configuración antes de aplicarla.

No debe restaurarse el archivo de respaldo sin evaluar las políticas de seguridad que contiene.

### 11.5. Preparación para SEG-10

Se verificó la configuración de reenvío:

```bash
sudo /usr/sbin/sshd -T -f /etc/ssh/sshd_config_seg09 |
grep -E '^(allowtcpforwarding|gatewayports|permitopen|permitlisten|allowagentforwarding|x11forwarding|disableforwarding) '
```

| Directiva | Valor |
|---|---|
| allowtcpforwarding | yes |
| gatewayports | no |
| permitopen | any |
| permitlisten | any |
| allowagentforwarding | no |
| x11forwarding | no |
| disableforwarding | no |

El reenvío TCP permanece habilitado para reutilizar el laboratorio en SEG-10.

Las directivas permitopen y permitlisten no restringen actualmente los destinos del reenvío.

Estas condiciones deberán evaluarse durante la actividad posterior.

No se verificó experimentalmente un túnel SSH durante SEG-09.

### 11.6. Conservación de identidad del servidor

Desde Windows:

```powershell
ssh-keygen -lf "$knownHostsSEG09" -E sha256
```

La huella almacenada coincidió con la identidad Ed25519 verificada directamente en Ubuntu.

### 11.7. Evidencias principales

- [Conteo de eventos](evidencias/issue_24/issue24_55_p08_conteo_eventos_autenticacion.png)
- [Permisos de archivos](evidencias/issue_24/issue24_56_p08_permisos_configuracion_registros_autorizaciones.png)
- [Integridad de autorizaciones originales](evidencias/issue_24/issue24_57_p08_integridad_autorizaciones_originales.png)
- [Validación del respaldo](evidencias/issue_24/issue24_58_p08_integridad_sintaxis_respaldo.png)
- [Preparación para SEG-10](evidencias/issue_24/issue24_59_p08_configuracion_reenvio_tcp_seg10.png)
- [Identidad almacenada](evidencias/issue_24/issue24_60_p08_huella_servidor_known_hosts.png)

**Resultado P08:** satisfactorio.

## 12. P09 — Conciliación final del entorno

Se cerraron las sesiones SSH abiertas mediante exit.

Desde Ubuntu se comprobó la ausencia de conexiones establecidas:

```bash
sudo ss -ntp state established 'sport = :2222'

who
```

Se identificó nuevamente el proceso independiente:

```bash
pid_lab=$(sudo cat /run/sshd-seg09.pid)

sudo ps -p "$pid_lab" -o pid,ppid,user,args
```

Después de comprobar que correspondía a la instancia del laboratorio, se detuvo mediante:

```bash
sudo kill -TERM "$pid_lab"
```

El proceso correspondía al PID 2005.

Se obtuvo código de salida 0.

El registro mostró:

```text
Received signal 15; terminating.
```

### 12.1. Verificación desde Windows

```powershell
Test-NetConnection 127.0.0.1 -Port 2222
```

Resultado:

```text
TcpTestSucceeded : False
```

El puerto del laboratorio dejó de responder, como se esperaba.

### 12.2. Conservación de servicios anteriores

```bash
systemctl is-active ssh.service ssh.socket apache2.service

sudo ss -lntp
```

| Servicio | Estado final |
|---|---|
| SSH original | Activo |
| Socket SSH original | Activo |
| Apache | Activo |
| SSH SEG-09 | Detenido |
| Puerto 22 | En escucha |
| Puerto 80 | En escucha |
| Puerto 2222 | Sin escucha |

La configuración efectiva original de SSH conservó la autenticación por contraseña habilitada.

### 12.3. Conservación del laboratorio

Se validó nuevamente la configuración endurecida:

```bash
sudo /usr/sbin/sshd -t -f /etc/ssh/sshd_config_seg09
```

El resultado fue código 0.

Se conservaron:

- Configuración independiente endurecida.
- Llave privada de Windows.
- Llave pública.
- Archivo known_hosts_seg09.
- Archivo authorized_keys_seg09.
- Registros del laboratorio.
- Respaldos de configuración y autorizaciones.

### 12.4. Estado de Docker y Git

Se comprobó que Ubuntu y docker-desktop continuaban en ejecución.

El inventario final de contenedores activos mostró cafeterias-dat12-n1r en estado saludable.

No se realizó un inventario Docker inicial equivalente durante SEG-09, por lo que no se acredita la conservación exhaustiva de todos los contenedores.

Se verificó la rama feature/seg09-ssh-llaves y el directorio de trabajo limpio antes de incorporar las evidencias.

### 12.5. Evidencias principales

- [Ausencia de sesiones SSH](evidencias/issue_24/issue24_61_p09_ausencia_sesiones_ssh.png)
- [Identificación del proceso](evidencias/issue_24/issue24_62_p09_identificacion_pid_final.png)
- [Finalización controlada](evidencias/issue_24/issue24_63_p09_finalizacion_sigterm_registros.png)
- [Puerto inaccesible desde Windows](evidencias/issue_24/issue24_64_p09_puerto_2222_inaccesible_windows.png)
- [Conservación de servicios anteriores](evidencias/issue_24/issue24_65_p09_conservacion_ssh_apache_originales.png)
- [Configuración endurecida conservada](evidencias/issue_24/issue24_66_p09_configuracion_endurecida_conservada.png)
- [Estado final WSL y Docker](evidencias/issue_24/issue24_67_p09_estado_wsl_docker_final.png)
- [Estado final Git](evidencias/issue_24/issue24_68_p09_rama_estado_git_final.png)

**Resultado P09:** satisfactorio.

## 13. Resumen de resultados

### 13.1. Etapas experimentales

| ID | Etapa | Resultado | Evidencias nuevas |
|---|---|---|---|
| P01 | Diagnóstico del entorno | Satisfactorio | 01–05 |
| P02 | Diagnóstico de OpenSSH | Satisfactorio | 06–10 |
| P03 | Generación y protección de llaves | Satisfactorio | 11–17 |
| P04 | Autorización de llave pública | Satisfactorio | 18–22 |
| P05 | Conexiones SSH e identidad | Satisfactorio | 23–35 |
| P06 | Restricción de autenticación | Satisfactorio | 36–46 |
| P07 | Pruebas positivas y negativas | Satisfactorio | 47–54 |
| P08 | Registros, seguridad y recuperación | Satisfactorio | 55–60 |
| P09 | Conciliación final | Satisfactorio | 61–68 |

**Resultado experimental general: 9/9 etapas satisfactorias.**

### 13.2. Indicadores

| Indicador | Resultado |
|---|---|
| Instancias SSH coexistentes durante el laboratorio | 2 |
| Algoritmo de autenticación | Ed25519 |
| Llaves autorizadas para SEG-09 | 1 |
| Conexiones exitosas antes del endurecimiento | 2 |
| Conexiones exitosas después del endurecimiento | 1 |
| Autenticaciones exitosas totales | 3 |
| Pruebas negativas satisfactorias | 3/3 |
| Sesiones conservadas durante la recarga | 2/2 |
| Recargas de configuración | 1 |
| Respaldos verificados | 2/2 |
| Identidad del servidor | Verificada |
| Puerto liberado después del cierre | 2222 |
| Servicios originales conservados | SSH, socket SSH y Apache |
| Evidencias complementarias | 68 |
| Evidencias originales conservadas | 4/4 |
| Total de evidencias | 72 |

### 13.3. Comparación de políticas

| Control | SSH original | SSH SEG-09 final |
|---|---|---|
| Puerto | 22 | 2222 |
| Escucha IPv4 | Todas las interfaces | Loopback |
| Escucha IPv6 | Todas las interfaces | No configurada |
| Llave pública | Habilitada | Obligatoria |
| Contraseña | Habilitada | Deshabilitada |
| Autenticación interactiva | Deshabilitada | Deshabilitada |
| Métodos | any | publickey |
| Acceso root | without-password | no |
| Archivo de autorización | authorized_keys | authorized_keys_seg09 |
| Reenvío TCP | Habilitado | Habilitado |
| Nivel de registro | INFO | VERBOSE |

La política restrictiva corresponde únicamente a la instancia independiente de SEG-09.

## 14. Incidencias y correcciones

### INC-SEG09-01 — Directorio SSH Windows inexistente

Durante el inventario inicial se identificó que el directorio .ssh no existía en el perfil de Windows.

Get-ChildItem devolvió un error de ruta inexistente.

Se resolvió mediante la creación del directorio antes de generar las llaves.

Evidencias:

- [Diagnóstico inicial](evidencias/issue_24/issue24_11_p03_directorio_ssh_windows_ausente.png)
- [Creación del directorio](evidencias/issue_24/issue24_12_p03_creacion_directorio_ssh_windows.png)

### INC-SEG09-02 — Identificación de terminal incorrecta

Durante la comprobación inicial de variables SSH se ejecutaron los comandos desde la terminal directa WSL en lugar de una sesión SSH.

Por ello, SSH_CONNECTION y SSH_CLIENT aparecieron vacías.

La diferencia se identificó mediante los indicadores de terminal, las conexiones establecidas y los registros del servidor.

Las sesiones posteriores permitieron verificar correctamente SSH_CONNECTION.

Evidencias:

- [Terminal WSL directa](evidencias/issue_24/issue24_31_p05_diagnostico_terminal_wsl_directa.png)
- [Identificación de sesión SSH](evidencias/issue_24/issue24_33_p05_identificacion_segunda_sesion_ssh.png)
- [Conexiones simultáneas](evidencias/issue_24/issue24_34_p05_sesiones_simultaneas_registros_publickey.png)

No fue un fallo de autenticación SSH.

### INC-SEG09-03 — Comando diff duplicado

Durante la comprobación de diferencias de configuración se concatenó accidentalmente el comando diff.

La herramienta devolvió un error por argumentos adicionales.

El comando fue ejecutado nuevamente de forma correcta.

Se confirmó que únicamente se modificaron PasswordAuthentication y AuthenticationMethods.

Evidencias:

- [Comando duplicado](evidencias/issue_24/issue24_38_p06_incidencia_comando_diff_duplicado.png)
- [Comprobación corregida](evidencias/issue_24/issue24_46_p06_diff_corregido_politica.png)

### 14.4. Avisos no bloqueantes

Se registró un aviso de cp relacionado con el comportamiento de --no-clobber.

El respaldo fue creado y su integridad se comprobó correctamente.

Ubuntu mostró avisos relacionados con la consulta de actualizaciones y procesos zombie.

Estos avisos no impidieron las conexiones SSH.

No se investigaron ni modificaron componentes ajenos al alcance de SEG-09.

## 15. Evidencias y organización

Las evidencias se conservan en:

`docs/seguridad/evidencias/issue_24/`

### 15.1. Distribución

| Procedencia | Cantidad |
|---|---:|
| Implementación original | 4 |
| Validación complementaria | 68 |
| Total | 72 |

Las 68 capturas complementarias fueron clasificadas por etapa y renombradas.

La numeración utiliza el siguiente formato:

`issue24_NN_pXX_descripcion.png`

Se conservaron las capturas de resultados satisfactorios, preparación del entorno, incidencias y comprobaciones adicionales.

El número de imágenes no equivale al número de pruebas independientes.

### 15.2. Integridad

Las 68 evidencias complementarias conservaron sus hashes SHA-256 durante el proceso de renombramiento.

Las cuatro evidencias originales se reubicaron sin cambiar sus nombres.

Se compararon los hashes de objetos Git de las imágenes originales y reubicadas, obteniendo cuatro coincidencias satisfactorias.

No se modificó el contenido de las imágenes.

Antes de publicar las evidencias deberá realizarse una comprobación final para evitar incorporar contraseñas, llaves privadas u otros secretos.

## 16. Controles de seguridad y conservación

Se aplicaron los siguientes controles:

- Autenticación mediante llave Ed25519.
- Protección de llave privada mediante frase de contraseña.
- Almacenamiento de llave privada fuera del repositorio.
- Verificación de identidad del servidor.
- Archivo independiente de servidores conocidos.
- Comprobación estricta de identidad después de la primera conexión.
- Restricción de escucha del laboratorio a IPv4 loopback.
- Restricción del usuario autorizado.
- Desactivación de autenticación mediante contraseña.
- Desactivación de autenticación interactiva.
- Desactivación de acceso directo como root.
- Permisos restrictivos para configuración, autorizaciones y registros.
- Respaldo de archivos antes de realizar cambios.
- Validación de sintaxis antes de recargar.
- Conservación de conexiones SSH existentes durante la recarga.
- Conservación de una vía directa de recuperación.
- Terminación controlada del servidor independiente.

No se modificó directamente el servicio SSH original.

No se eliminaron las llaves o autorizaciones de actividades anteriores.

No se utilizaron credenciales reales de usuarios de Cafeterías UAA.

No se realizaron modificaciones sobre FastAPI, Flutter, PostgreSQL o MongoDB.

## 17. Limitaciones y riesgos pendientes

- El cliente Windows y el servidor Ubuntu WSL2 pertenecen a una misma computadora.
- No se verificó el acceso SSH desde un equipo externo autorizado.
- No se acredita administración remota de servidores definitivos.
- El servicio original del puerto 22 conserva su configuración anterior, incluyendo autenticación por contraseña.
- La escucha en todas las interfaces del servicio original requiere evaluación independiente según la arquitectura definitiva.
- No se realizó una restauración experimental completa del respaldo.
- No se realizaron pruebas de autenticación con una llave de usuario diferente no autorizada.
- La prueba de root verificó el efecto conjunto de las políticas configuradas.
- No se evaluaron mecanismos avanzados de detección de intentos repetidos.
- No se realizó una auditoría de vulnerabilidades de OpenSSH.
- No se modificaron reglas de firewall, NAT o ACL.
- No se comprobó la accesibilidad desde la LAN o Internet.
- El reenvío TCP continúa habilitado de forma amplia en el laboratorio.
- No se comprobó experimentalmente un túnel SSH.
- No se acredita aislamiento entre servidores físicos o virtuales independientes.
- No se acredita una conciliación exhaustiva de contenedores Docker.
- Permanece pendiente la revisión independiente correspondiente a esta validación complementaria.
- Permanece pendiente la nueva ejecución de GitHub Actions asociada al PR.

Los resultados se limitan al alcance experimental documentado.

## 18. Reutilización para SEG-10

La instancia independiente podrá reutilizarse durante la actividad SEG-10.

Antes de iniciar deberá comprobarse que el puerto 2222 está disponible.

La configuración deberá validarse mediante:

```bash
sudo /usr/sbin/sshd -t -f /etc/ssh/sshd_config_seg09
```

Si la validación es satisfactoria, podrá iniciarse mediante:

```bash
sudo /usr/sbin/sshd \
    -f /etc/ssh/sshd_config_seg09 \
    -E /var/log/sshd-seg09.log
```

La identidad del servidor deberá continuar verificándose mediante known_hosts_seg09.

No será necesario generar nuevamente las llaves si las existentes permanecen disponibles y protegidas.

Para SEG-10 deberá evaluarse:

- Reenvío local de puertos.
- Servicio de prueba autorizado.
- Restricciones de destinos del túnel.
- Identificación del proceso SSH.
- Verificación de establecimiento del túnel.
- Comprobación de la comunicación.
- Cierre controlado.
- Conservación de los servicios existentes.

La integración entre nodos independientes deberá comprobarse posteriormente.

## 19. Criterios de cumplimiento

### 19.1. Validación local

- [x] OpenSSH Server disponible.
- [x] Entorno Linux autorizado identificado.
- [x] Llaves Ed25519 generadas.
- [x] Llave privada protegida y fuera del repositorio.
- [x] Llave pública autorizada.
- [x] Permisos restrictivos comprobados.
- [x] Identidad del servidor verificada.
- [x] Dos conexiones mediante llave antes del endurecimiento.
- [x] Configuración respaldada.
- [x] Validación de sintaxis.
- [x] Recarga controlada.
- [x] Sesiones anteriores conservadas.
- [x] Nueva conexión mediante llave después del endurecimiento.
- [x] Autenticación por contraseña rechazada.
- [x] Autenticación interactiva rechazada.
- [x] Acceso directo root rechazado.
- [x] Eventos de autenticación registrados.
- [x] Integridad del respaldo comprobada.
- [x] Servicios originales conservados.
- [x] Finalización controlada del laboratorio.
- [x] Configuración conservada para SEG-10.
- [x] Documentación y evidencias complementarias preparadas.

### 19.2. Integración y cumplimiento definitivo

- [ ] Registrar trazabilidad complementaria en la bitácora IA.
- [ ] Incorporar decisión de diseño correspondiente.
- [ ] Publicar cambios y vincular PR.
- [ ] Verificar GitHub Actions.
- [ ] Realizar revisión independiente.
- [ ] Identificar servidores definitivos autorizados.
- [ ] Configurar SSH mediante llaves en dichos servidores.
- [ ] Verificar acceso desde equipos externos autorizados.
- [ ] Documentar evidencias de la infraestructura definitiva.

La validación local complementaria se considera satisfactoria.

El cumplimiento integral de SEG-09 permanece pendiente de la implementación y verificación en los servidores definitivos del proyecto.

## 20. Uso de inteligencia artificial

ChatGPT apoyó:

- Revisión de la implementación original.
- Diseño de las etapas experimentales.
- Preparación de comandos PowerShell y Bash.
- Interpretación de la configuración existente.
- Diseño de una instancia independiente.
- Preparación de controles de autenticación.
- Interpretación de resultados.
- Identificación y corrección de incidencias.
- Organización y renombramiento de evidencias.
- Elaboración de la documentación técnica.

La participante ejecutó las pruebas directamente en su computadora, verificó los resultados y recopiló las evidencias.

Las herramientas de IA no ejecutaron las operaciones directamente sobre la infraestructura de la participante.

El uso de IA deberá registrarse en docs/bitacora_ia.md.

## 21. Trazabilidad

**Issue:** #24 — SEG-09.

**Rama:** `feature/seg09-ssh-llaves`.

**Documento técnico:** `docs/seguridad/seg09_ssh_llaves.md`.

**Evidencias:** `docs/seguridad/evidencias/issue_24/`.

**Bitácora IA:** `docs/bitacora_ia.md`.

**Registro de decisiones:** `docs/registro_decisiones.md`.

**Actividad dependiente:** Issue #33 — SEG-10.

**Pull Request complementario:** pendiente de creación.

## 22. Conclusión

La implementación original de SEG-09 demostró la autenticación SSH mediante llaves Ed25519 en un laboratorio Windows y Ubuntu WSL2.

La validación complementaria confirmó la reproducibilidad de dichos controles en otra computadora y utilizó una instancia independiente para conservar los servicios existentes.

Se completaron nueve etapas experimentales satisfactorias.

Se verificaron tres autenticaciones exitosas mediante llave pública, tres pruebas negativas satisfactorias y la conservación de dos sesiones durante la recarga de configuración.

Se comprobó la integridad de dos respaldos, la conservación de las autorizaciones originales y la validación estricta de identidad del servidor.

El laboratorio fue detenido de forma controlada, conservando la configuración endurecida para SEG-10.

Se organizaron 68 evidencias complementarias y se conservaron las cuatro evidencias originales.

Los resultados respaldan el cumplimiento experimental local de SEG-09.

La aplicación en los servidores definitivos, la integración entre equipos independientes y la revisión final permanecen pendientes.
