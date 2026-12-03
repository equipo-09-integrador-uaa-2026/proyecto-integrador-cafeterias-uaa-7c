
# SEG-10 — Implementación y verificación de un túnel SSH cifrado

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA.  
**Materia:** Seguridad en Sistemas de Cómputo I.  
**Responsable de la implementación original:** Valeria Bernal Salcedo.  
**Responsable de la validación complementaria:** Vanessa Carolina Torres Rojas.  
**Fecha de implementación original:** 18 de noviembre de 2026.  
**Fecha de validación complementaria:** 2 de diciembre de 2026.  
**Issue:** #33.  
**Rama:** `feature/seg10-tunel-ssh`.  
**Estado:** Validación experimental local satisfactoria; integración entre nodos reales pendiente.

## 1. Objetivo

Implementar y verificar un túnel SSH cifrado que permita comunicar un cliente con un servicio autorizado mediante reenvío seguro de puertos.

El objetivo es establecer una base técnica reproducible para proteger las conexiones entre los futuros nodos del sistema Cafeterías UAA.

La validación complementaria busca:

- Reutilizar los controles de autenticación establecidos en SEG-09.
- Comprobar el establecimiento de un túnel SSH.
- Identificar los algoritmos criptográficos negociados.
- Restringir el reenvío TCP a un destino autorizado.
- Verificar la integridad de la información transmitida.
- Comprobar el rechazo de operaciones de reenvío no autorizadas.
- Finalizar el laboratorio sin afectar servicios existentes.

La práctica utiliza Windows y Ubuntu WSL2 dentro de una misma computadora. No constituye una implementación de VPN ni acredita comunicación cifrada entre servidores independientes.

## 2. Antecedentes de la implementación original

El 18 de noviembre de 2026, Valeria Bernal Salcedo realizó una demostración local de reenvío de puertos mediante SSH.

### 2.1. Entorno original

| Elemento | Configuración |
|---|---|
| Cliente | Windows, PowerShell y OpenSSH |
| Servidor SSH | Ubuntu 26.04.1 LTS mediante WSL2 |
| Usuario SSH | vaber |
| Dirección SSH | 127.0.0.1 |
| Puerto SSH | 2222 |
| Autenticación | Llave Ed25519 |
| Servicio de prueba | Servidor HTTP de Python |
| Puerto HTTP | 18765 |
| Puerto local reenviado | 18766 |
| Información | Datos ficticios |

### 2.2. Procedimiento original

Se creó un directorio de laboratorio:

```bash
mkdir -p ~/seg10-demo
```

Se generó contenido ficticio:

```bash
printf '{"proyecto":"Cafeterias UAA","prueba":"SEG-10","estado":"ok","datos":"sinteticos"}\n' > ~/seg10-demo/index.html
```

El servicio HTTP fue iniciado mediante:

```bash
python3 -m http.server 18765 \
    --bind 127.0.0.1 \
    --directory ~/seg10-demo
```

Desde Windows se estableció el túnel:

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

Se verificó la disponibilidad del puerto reenviado y la recuperación del contenido mediante solicitudes HTTP.

Después de cerrar el túnel mediante Ctrl+C, se comprobó que el puerto 18766 dejó de responder.

### 2.3. Resultados originales

La documentación original reportó:

- Servidor HTTP ficticio disponible.
- Establecimiento satisfactorio del túnel SSH.
- Autenticación mediante llave Ed25519.
- Disponibilidad del puerto reenviado.
- Recuperación satisfactoria de contenido JSON.
- Puerto reenviado inaccesible después del cierre.

No se realizó una captura independiente de paquetes ni se comprobó comunicación entre nodos reales.

### 2.4. Evidencias originales

Las cinco evidencias originales fueron conservadas íntegramente:

- [Servidor HTTP](evidencias/issue_33/seg10_servidor_http.png)
- [Establecimiento del túnel SSH](evidencias/issue_33/seg10_tunel_ssh.png)
- [Conexión exitosa](evidencias/issue_33/seg10_conexion_exitosa.png)
- [Respuesta JSON](evidencias/issue_33/seg10_respuesta_json.png)
- [Cierre del túnel](evidencias/issue_33/seg10_tunel_cerrado.png)

Las imágenes se reubicaron sin modificar su contenido ni sus nombres originales.

## 3. Validación complementaria

La validación complementaria se realizó reutilizando la instancia independiente de OpenSSH implementada durante SEG-09.

**Antecedentes:**

- Issue #24 — SEG-09.
- PR #154.
- DEC-041.
- `docs/seguridad/seg09_ssh_llaves.md`.

### 3.1. Entorno utilizado

| Elemento | Configuración |
|---|---|
| Cliente | Windows y PowerShell |
| Servidor | Ubuntu 24.04.2 LTS mediante WSL2 |
| Cliente OpenSSH | 9.5p2 |
| Servidor OpenSSH | 9.6p1 |
| Usuario Linux | vanessa |
| Python | 3.12.3 |
| curl | 8.5.0 |
| SSH original | Puerto 22 |
| SSH independiente | Puerto 2222 |
| Servicio HTTP ficticio | Puerto 18765 |
| Puerto local del túnel principal | 18766 |
| Puerto de prueba negativa local | 18767 |
| Puerto solicitado para prueba de reenvío remoto | 18768 |
| Autenticación | Ed25519 |

Las versiones de Windows, WSL y OpenSSH fueron documentadas previamente durante SEG-09.

### 3.2. Arquitectura

```mermaid
flowchart TD
    subgraph W[Windows]
        C[Cliente HTTP]
        T[Cliente OpenSSH]
        C -->|127.0.0.1:18766| T
    end

    subgraph U[Ubuntu WSL2]
        S[OpenSSH independiente 2222]
        P[Politica PermitOpen]
        H[HTTP ficticio 127.0.0.1:18765]
        A[Apache original puerto 80]

        S --> P
        P -->|Permitido| H
        P -.->|Reenvio rechazado| A
    end

    T -->|Transporte SSH cifrado| S
```

El cliente Windows consulta el puerto local 18766.

El cliente OpenSSH transmite las conexiones mediante el transporte SSH cifrado hacia la instancia del puerto 2222.

El servidor SSH establece la conexión con el servicio HTTP ficticio del puerto 18765.

El cifrado SSH protege el tramo comprendido entre el cliente y el servidor SSH. Las conexiones HTTP locales anteriores y posteriores a dicho tramo no utilizan TLS directamente.

## 4. P01 — Diagnóstico inicial

Se comprobó la disponibilidad de los puertos desde PowerShell:

```powershell
Get-NetTCPConnection -State Listen |
    Where-Object {
        $_.LocalPort -in @(22, 2222, 18765, 18766)
    } |
    Format-Table LocalAddress, LocalPort, State, OwningProcess
```

Se verificó la conservación de las llaves y la identidad del servidor:

```powershell
$llaveSEG09 = Join-Path $env:USERPROFILE ".ssh\seg09_uaa_ed25519"
$knownHostsSEG09 = Join-Path $env:USERPROFILE ".ssh\known_hosts_seg09"

Test-Path $llaveSEG09
Test-Path "$llaveSEG09.pub"
Test-Path $knownHostsSEG09

ssh-keygen -lf "$llaveSEG09.pub" -E sha256
ssh-keygen -lf "$knownHostsSEG09" -E sha256
```

Desde Ubuntu:

```bash
sudo ss -lntp |
grep -E 'State|:(22|2222|80|18765|18766)[[:space:]]'

systemctl is-active ssh.service ssh.socket apache2.service

python3 --version

curl --version | head -n 1
```

Se validó la configuración conservada de SEG-09:

```bash
sudo /usr/sbin/sshd -t -f /etc/ssh/sshd_config_seg09
```

### 4.1. Resultados

- Puertos 2222, 18765 y 18766 disponibles inicialmente.
- Llaves Ed25519 conservadas.
- Identidad del servidor conservada.
- Servicios SSH original y Apache activos.
- Herramientas Python y curl disponibles.
- Configuración de SEG-09 válida.
- Autenticación mediante contraseña deshabilitada.
- Reenvío TCP habilitado sin restricciones específicas de destino.

### 4.2. Evidencias

- [Puertos Windows iniciales](evidencias/issue_33/issue33_01_p01_puertos_windows_iniciales.png)
- [Llaves e identidad conservadas](evidencias/issue_33/issue33_02_p01_llaves_identidad_conservadas.png)
- [Servicios Linux iniciales](evidencias/issue_33/issue33_03_p01_servicios_linux_iniciales.png)
- [Configuración inicial SEG-09](evidencias/issue_33/issue33_04_p01_configuracion_seg09_inicial.png)

**Resultado P01:** satisfactorio.

## 5. P02 — Recuperación de SSH SEG-09

Se comprobaron los permisos y la huella de la llave pública autorizada:

```bash
stat -c '%a %U %G %n' \
    ~/.ssh \
    ~/.ssh/authorized_keys_seg09

ssh-keygen -lf ~/.ssh/authorized_keys_seg09 -E sha256
```

Se inició la instancia independiente conservada:

```bash
sudo /usr/sbin/sshd \
    -f /etc/ssh/sshd_config_seg09 \
    -E /var/log/sshd-seg09.log
```

Se identificó el proceso y su dirección de escucha:

```bash
pid_lab=$(sudo cat /run/sshd-seg09.pid)

sudo ps -p "$pid_lab" -o pid,ppid,user,args

sudo ss -lntp 'sport = :2222'
```

Desde Windows:

```powershell
Test-NetConnection 127.0.0.1 -Port 2222
```

Se comprobó la autenticación mediante:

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

Una vez establecida la conexión se verificaron la identidad del usuario y las variables SSH.

La sesión se cerró mediante `exit`.

### 5.1. Resultados

| Indicador | Resultado |
|---|---|
| Permisos de .ssh | 700 |
| Permisos de authorized_keys_seg09 | 600 |
| PID de la instancia independiente | 2811 |
| Dirección de escucha | 127.0.0.1:2222 |
| Conectividad Windows | Satisfactoria |
| Autenticación mediante llave | Satisfactoria |
| Validación estricta de identidad | Satisfactoria |
| Registro Accepted publickey | Confirmado |
| Cierre de sesión | Satisfactorio |

No fue necesario generar nuevas llaves ni instalar nuevamente OpenSSH.

### 5.2. Evidencias

- [Recuperación de SSH y PID](evidencias/issue_33/issue33_05_p02_recuperacion_sshd_pid_escucha.png)
- [Autenticación mediante llave reutilizada](evidencias/issue_33/issue33_06_p02_autenticacion_llave_reutilizada.png)
- [Registro de autenticación y cierre](evidencias/issue_33/issue33_07_p02_registro_autenticacion_cierre.png)

**Resultado P02:** satisfactorio.

## 6. P03 — Servicio HTTP ficticio

Se creó un directorio exclusivo de laboratorio:

```bash
mkdir -p ~/seg10-demo
```

Se preparó contenido sintético:

```bash
printf '%s\n' '{"proyecto":"Cafeterias UAA","prueba":"SEG-10","estado":"ok","datos":"sinteticos","validacion":"complementaria"}' > ~/seg10-demo/index.html
```

Se comprobó su contenido e integridad:

```bash
cat ~/seg10-demo/index.html

sha256sum ~/seg10-demo/index.html
```

El servidor HTTP se inició en una terminal independiente:

```bash
python3 -m http.server 18765 \
    --bind 127.0.0.1 \
    --directory ~/seg10-demo
```

Desde Ubuntu se verificó:

```bash
sudo ss -lntp 'sport = :18765'

curl -i http://127.0.0.1:18765/
```

### 6.1. Contenido utilizado

```json
{
  "proyecto": "Cafeterias UAA",
  "prueba": "SEG-10",
  "estado": "ok",
  "datos": "sinteticos",
  "validacion": "complementaria"
}
```

El archivo original, almacenado en una sola línea con salto de línea final, tenía un tamaño de 113 bytes.

Hash SHA-256:

```text
d464a9bf33abdff0494d44873a6f3cec58711d61f1edc2c1fec82ae3e4ae8242
```

### 6.2. Resultados

| Indicador | Resultado |
|---|---|
| PID del servicio HTTP | 2976 |
| Dirección de escucha | 127.0.0.1:18765 |
| Respuesta local | HTTP 200 |
| Tamaño del archivo | 113 bytes |
| Puerto 18765 desde Windows | Accesible |
| Puerto 18766 desde Windows | Inaccesible |

La disponibilidad del puerto 18765 desde Windows es compatible con los mecanismos de comunicación localhost proporcionados por WSL2.

Esta condición no acredita la existencia de un túnel SSH.

Por ello, se utilizó el puerto independiente 18766 y posteriormente se identificó el proceso propietario del reenvío.

### 6.3. Evidencias

- [Contenido sintético y SHA-256](evidencias/issue_33/issue33_08_p03_contenido_sintetico_sha256.png)
- [Servidor HTTP y respuesta local](evidencias/issue_33/issue33_09_p03_servidor_http_respuesta_local.png)
- [Conectividad antes del túnel](evidencias/issue_33/issue33_10_p03_conectividad_previa_tunel.png)

**Resultado P03:** satisfactorio.

## 7. P04 — Restricción de destinos del túnel

La configuración conservada de SEG-09 permitía reenvío TCP sin restricciones específicas de destino.

Se decidió limitar el reenvío SSH al servicio HTTP ficticio.

### 7.1. Respaldo de configuración

```bash
sudo cp -a --no-clobber \
    /etc/ssh/sshd_config_seg09 \
    /etc/ssh/sshd_config_seg09.pre_seg10.bak
```

Se verificó la igualdad de hashes:

```bash
sudo sha256sum \
    /etc/ssh/sshd_config_seg09 \
    /etc/ssh/sshd_config_seg09.pre_seg10.bak
```

Ambos archivos presentaron hashes coincidentes antes de aplicar los cambios.

### 7.2. Aplicación de restricciones

Después de inspeccionar las directivas existentes, se modificó:

```bash
sudo sed -i \
    's/^AllowTcpForwarding yes$/AllowTcpForwarding local/' \
    /etc/ssh/sshd_config_seg09
```

Se agregaron las restricciones:

```bash
printf '\n# Restricciones de reenvio SEG-10\nPermitOpen 127.0.0.1:18765\nPermitListen none\n' |
sudo tee -a /etc/ssh/sshd_config_seg09
```

Este procedimiento corresponde a la aplicación inicial de las directivas y no debe repetirse sin comprobar si ya existen.

### 7.3. Comparación de políticas

| Directiva | Antes | Después |
|---|---|---|
| AllowTcpForwarding | yes | local |
| PermitOpen | any | 127.0.0.1:18765 |
| PermitListen | any | none |
| GatewayPorts | no | no |
| PasswordAuthentication | no | no |
| AuthenticationMethods | publickey | publickey |

La configuración final permite únicamente reenvío local hacia el destino establecido.

La restricción corresponde a los mecanismos de reenvío TCP de OpenSSH. No constituye un aislamiento completo de las conexiones que puede realizar un usuario con acceso a una terminal remota.

### 7.4. Validación y recarga

```bash
sudo /usr/sbin/sshd -t -f /etc/ssh/sshd_config_seg09

echo "Codigo de salida: $?"
```

Se obtuvo código 0.

Se identificó el proceso independiente:

```bash
pid_lab=$(sudo cat /run/sshd-seg09.pid)

sudo ps -p "$pid_lab" -o pid,ppid,user,args
```

Después de verificar que correspondía exclusivamente al laboratorio, se aplicó la recarga:

```bash
sudo kill -HUP "$pid_lab"
```

Se comprobó la configuración efectiva:

```bash
sudo /usr/sbin/sshd -T -f /etc/ssh/sshd_config_seg09 |
grep -E '^(port|listenaddress|passwordauthentication|authenticationmethods|allowtcpforwarding|permitopen|permitlisten|gatewayports) '
```

### 7.5. Resultados

- Respaldo íntegro.
- Sintaxis válida.
- Reenvío local habilitado.
- Destino autorizado restringido al puerto 18765.
- Reenvío remoto deshabilitado.
- Recarga SIGHUP satisfactoria.
- PID 2811 conservado.
- SSH original y Apache activos.
- Servidor HTTP ficticio activo.

### 7.6. Evidencias

- [Respaldo de configuración](evidencias/issue_33/issue33_11_p04_respaldo_configuracion_sha256.png)
- [Diferencias de política](evidencias/issue_33/issue33_12_p04_diff_restricciones_reenvio.png)
- [Sintaxis y configuración efectiva](evidencias/issue_33/issue33_13_p04_sintaxis_politica_efectiva.png)
- [Recarga controlada](evidencias/issue_33/issue33_14_p04_recarga_sighup.png)

**Resultado P04:** satisfactorio.

## 8. P05 — Establecimiento del túnel SSH

Se comprobó que el puerto 18766 estaba disponible desde Windows.

En una terminal PowerShell independiente se ejecutó:

```powershell
ssh -v -N -T `
    -L 127.0.0.1:18766:127.0.0.1:18765 `
    -p 2222 `
    -i "$llaveSEG09" `
    -o "UserKnownHostsFile=$knownHostsSEG09" `
    -o StrictHostKeyChecking=yes `
    -o IdentitiesOnly=yes `
    -o PreferredAuthentications=publickey `
    -o PasswordAuthentication=no `
    -o KbdInteractiveAuthentication=no `
    -o ExitOnForwardFailure=yes `
    vanessa@127.0.0.1
```

### 8.1. Opciones principales

| Opción | Función |
|---|---|
| -v | Habilitar diagnóstico del cliente SSH |
| -N | No ejecutar comandos remotos |
| -T | No solicitar terminal remota |
| -L | Establecer reenvío local |
| StrictHostKeyChecking=yes | Exigir identidad conocida del servidor |
| IdentitiesOnly=yes | Limitar las identidades utilizadas |
| ExitOnForwardFailure=yes | Finalizar ante fallos al establecer el reenvío solicitado |

ExitOnForwardFailure no garantiza que el servicio de destino acepte cada conexión posterior.

### 8.2. Negociación criptográfica

Los mensajes de diagnóstico del cliente SSH permitieron identificar:

| Elemento | Resultado |
|---|---|
| Protocolo | SSH 2.0 |
| Intercambio de llaves | curve25519-sha256 |
| Identidad del servidor | Ed25519 |
| Cifrado cliente-servidor | chacha20-poly1305@openssh.com |
| Cifrado servidor-cliente | chacha20-poly1305@openssh.com |
| Autenticación | publickey |
| Identidad conocida | Verificada |

ChaCha20-Poly1305 proporciona cifrado autenticado para el transporte SSH.

La negociación criptográfica se verificó mediante registros del cliente. No se realizó una captura independiente de paquetes.

### 8.3. Identificación del proceso propietario

Desde otra terminal PowerShell:

```powershell
$tunel = Get-NetTCPConnection `
    -LocalPort 18766 `
    -State Listen

$tunel |
    Format-Table LocalAddress, LocalPort, State, OwningProcess

$tunel | ForEach-Object {
    Get-Process -Id $_.OwningProcess |
        Select-Object Id, ProcessName, Path
}
```

El proceso propietario del puerto 18766 correspondió a `ssh.exe`, con PID 96220.

Esto permitió distinguir el reenvío SSH de los mecanismos de comunicación localhost de WSL2.

### 8.4. Comprobación de conectividad

```powershell
Test-NetConnection 127.0.0.1 -Port 18766
```

Se obtuvo `TcpTestSucceeded : True`.

Desde Ubuntu:

```bash
sudo ss -ntp state established 'sport = :2222'

sudo tail -n 15 /var/log/sshd-seg09.log
```

Se comprobó la conexión establecida y el registro de autenticación mediante llave.

### 8.5. Evidencias

- [Negociación criptográfica](evidencias/issue_33/issue33_15_p05_negociacion_criptografica_tunel.png)
- [Puerto y proceso SSH propietario](evidencias/issue_33/issue33_16_p05_puerto_proceso_ssh_windows.png)
- [Conectividad del puerto reenviado](evidencias/issue_33/issue33_17_p05_conectividad_puerto_reenviado.png)
- [Conexión SSH y registro](evidencias/issue_33/issue33_18_p05_conexion_ssh_registro_servidor.png)

**Resultado P05:** satisfactorio.

## 9. P06 — Comunicación e integridad del contenido

### 9.1. Recuperación de información mediante el túnel

Desde PowerShell:

```powershell
$respuesta = Invoke-WebRequest `
    -Uri "http://127.0.0.1:18766/" `
    -UseBasicParsing

$respuesta |
    Select-Object StatusCode, StatusDescription, RawContentLength

$respuesta.Content

$respuesta.Content | ConvertFrom-Json | Format-List
```

Se obtuvo HTTP 200 y contenido sintético correcto.

### 9.2. Verificación de integridad SHA-256

Se descargó el contenido como archivo temporal, fuera del repositorio:

```powershell
$archivoRecibido = Join-Path $env:TEMP (
    "seg10_recibido_" + [guid]::NewGuid().ToString("N") + ".json"
)

curl.exe --fail --silent --show-error `
    --noproxy "*" `
    "http://127.0.0.1:18766/" `
    --output "$archivoRecibido"
```

Se obtuvo código de salida 0.

El hash original se consultó directamente desde Ubuntu:

```powershell
$hashEsperado = (
    (wsl -d Ubuntu -- sha256sum /home/vanessa/seg10-demo/index.html) -split '\s+'
)[0]
```

Se calculó el hash del archivo recibido:

```powershell
$hashRecibido = (
    Get-FileHash -Path "$archivoRecibido" -Algorithm SHA256
).Hash.ToLower()

[PSCustomObject]@{
    BytesRecibidos = (Get-Item $archivoRecibido).Length
    HashOriginal   = $hashEsperado
    HashRecibido   = $hashRecibido
    Integridad     = ($hashEsperado -eq $hashRecibido)
} | Format-List
```

### 9.3. Resultados de integridad

| Indicador | Resultado |
|---|---|
| Bytes originales | 113 |
| Bytes recibidos | 113 |
| Descarga mediante curl | Código 0 |
| Hash SHA-256 original y recibido | Coincidente |
| Comparación de integridad | True |

Hash verificado:

```text
d464a9bf33abdff0494d44873a6f3cec58711d61f1edc2c1fec82ae3e4ae8242
```

La comparación acredita que los bytes recibidos coincidieron con los del archivo de origen durante la prueba.

### 9.4. Solicitudes consecutivas

```powershell
$resultados = 1..5 | ForEach-Object {
    try {
        $r = Invoke-WebRequest `
            -Uri "http://127.0.0.1:18766/" `
            -UseBasicParsing `
            -TimeoutSec 5

        [PSCustomObject]@{
            Prueba = $_
            HTTP   = $r.StatusCode
            Bytes  = $r.RawContentLength
            Estado = "OK"
        }
    }
    catch {
        [PSCustomObject]@{
            Prueba = $_
            HTTP   = 0
            Bytes  = 0
            Estado = "ERROR"
        }
    }
}

$resultados | Format-Table -AutoSize
```

| Solicitud | Código HTTP | Bytes | Resultado |
|---|---:|---:|---|
| 1 | 200 | 113 | OK |
| 2 | 200 | 113 | OK |
| 3 | 200 | 113 | OK |
| 4 | 200 | 113 | OK |
| 5 | 200 | 113 | OK |

**Resultado: 5/5 solicitudes satisfactorias.**

La prueba corresponde a solicitudes consecutivas de baja carga y no constituye una evaluación de rendimiento o disponibilidad bajo concurrencia.

### 9.5. Registros de comunicación

En el cliente SSH se identificaron solicitudes de reenvío hacia 127.0.0.1:18765 y canales `direct-tcpip`.

En el servidor HTTP se observaron solicitudes GET satisfactorias.

### 9.6. Evidencias

- [Respuesta HTTP y JSON](evidencias/issue_33/issue33_19_p06_respuesta_http_json.png)
- [Integridad SHA-256](evidencias/issue_33/issue33_20_p06_integridad_sha256_corregida.png)
- [Cinco solicitudes consecutivas](evidencias/issue_33/issue33_21_p06_cinco_solicitudes_exitosas.png)
- [Canales direct-tcpip](evidencias/issue_33/issue33_22_p06_canales_direct_tcpip.png)
- [Registros HTTP del destino](evidencias/issue_33/issue33_23_p06_registros_http_destino.png)

**Resultado P06:** satisfactorio.

## 10. P07 — Pruebas negativas y controles de seguridad

Se verificaron experimentalmente las restricciones configuradas en P04.

Durante estas pruebas se mantuvo activo el túnel autorizado del puerto 18766.

### 10.1. Reenvío hacia un destino no autorizado

Se utilizó el puerto 80 del servidor Apache local como destino de prueba no permitido.

No se modificó el servicio Apache.

Desde PowerShell:

```powershell
ssh -v -N -T `
    -L 127.0.0.1:18767:127.0.0.1:80 `
    -p 2222 `
    -i "$llaveSEG09" `
    -o "UserKnownHostsFile=$knownHostsSEG09" `
    -o StrictHostKeyChecking=yes `
    -o IdentitiesOnly=yes `
    -o PreferredAuthentications=publickey `
    -o PasswordAuthentication=no `
    -o KbdInteractiveAuthentication=no `
    -o ExitOnForwardFailure=yes `
    vanessa@127.0.0.1
```

Desde una terminal de comprobaciones:

```powershell
curl.exe --verbose --max-time 5 --noproxy "*" `
    "http://127.0.0.1:18767/"
```

El intento fue rechazado durante la apertura del canal de reenvío.

El cliente SSH registró un rechazo administrativo:

```text
administratively prohibited
```

El establecimiento de un puerto local de escucha no implica que el servidor SSH permita el destino solicitado.

Después de la prueba se cerró el túnel temporal mediante Ctrl+C.

### 10.2. Reenvío remoto no autorizado

Desde PowerShell:

```powershell
ssh -v -N -T `
    -R 127.0.0.1:18768:127.0.0.1:18765 `
    -p 2222 `
    -i "$llaveSEG09" `
    -o "UserKnownHostsFile=$knownHostsSEG09" `
    -o StrictHostKeyChecking=yes `
    -o IdentitiesOnly=yes `
    -o PreferredAuthentications=publickey `
    -o PasswordAuthentication=no `
    -o KbdInteractiveAuthentication=no `
    -o ExitOnForwardFailure=yes `
    vanessa@127.0.0.1
```

Se comprobó el código de salida:

```powershell
Write-Host "Codigo de salida: $LASTEXITCODE"
```

El servidor rechazó la solicitud de reenvío remoto y el cliente finalizó con código 255.

### 10.3. Conservación del túnel autorizado

Después de realizar las pruebas negativas:

```powershell
$r = Invoke-WebRequest `
    -Uri "http://127.0.0.1:18766/" `
    -UseBasicParsing `
    -TimeoutSec 5

$r | Select-Object StatusCode, RawContentLength

$r.Content
```

Se obtuvo nuevamente HTTP 200 y 113 bytes.

### 10.4. Registros del servidor

Desde Ubuntu:

```bash
sudo tail -n 40 /var/log/sshd-seg09.log
```

```bash
sudo grep -Ei 'refused|denied|prohibited|forward|Accepted publickey' \
    /var/log/sshd-seg09.log | tail -n 20
```

Se identificaron los eventos de autenticación y rechazo de operaciones de reenvío.

### 10.5. Matriz de resultados

| Operación | Resultado esperado | Resultado observado |
|---|---|---|
| Reenvío local hacia 18765 | Permitido | Permitido |
| Reenvío local hacia 80 | Rechazado | Rechazado |
| Reenvío remoto | Rechazado | Rechazado |
| Túnel autorizado después de las pruebas | Operativo | HTTP 200 |

**Resultado de pruebas negativas: 2/2 satisfactorias.**

Las pruebas negativas utilizaron una identidad SSH autorizada, pero solicitaron operaciones de reenvío no permitidas.

Esto permite distinguir autenticación de autorización.

### 10.6. Evidencias

- [Solicitud hacia destino no autorizado](evidencias/issue_33/issue33_24_p07_solicitud_destino_no_autorizado.png)
- [Rechazo administrativo SSH](evidencias/issue_33/issue33_25_p07_rechazo_administrativo_ssh.png)
- [Rechazo de reenvío remoto](evidencias/issue_33/issue33_26_p07_rechazo_reenvio_remoto.png)
- [Conservación del túnel autorizado](evidencias/issue_33/issue33_27_p07_tunel_autorizado_conservado.png)
- [Registros de restricciones](evidencias/issue_33/issue33_28_p07_registros_servidor_restricciones.png)

**Resultado P07:** satisfactorio.

## 11. P08 — Cierre y conciliación final

### 11.1. Cierre del túnel principal

Se finalizó el cliente SSH mediante Ctrl+C.

Desde Windows se comprobó la ausencia de procesos de escucha en los puertos temporales:

```powershell
Get-NetTCPConnection -State Listen |
    Where-Object {
        $_.LocalPort -in @(18766, 18767, 18768)
    } |
    Format-Table LocalAddress, LocalPort, State, OwningProcess
```

Se verificó la conectividad:

```powershell
Test-NetConnection 127.0.0.1 -Port 18766

Test-NetConnection 127.0.0.1 -Port 18765
```

| Puerto | Resultado posterior al cierre |
|---|---|
| 18766 | False |
| 18765 | True |

El túnel dejó de responder mientras el servidor HTTP permanecía activo.

Esto demuestra la dependencia del puerto 18766 respecto al proceso SSH que proporcionaba el reenvío.

### 11.2. Cierre del servidor HTTP

Se detuvo el servidor HTTP ficticio mediante Ctrl+C.

Desde Ubuntu:

```bash
sudo ss -lntp 'sport = :18765'

sudo ss -ntp state established 'sport = :2222'
```

Se comprobó la ausencia de procesos de escucha HTTP y de conexiones SSH establecidas correspondientes al laboratorio.

### 11.3. Finalización de SSH independiente

```bash
pid_lab=$(sudo cat /run/sshd-seg09.pid)

sudo ps -p "$pid_lab" -o pid,ppid,user,args
```

Después de verificar la identidad del proceso:

```bash
sudo kill -TERM "$pid_lab"

echo "Codigo de salida: $?"
```

Se obtuvo código 0.

Se comprobó la liberación del puerto:

```bash
sudo ss -lntp 'sport = :2222'

sudo tail -n 10 /var/log/sshd-seg09.log
```

### 11.4. Conservación de servicios originales

```bash
systemctl is-active ssh.service ssh.socket apache2.service
```

Se conservaron los servicios originales activos.

| Puerto | Servicio | Estado final |
|---|---|---|
| 22 | SSH original | Activo |
| 80 | Apache original | Activo |
| 2222 | SSH independiente | Sin escucha |
| 18765 | HTTP ficticio | Sin escucha |
| 18766 | Túnel principal | Sin escucha |
| 18767 | Túnel de prueba | Sin escucha en Windows |
| 18768 | Reenvío remoto rechazado | Sin escucha observada |

### 11.5. Conservación de configuración y respaldos

Se validó nuevamente la configuración restrictiva:

```bash
sudo /usr/sbin/sshd -t -f /etc/ssh/sshd_config_seg09
```

También se verificó el respaldo previo a SEG-10:

```bash
sudo sha256sum /etc/ssh/sshd_config_seg09.pre_seg10.bak

sudo /usr/sbin/sshd -t \
    -f /etc/ssh/sshd_config_seg09.pre_seg10.bak
```

La configuración final y el respaldo conservaron una sintaxis válida.

Se mantuvieron las restricciones de reenvío configuradas durante SEG-10.

No se realizó una restauración experimental completa ni se volvió a habilitar el reenvío amplio.

### 11.6. Estado final de WSL2 y Docker

Se comprobó que Ubuntu y Docker Desktop permanecían en ejecución.

Se observó el contenedor cafeterias-dat12-n1r en estado saludable.

No se realizó una conciliación exhaustiva de todos los contenedores, volúmenes y redes Docker.

Se verificó la rama de trabajo `feature/seg10-tunel-ssh`.

### 11.7. Evidencias

- [Cierre del túnel y conectividad](evidencias/issue_33/issue33_29_p08_cierre_tunel_conectividad.png)
- [Cierre HTTP y ausencia de sesiones](evidencias/issue_33/issue33_30_p08_cierre_http_ausencia_sesiones.png)
- [Finalización controlada de SSH](evidencias/issue_33/issue33_31_p08_finalizacion_sshd_sigterm.png)
- [Servicios originales conservados](evidencias/issue_33/issue33_32_p08_servicios_originales_conservados.png)
- [Política final y respaldo](evidencias/issue_33/issue33_33_p08_politica_final_respaldo.png)
- [Estado Windows, WSL y Docker](evidencias/issue_33/issue33_34_p08_estado_windows_wsl_docker.png)
- [Rama y estado Git](evidencias/issue_33/issue33_35_p08_rama_git_final.png)

**Resultado P08:** satisfactorio.

## 12. Resumen de resultados

| ID | Etapa | Resultado |
|---|---|---|
| P01 | Diagnóstico inicial | Satisfactorio |
| P02 | Recuperación de SSH SEG-09 | Satisfactorio |
| P03 | Servicio HTTP ficticio | Satisfactorio |
| P04 | Restricción de destinos | Satisfactorio |
| P05 | Establecimiento del túnel | Satisfactorio |
| P06 | Comunicación e integridad | Satisfactorio |
| P07 | Pruebas negativas | Satisfactorio |
| P08 | Cierre y conciliación final | Satisfactorio |

**Resultado experimental general: 8/8 etapas satisfactorias.**

### 12.1. Indicadores

| Indicador | Resultado |
|---|---|
| Autenticación | Ed25519 |
| Identidad SSH | Verificada |
| Intercambio de llaves | curve25519-sha256 |
| Cifrado negociado | ChaCha20-Poly1305 |
| Destino autorizado | 127.0.0.1:18765 |
| Puerto local del túnel | 18766 |
| Proceso propietario identificado | ssh.exe |
| Solicitudes consecutivas exitosas | 5/5 |
| Pruebas negativas satisfactorias | 2/2 |
| Bytes originales y recibidos | 113 |
| Integridad SHA-256 | Coincidente |
| Reenvío remoto | Rechazado |
| Destino no autorizado | Rechazado |
| Túnel autorizado después de pruebas negativas | Operativo |
| Recargas de configuración | 1 |
| Cierre controlado | Satisfactorio |
| Evidencias complementarias seleccionadas | 35 |
| Evidencias originales conservadas | 5/5 |
| Total de evidencias | 40 |

## 13. Incidencias y correcciones

### INC-SEG10-01 — Bloqueo de terminal Ubuntu

Durante la preparación del laboratorio, una terminal Ubuntu dejó de responder.

Se abrió una nueva terminal directa mediante WSL2 y se comprobó que la instancia SSH independiente continuaba operativa.

No fue necesario reiniciar WSL ni Docker Desktop.

No se determinó la causa raíz del bloqueo de la terminal.

### INC-SEG10-02 — Error de transcripción de SHA-256

Durante la primera comparación de integridad se utilizó un hash esperado proporcionado por ChatGPT que omitía un carácter hexadecimal.

El hash esperado tenía 63 caracteres, mientras que el hash obtenido del archivo recibido tenía 64.

La primera comparación devolvió False.

La incidencia se resolvió obteniendo directamente el hash original mediante sha256sum desde Ubuntu, sin transcripción manual.

La nueva comparación devolvió True y confirmó la igualdad de los hashes.

No fue necesario reiniciar el túnel ni descargar nuevamente el archivo.

La discrepancia inicial no correspondió a una alteración demostrada del contenido.

### INC-SEG10-03 — Error en argumento de ps

Durante la identificación final del proceso SSH se utilizó accidentalmente un argumento incompleto en el comando ps.

Se corrigió la opción correspondiente a `args` y se verificó nuevamente la identidad del proceso antes de detenerlo.

La incidencia no afectó los servicios existentes ni los resultados experimentales.

### 13.4. Observaciones adicionales

Se observaron avisos no bloqueantes relacionados con sudo, actualizaciones de Ubuntu y el comportamiento de cp --no-clobber.

No impidieron completar las pruebas.

## 14. Evidencias y organización

Las evidencias se conservan en:

`docs/seguridad/evidencias/issue_33/`

### 14.1. Distribución

| Etapa | Numeración | Cantidad |
|---|---|---:|
| P01 | 01–04 | 4 |
| P02 | 05–07 | 3 |
| P03 | 08–10 | 3 |
| P04 | 11–14 | 4 |
| P05 | 15–18 | 4 |
| P06 | 19–23 | 5 |
| P07 | 24–28 | 5 |
| P08 | 29–35 | 7 |
| Total complementarias | 01–35 | 35 |

### 14.2. Selección

Se recibieron 45 capturas correspondientes a la validación complementaria.

Se seleccionaron 35 evidencias suficientes para respaldar los procedimientos y resultados.

Se omitieron diez capturas redundantes o correspondientes a comprobaciones intermedias ya respaldadas.

Las imágenes seleccionadas conservaron su contenido original y fueron renombradas conforme al formato:

`issue33_NN_pXX_descripcion.png`

### 14.3. Conservación de evidencias originales

Las cinco evidencias de la implementación original fueron reubicadas a la carpeta issue_33 sin modificar sus nombres.

Se compararon los hashes de objetos Git de los archivos originales y reubicados.

Las cinco verificaciones devolvieron True.

| Procedencia | Cantidad |
|---|---:|
| Implementación original | 5 |
| Validación complementaria | 35 |
| Total | 40 |

Las capturas deberán revisarse antes de su publicación para evitar incorporar secretos o información innecesariamente sensible.

## 15. Controles de seguridad

Los controles aplicados y comprobados fueron:

- Reutilización de llaves Ed25519 protegidas.
- Conservación de la llave privada fuera del repositorio.
- Verificación estricta de identidad del servidor SSH.
- Autenticación obligatoria mediante llave pública.
- Restricción de escucha a loopback.
- Uso de información completamente sintética.
- Respaldo previo a cambios de configuración.
- Validación de sintaxis antes de recargar.
- Reenvío TCP exclusivamente local.
- Restricción del destino mediante PermitOpen.
- Restricción del reenvío remoto mediante PermitListen.
- Negociación de transporte SSH cifrado y autenticado.
- Identificación del proceso propietario del puerto reenviado.
- Verificación de integridad del contenido.
- Rechazo de operaciones de reenvío no autorizadas.
- Finalización controlada del laboratorio.

No se modificó el código fuente de FastAPI o Flutter, ni las bases de datos PostgreSQL y MongoDB.

No se realizaron cambios en reglas de firewall, NAT o ACL.

## 16. Recuperación y reutilización

Se conservó la terminal directa de Ubuntu como vía alternativa de administración.

Ante una incidencia, se deberá comprobar la configuración mediante sshd -t antes de reiniciar o recargar la instancia independiente.

El respaldo previo a SEG-10 se conserva en:

`/etc/ssh/sshd_config_seg09.pre_seg10.bak`

Este respaldo corresponde a una política que permitía reenvío TCP amplio.

No debe restaurarse automáticamente sin evaluar sus implicaciones de seguridad.

El laboratorio puede reutilizarse validando e iniciando la configuración endurecida:

```bash
sudo /usr/sbin/sshd -t -f /etc/ssh/sshd_config_seg09
```

Después de confirmar que el puerto 2222 está disponible:

```bash
sudo /usr/sbin/sshd \
    -f /etc/ssh/sshd_config_seg09 \
    -E /var/log/sshd-seg09.log
```

La configuración conservada permite únicamente el reenvío local hacia 127.0.0.1:18765.

Cualquier cambio de destino requerirá revisar y validar nuevamente la política.

## 17. Limitaciones

- El laboratorio utiliza Windows y Ubuntu WSL2 dentro de una misma computadora.
- No se acredita comunicación cifrada entre nodos independientes.
- Un túnel SSH no equivale a una VPN de red completa.
- WSL2 proporciona mecanismos propios de comunicación localhost.
- El servicio HTTP no utiliza TLS directamente.
- No se realizó una captura independiente de paquetes.
- La integridad SHA-256 se verificó sobre el archivo sintético utilizado.
- Las cinco solicitudes consecutivas no constituyen una prueba de carga.
- No se midió latencia, rendimiento ni capacidad máxima del túnel.
- Las restricciones PermitOpen y PermitListen aplican al reenvío SSH, no a todas las operaciones de una cuenta con acceso a terminal.
- No se realizó una restauración experimental completa del respaldo.
- No se realizó una auditoría exhaustiva de Docker.
- No se configuraron reglas de firewall, NAT o ACL.
- No se verificó accesibilidad desde la LAN o Internet.
- No se acredita seguridad de producción.
- Permanece pendiente la revisión independiente de esta validación complementaria.
- Permanece pendiente verificar GitHub Actions sobre el nuevo PR.

## 18. Integración futura entre nodos

La infraestructura definitiva de Cafeterías UAA deberá evaluar las comunicaciones entre FastAPI, PostgreSQL, MongoDB y otros servicios autorizados.

Antes de implementar el mecanismo definitivo se requiere:

1. Identificar nodos, interfaces y subredes.
2. Identificar servicios y puertos que necesitan comunicación protegida.
3. Definir las identidades y permisos administrativos.
4. Seleccionar un túnel SSH para servicios puntuales o una VPN para enlaces permanentes entre redes.
5. Acordar las reglas de firewall, NAT y ACL.
6. Implementar el mecanismo seleccionado entre nodos reales.
7. Verificar cifrado, disponibilidad, identidad y restricciones.
8. Documentar resultados y procedimientos de recuperación.

La selección definitiva deberá acordarse entre los responsables de Seguridad, Ingeniería de Datos e infraestructura.

Los puertos y direcciones del laboratorio no deben trasladarse automáticamente al entorno definitivo.

## 19. Criterios de cumplimiento

### 19.1. Validación local

- [x] Reutilización de SSH SEG-09.
- [x] Autenticación mediante llave Ed25519.
- [x] Identidad del servidor verificada.
- [x] Servicio HTTP ficticio limitado a loopback.
- [x] Respaldo de configuración.
- [x] Restricción de destinos del reenvío.
- [x] Validación y recarga de configuración.
- [x] Túnel SSH establecido.
- [x] Negociación criptográfica identificada.
- [x] Proceso propietario identificado.
- [x] Recuperación de contenido mediante HTTP.
- [x] Integridad SHA-256 comprobada.
- [x] Cinco solicitudes consecutivas satisfactorias.
- [x] Rechazo de destino no autorizado.
- [x] Rechazo de reenvío remoto.
- [x] Conservación del túnel autorizado.
- [x] Cierre controlado.
- [x] Conservación de servicios originales.
- [x] Evidencias y documentación preparadas.

### 19.2. Integración y cumplimiento definitivo

- [ ] Registrar uso de IA.
- [ ] Incorporar decisión de diseño.
- [ ] Crear y vincular PR.
- [ ] Verificar GitHub Actions.
- [ ] Integrar cambios en main.
- [ ] Obtener revisión independiente.
- [ ] Identificar nodos y servicios definitivos.
- [ ] Seleccionar el mecanismo de comunicación protegida.
- [ ] Implementar y verificar tráfico cifrado entre nodos reales.
- [ ] Documentar evidencias de la infraestructura definitiva.

## 20. Uso de inteligencia artificial

ChatGPT apoyó:

- Revisión de la implementación original.
- Diseño de ocho etapas experimentales.
- Preparación de comandos PowerShell y Bash.
- Reutilización de la configuración de SEG-09.
- Diseño de restricciones de reenvío TCP.
- Interpretación de negociación criptográfica.
- Preparación de pruebas de integridad.
- Preparación de pruebas negativas.
- Interpretación de resultados.
- Identificación y corrección de incidencias.
- Selección y clasificación de evidencias.
- Elaboración de documentación técnica.

Durante la comprobación de SHA-256 se detectó y corrigió un error de transcripción introducido en una respuesta de ChatGPT.

La participante ejecutó directamente los procedimientos, verificó los resultados y recopiló las evidencias.

Las herramientas de IA no ejecutaron directamente operaciones sobre la infraestructura de la participante.

El uso de IA se registrará en `docs/bitacora_ia.md`.

## 21. Trazabilidad

**Issue:** #33 — SEG-10.

**Rama:** `feature/seg10-tunel-ssh`.

**Antecedente:** Issue #24 — SEG-09.

**PR antecedente:** #154.

**Decisión antecedente:** DEC-041.

**Documento técnico:** `docs/seguridad/seg10_tunel_ssh.md`.

**Evidencias:** `docs/seguridad/evidencias/issue_33/`.

**Bitácora IA:** `docs/bitacora_ia.md`.

**Registro de decisiones:** `docs/registro_decisiones.md`.

**Decisión complementaria SEG-10:** pendiente de registro.

**Pull Request complementario:** pendiente de creación.

## 22. Conclusión

La implementación original de SEG-10 demostró el funcionamiento de un túnel SSH local para comunicar Windows con un servicio HTTP ficticio en Ubuntu WSL2.

La validación complementaria confirmó la reproducibilidad del laboratorio y fortaleció la política de reenvío mediante restricciones de destino.

Se completaron ocho etapas experimentales satisfactorias.

Se verificó la autenticación mediante Ed25519, la negociación de ChaCha20-Poly1305, la recuperación de contenido mediante el túnel, cinco solicitudes consecutivas satisfactorias y la coincidencia SHA-256 de los 113 bytes transmitidos.

Las dos pruebas negativas confirmaron el rechazo de destinos no autorizados y del reenvío remoto.

El túnel autorizado permaneció operativo después de las pruebas negativas.

El laboratorio se finalizó de forma controlada, conservando los servicios originales y la configuración restrictiva.

Se seleccionaron 35 evidencias complementarias y se conservaron íntegramente cinco evidencias originales.

SEG-10 se considera validado experimentalmente dentro del alcance local.

El cumplimiento integral permanece pendiente hasta implementar y verificar la protección de comunicaciones entre nodos reales de la infraestructura Cafeterías UAA.
