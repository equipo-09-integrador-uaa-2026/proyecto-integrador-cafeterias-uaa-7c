
# SEG-11 — Configuración y verificación de firewall

## 1. Información general

| Campo | Descripción |
|---|---|
| Proyecto | Sistema de Cafeterías UAA |
| Materia | Seguridad en Sistemas de Cómputo I |
| Rúbrica | SEG-11 |
| Categoría | Red |
| Bloque | Bloque 3 — Redes y comunicaciones |
| Entrega original | Segunda (18/11/2026) |
| Fecha de implementación y validación | 02/12/2026 |
| Responsable | Vanessa Carolina Torres Rojas (@carii-tr) |
| Issue | #160 |
| Rama | `feature/seg11-firewall` |
| Pull Request | #163 — integrado en main |
| Decisión técnica | DEC-048 |
| Estado | Implementación y validación experimental completadas e integradas en main |
| Estado de la rúbrica | Corregir, hasta validar la infraestructura definitiva |

## 2. Requisito de la rúbrica

- **Identificador:** SEG-11.
- **Actividad:** Configurar firewall.
- **Requisito:** Exponer únicamente puertos imprescindibles de API, SSH/VPN y redes privadas.
- **Evidencia solicitada:** Reglas y prueba de puertos.

## 3. Objetivo

Configurar y verificar una política de firewall basada en el principio de denegación por defecto, permitiendo únicamente las comunicaciones expresamente autorizadas y restringiendo las conexiones innecesarias.

La implementación se realiza inicialmente dentro de un laboratorio aislado mediante espacios de nombres de red de Linux y nftables, utilizando servicios HTTP sintéticos para comprobar el filtrado por origen, interfaz y puerto de destino.

Adicionalmente, se evalúa la exposición de servicios de la infraestructura actual del proyecto Cafeterías UAA y se propone una política preliminar para su integración definitiva.

## 4. Antecedentes

SEG-11 complementa las actividades previamente implementadas:

| Rúbrica | Actividad relacionada |
|---|---|
| SEG-08 | Habilitación y verificación de HTTPS/TLS |
| SEG-09 | Administración SSH mediante llaves |
| SEG-10 | Túnel SSH cifrado y restricciones de reenvío |
| SEG-26 | Descubrimiento autorizado de red y servicios mediante Nmap |
| SEG-30 | Auditoría de contenedores Docker y puertos expuestos |

Durante SEG-26 y SEG-30 se identificó que PostgreSQL nativo escucha en todas las interfaces de Windows, mientras que varios servicios Docker utilizan publicaciones limitadas a loopback o redes internas.

SEG-11 permite revisar este hallazgo y establecer una base experimental para configurar controles de exposición mínima.

## 5. Alcance y restricciones

### 5.1. Alcance

- Diagnóstico de interfaces, rutas y servicios existentes.
- Revisión de la política efectiva del firewall de Windows.
- Revisión del firewall de Hyper-V.
- Evaluación de las capacidades de filtrado del kernel WSL2.
- Instalación controlada de nftables.
- Creación de un laboratorio aislado.
- Implementación de reglas de aceptación y bloqueo.
- Pruebas positivas y negativas mediante conexiones HTTP.
- Verificación de integridad del contenido recibido.
- Comprobación de contadores de paquetes y bytes.
- Evaluación de la exposición actual de PostgreSQL y Docker.
- Recuperación experimental de la conectividad.
- Conciliación de la infraestructura inicial y final.
- Propuesta de política para los nodos definitivos.

### 5.2. Restricciones

- Trabajar exclusivamente sobre infraestructura propia y autorizada.
- No deshabilitar el firewall de Windows.
- No modificar las reglas generales de firewall de Ubuntu.
- No modificar las redes existentes de Docker.
- No detener los servicios de Ingeniería de Datos.
- No utilizar información personal ni credenciales reales.
- No exponer deliberadamente servicios experimentales a Internet.
- No presentar los resultados locales como evidencia de un despliegue definitivo entre nodos reales.

## 6. Entorno tecnológico

| Componente | Versión o característica |
|---|---|
| Sistema anfitrión | Windows |
| Terminal administrativa | Windows PowerShell 5.1 |
| Sistema Linux | Ubuntu 24.04.2 LTS |
| Virtualización | WSL2 |
| Kernel | 6.6.87.1-microsoft-standard-WSL2 |
| nftables | 1.0.9 |
| Paquete nftables | 1.0.9-1ubuntu0.1 |
| libnftables1 | 1.0.9-1ubuntu0.1 |
| libnftnl11 | 1.2.6-2build1 |
| Python | 3.12.3 |
| curl | 8.5.0 |
| iproute2 | 6.1.0 |
| Contenedores | Docker Desktop |
| Base de datos nativa | PostgreSQL Server 18 |
| Filtrado del anfitrión | Windows Defender Firewall y firewall de Hyper-V |

### 6.1. Organización de terminales

Durante la implementación se utilizaron las siguientes terminales:

| Terminal | Función |
|---|---|
| PowerShell normal | Git, Docker, descargas y pruebas TCP desde Windows |
| PowerShell administrador | Consulta de políticas y reglas efectivas |
| Ubuntu 1 | Configuración, diagnóstico y pruebas experimentales |
| Ubuntu 2 | Servicio HTTP experimental TCP 18080 |
| Ubuntu 3 | Servicio HTTP experimental TCP 18081 |

Los comandos que modifican namespaces y reglas nftables requieren privilegios administrativos de Linux.

Los servidores HTTP se ejecutaron con los permisos del usuario local, no como procesos Python privilegiados.

## 7. Metodología experimental

La implementación se dividió en ocho etapas:

| ID | Etapa | Finalidad |
|---|---|---|
| P01 | Diagnóstico inicial | Conocer y registrar la infraestructura existente |
| P02 | Diseño de política | Seleccionar herramientas y definir las reglas |
| P03 | Preparación del laboratorio | Establecer una línea base funcional |
| P04 | Implementación de firewall | Aplicar las restricciones de red |
| P05 | Pruebas positivas | Comprobar comunicaciones autorizadas |
| P06 | Pruebas negativas | Comprobar el bloqueo de comunicaciones |
| P07 | Evaluación de infraestructura | Relacionar los resultados con Cafeterías UAA |
| P08 | Recuperación y cierre | Retirar restricciones y conciliar recursos |

La metodología compara tres estados:

1. Servicios activos sin reglas experimentales.
2. Servicios activos con firewall restrictivo.
3. Servicios activos después de retirar las reglas.

Mantener los mismos procesos HTTP durante los tres estados permite distinguir el bloqueo producido por el firewall de una interrupción causada por la detención de los servicios.

## 8. P01 — Diagnóstico inicial

### 8.1. Interfaces y rutas de Windows

Se identificaron las interfaces físicas y virtuales existentes mediante:

```powershell
Get-NetAdapter |
    Format-Table Name, InterfaceDescription, Status, LinkSpeed -AutoSize

Get-NetIPConfiguration |
    Select-Object InterfaceAlias, IPv4Address, IPv4DefaultGateway
```

Entre las interfaces observadas se encuentran:

- Wi-Fi.
- Adaptador virtual WSL con firewall de Hyper-V.
- VirtualBox Host-Only.
- Tailscale.
- Bluetooth.
- Adaptador VPN McAfee.

Las interfaces Wi-Fi, WSL, VirtualBox y Tailscale se encontraban activas.

No se realizaron modificaciones sobre ellas.

### 8.2. Política efectiva del firewall de Windows

La configuración efectiva se consultó mediante PowerShell con privilegios administrativos:

```powershell
Get-NetFirewallProfile -PolicyStore ActiveStore |
    Format-Table Name, Enabled,
        DefaultInboundAction,
        DefaultOutboundAction -AutoSize
```

Resultados:

| Perfil | Habilitado | Entrada | Salida |
|---|---|---|---|
| Domain | True | Block | Allow |
| Private | True | Block | Allow |
| Public | True | Block | Allow |

La conexión Wi-Fi utilizaba el perfil público, mientras que Tailscale aparecía asociado al perfil privado.

Se obtuvo también un resumen de las reglas efectivas:

```powershell
Get-NetFirewallRule -PolicyStore ActiveStore |
    Group-Object Direction, Action, Enabled |
    Select-Object Count, Name |
    Format-Table -AutoSize
```

| Dirección | Acción | Habilitadas | Deshabilitadas |
|---|---|---:|---:|
| Entrada | Allow | 324 | 150 |
| Entrada | Block | 4 | 0 |
| Salida | Allow | 226 | 92 |
| **Total** | | **554** | **242** |

**Total de reglas identificadas: 796.**

La política predeterminada de entrada es restrictiva, aunque la existencia de reglas de autorización requiere evaluar individualmente los servicios relevantes.

### 8.3. Puertos de escucha

```powershell
Get-NetTCPConnection -State Listen |
    Sort-Object LocalPort |
    Select-Object LocalAddress, LocalPort, OwningProcess,
        @{Name="Proceso";Expression={
            (Get-Process -Id $_.OwningProcess `
                -ErrorAction SilentlyContinue).ProcessName
        }} |
    Format-Table -AutoSize
```

Se confirmó que PostgreSQL nativo escucha en:

- `0.0.0.0:5432`.
- `[::]:5432`.

El proceso observado correspondió a PostgreSQL con PID 7308.

La escucha en todas las interfaces no demuestra por sí misma accesibilidad desde otros dispositivos, debido a la intervención de las reglas de firewall, rutas y controles de autenticación.

### 8.4. Inventario inicial de Docker

```powershell
docker ps -a --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

docker network ls

docker volume ls
```

| Recurso | Cantidad inicial |
|---|---:|
| Contenedores totales | 16 |
| Contenedores activos | 1 |
| Contenedores detenidos | 15 |
| Redes | 8 |
| Volúmenes | 40 |

El contenedor activo correspondió a `cafeterias-dat12-n1r`, en estado saludable, sin publicación de su puerto PostgreSQL hacia el anfitrión.

### 8.5. Entorno Ubuntu WSL2

```bash
cat /etc/os-release
uname -r
ip -br addr
ip route
```

El entorno principal contaba con las interfaces `lo` y `eth0`.

Se identificaron las siguientes capacidades del kernel:

```bash
zcat /proc/config.gz |
    grep -E '^CONFIG_(NET_NS|NETFILTER|NF_TABLES|NF_CONNTRACK|VETH)='
```

| Capacidad | Resultado |
|---|---|
| CONFIG_NET_NS | y |
| CONFIG_NETFILTER | y |
| CONFIG_NF_TABLES | y |
| CONFIG_NF_CONNTRACK | y |
| CONFIG_VETH | y |

Estas capacidades permitieron seleccionar espacios de nombres de red, interfaces virtuales y nftables como tecnologías experimentales.

Inicialmente, el comando `nft` no estaba disponible.

### 8.6. Servicios originales

```bash
sudo ss -lntup

systemctl is-active ssh.service ssh.socket apache2.service
```

| Servicio | Puerto | Estado inicial |
|---|---:|---|
| SSH | 22 | Activo |
| SSH Socket | 22 | Activo |
| Apache | 80 | Activo |
| PostgreSQL nativo | 5432 | En escucha |
| Réplica DAT-12 | 5432 interno | Healthy |

### 8.7. Resultado de P01

Diagnóstico inicial completado satisfactoriamente.

Se estableció una referencia para verificar posteriormente la conservación de servicios, interfaces, reglas y recursos Docker.

## 9. P02 — Diseño de política e instalación de herramientas

### 9.1. Selección tecnológica

Se seleccionaron las siguientes herramientas:

| Tecnología | Justificación |
|---|---|
| nftables | Permite implementar reglas de filtrado mediante Netfilter |
| Network namespaces | Aíslan interfaces, rutas y reglas de red |
| Veth | Permiten conectar namespaces mediante enlaces virtuales |
| Python HTTP Server | Proporciona servicios sintéticos reproducibles |
| curl | Permite comprobar conexiones y respuestas HTTP |

La capacidad de aislamiento se comprobó mediante:

```bash
sudo unshare --net -- ip -br addr
echo "Codigo de salida: $?"
```

Resultado:

```text
lo               DOWN
Codigo de salida: 0
```

### 9.2. Incidencia de conectividad externa

La instalación convencional mediante APT no pudo completarse:

```bash
sudo apt-get install --no-install-recommends nftables
```

Se observaron errores de conectividad IPv6 y tiempos de espera agotados en IPv4.

El diagnóstico posterior confirmó:

| Prueba | Resultado |
|---|---|
| Windows hacia archive.ubuntu.com TCP 80 | Satisfactorio |
| Windows hacia archive.ubuntu.com TCP 443 | Satisfactorio |
| Ubuntu hacia repositorio HTTP | Timeout |
| Ubuntu hacia repositorio HTTPS | Timeout |
| Ubuntu hacia Google HTTPS | Timeout |
| Ubuntu hacia su gateway | 3/3 respuestas ICMP |
| Vecino del gateway | REACHABLE |

También se identificó un solapamiento entre la red Wi-Fi `192.168.0.0/24` y la red virtual WSL `192.168.0.0/20`.

El gateway de Wi-Fi y la dirección del adaptador virtual WSL coincidían en `192.168.0.1`.

Este solapamiento constituye una posible causa de la incidencia, pero no se demostró una relación causal definitiva.

El firewall de Hyper-V permaneció habilitado, con entrada Block, salida Allow y loopback habilitado.

### 9.3. Instalación alternativa

Para evitar modificaciones sobre la infraestructura existente, se decidió descargar los paquetes oficiales desde Windows e instalarlos localmente dentro de Ubuntu.

Antes de la instalación se enmascaró el servicio general:

```bash
sudo systemctl mask nftables.service
```

Las rutas y hashes de los paquetes se obtuvieron mediante:

```bash
apt-get --print-uris --download-only install \
    --no-install-recommends nftables

apt-cache show libnftnl11 libnftables1 nftables |
    grep -E '^(Package|Version|Filename|SHA256):'
```

Se descargaron tres archivos desde el repositorio oficial de Ubuntu mediante HTTPS.

| Paquete | Tamaño en bytes |
|---|---:|
| libnftnl11_1.2.6-2build1_amd64.deb | 65986 |
| libnftables1_1.0.9-1ubuntu0.1_amd64.deb | 358574 |
| nftables_1.0.9-1ubuntu0.1_amd64.deb | 69842 |
| **Total** | **494402** |

### 9.4. Verificación de integridad de paquetes

Los hashes esperados se obtuvieron del catálogo APT disponible localmente.

| Paquete | SHA-256 esperado |
|---|---|
| libnftnl11 | `e5bde5c9cbb95082700011f0b7ef2c0a41900b0a9fd7434f6e90448e2a7b4e50` |
| libnftables1 | `fcaee001747a6adaa0cd9337fef437b3aa7a7a6d5246b62fbd4784d3d6a5009e` |
| nftables | `d648859fccde3c17b8b9b89993427564f91f394a39306db1f67bd5ea3ac42c6e` |

Se comprobó la integridad mediante `Get-FileHash` en Windows y `sha256sum` después de copiar los paquetes a Ubuntu.

Resultado: 3/3 hashes coincidentes en ambos sistemas.

### 9.5. Instalación local mediante dpkg

La simulación de instalación local utilizando APT con `--no-download` presentó un error al preparar los archivos.

Se sustituyó dicho procedimiento por la instalación directa mediante dpkg.

```bash
mkdir -p ~/seg11-paquetes

cp /mnt/c/Users/vanes/Downloads/seg11-nftables/*.deb \
    ~/seg11-paquetes/

sha256sum ~/seg11-paquetes/*.deb
```

Simulación:

```bash
sudo dpkg --no-act --install \
    ~/seg11-paquetes/libnftnl11_1.2.6-2build1_amd64.deb \
    ~/seg11-paquetes/libnftables1_1.0.9-1ubuntu0.1_amd64.deb \
    ~/seg11-paquetes/nftables_1.0.9-1ubuntu0.1_amd64.deb
```

Instalación definitiva:

```bash
sudo dpkg --install \
    ~/seg11-paquetes/libnftnl11_1.2.6-2build1_amd64.deb \
    ~/seg11-paquetes/libnftables1_1.0.9-1ubuntu0.1_amd64.deb \
    ~/seg11-paquetes/nftables_1.0.9-1ubuntu0.1_amd64.deb

echo "Codigo de salida: $?"
```

Resultado: código de salida 0.

Verificación:

```bash
nft --version

dpkg-query -W -f='${Package}\t${Version}\t${Status}\n' \
    nftables libnftables1 libnftnl11

sudo dpkg --audit

systemctl is-enabled nftables.service
systemctl is-active nftables.service
```

Los tres paquetes quedaron instalados correctamente.

La auditoría de dpkg no reportó incidencias y el servicio nftables permaneció `masked` e `inactive`.

### 9.6. Verificación funcional

Se comprobó que nftables podía crear y eliminar una tabla dentro de un namespace temporal:

```bash
sudo unshare --net -- bash -c '
set -e
nft add table inet seg11_prueba
nft list tables
nft delete table inet seg11_prueba
nft list tables
'
```

Resultado: creación y eliminación satisfactorias, código de salida 0.

### 9.7. Política experimental

Se definió una política restrictiva basada en:

- Denegación predeterminada de entrada.
- Denegación predeterminada de reenvío.
- Permisión de tráfico saliente.
- Permisión de comunicaciones loopback.
- Permisión de conexiones establecidas y relacionadas.
- Permisión de nuevas conexiones TCP 18080 desde una interfaz, dirección de origen y destino específicos.
- Bloqueo de TCP 18081.
- Bloqueo de accesos restantes a TCP 18080.
- Registro limitado y descarte del tráfico residual.

### 9.8. Resultado de P02

Diseño e instalación completados satisfactoriamente.

La incidencia de instalación se resolvió sin reiniciar WSL2, modificar rutas ni detener Docker.

La incidencia de conectividad externa de WSL2 permanece pendiente de resolución.

## 10. Arquitectura experimental

El laboratorio utiliza tres namespaces independientes y dos pares de interfaces virtuales.

```mermaid
flowchart TB
    subgraph WSL["Ubuntu WSL2 — Laboratorio SEG-11"]
        direction TB

        subgraph C1["seg11-cliente-ok"]
            OK["s11-ok<br/>10.211.11.2/24"]
        end

        subgraph C2["seg11-cliente-no"]
            NO["s11-no<br/>10.211.12.2/24"]
        end

        subgraph SRV["seg11-servidor"]
            S1["s11-srv-ok<br/>10.211.11.1/24"]
            S2["s11-srv-no<br/>10.211.12.1/24"]

            FW["Firewall nftables<br/>input: drop<br/>forward: drop<br/>output: accept"]

            H1["HTTP TCP 18080<br/>Servicio autorizado"]
            H2["HTTP TCP 18081<br/>Servicio restringido"]

            S1 --> FW
            S2 --> FW
            FW -->|"Permitir origen autorizado"| H1
            FW -.->|"Bloquear acceso remoto"| H2
        end

        OK -->|"veth 1"| S1
        NO -->|"veth 2"| S2
    end
```

### 10.1. Direccionamiento

| Namespace | Interfaz | Dirección |
|---|---|---|
| seg11-cliente-ok | s11-ok | 10.211.11.2/24 |
| seg11-cliente-no | s11-no | 10.211.12.2/24 |
| seg11-servidor | s11-srv-ok | 10.211.11.1/24 |
| seg11-servidor | s11-srv-no | 10.211.12.1/24 |

No se configuraron rutas predeterminadas IPv4 dentro del laboratorio.

Las interfaces experimentales no se conectaron deliberadamente a las redes existentes de Docker, Wi-Fi, Tailscale o VirtualBox.

### 10.2. Matriz de comunicaciones

| Origen | Destino | Protocolo | Acción |
|---|---|---|---|
| Cliente autorizado | Servidor 18080 | TCP | Permitir |
| Cliente autorizado | Servidor 18081 | TCP | Bloquear |
| Cliente no autorizado | Servidor 18080 | TCP | Bloquear |
| Cliente no autorizado | Servidor 18081 | TCP | Bloquear |
| Loopback | Servicios locales | Cualquiera | Permitir |
| Conexiones establecidas y relacionadas | Correspondiente | Correspondiente | Permitir |
| Nuevas solicitudes ICMP echo | Servidor | ICMP | Bloquear |
| Tráfico entrante residual | Servidor | Cualquiera | Bloquear |
| Reenvío entre interfaces | Cualquiera | Cualquiera | Bloquear |

La matriz representa una política experimental. No constituye una configuración definitiva para los servidores de producción.

## 11. P03 — Preparación del laboratorio

### 11.1. Creación de namespaces

```bash
sudo ip netns add seg11-cliente-ok
sudo ip netns add seg11-cliente-no
sudo ip netns add seg11-servidor

sudo ip netns list
```

Activación de loopback:

```bash
sudo ip -n seg11-cliente-ok link set lo up
sudo ip -n seg11-cliente-no link set lo up
sudo ip -n seg11-servidor link set lo up
```

### 11.2. Creación de interfaces virtuales

```bash
sudo ip link add s11-ok netns seg11-cliente-ok \
    type veth peer name s11-srv-ok netns seg11-servidor

sudo ip link add s11-no netns seg11-cliente-no \
    type veth peer name s11-srv-no netns seg11-servidor
```

### 11.3. Direccionamiento

```bash
sudo ip -n seg11-cliente-ok addr add \
    10.211.11.2/24 dev s11-ok

sudo ip -n seg11-cliente-no addr add \
    10.211.12.2/24 dev s11-no

sudo ip -n seg11-servidor addr add \
    10.211.11.1/24 dev s11-srv-ok

sudo ip -n seg11-servidor addr add \
    10.211.12.1/24 dev s11-srv-no
```

Activación:

```bash
sudo ip -n seg11-cliente-ok link set s11-ok up
sudo ip -n seg11-cliente-no link set s11-no up
sudo ip -n seg11-servidor link set s11-srv-ok up
sudo ip -n seg11-servidor link set s11-srv-no up
```

Verificación:

```bash
for nodo in seg11-cliente-ok seg11-cliente-no seg11-servidor; do
    echo "=== $nodo ==="
    sudo ip -n "$nodo" -br addr
    sudo ip -n "$nodo" -4 route
done
```

Se observaron únicamente las rutas IPv4 directamente conectadas.

### 11.4. Conectividad inicial

```bash
sudo ip netns exec seg11-cliente-ok \
    ping -c 3 -W 2 10.211.11.1

sudo ip netns exec seg11-cliente-no \
    ping -c 3 -W 2 10.211.12.1
```

| Cliente | Paquetes enviados | Recibidos | Pérdida |
|---|---:|---:|---:|
| Autorizado | 3 | 3 | 0 % |
| No autorizado | 3 | 3 | 0 % |

### 11.5. Contenido sintético

```bash
mkdir -p ~/seg11-lab/{permitido,restringido,logs,config}

printf '%s\n' \
'{"proyecto":"Cafeterias UAA","prueba":"SEG-11","servicio":"permitido","puerto":18080,"datos":"sinteticos"}' \
> ~/seg11-lab/permitido/index.html

printf '%s\n' \
'{"proyecto":"Cafeterias UAA","prueba":"SEG-11","servicio":"restringido","puerto":18081,"datos":"sinteticos"}' \
> ~/seg11-lab/restringido/index.html
```

| Servicio | Tamaño | SHA-256 |
|---|---:|---|
| Permitido | 107 bytes | `7eec7cccb6d3b40a7dce167243076ea09a2b3cb0bea2966181032381970be9e7` |
| Restringido | 109 bytes | `9d358e5ef4e0512bf9ad3f7592a3c5fd8bc7c1e77e3745e44f264432d313896c` |

Los archivos contienen texto JSON sintético servido mediante archivos `index.html`.

El servidor HTTP reporta `Content-Type: text/html`.

### 11.6. Servicios HTTP experimentales

En terminales independientes:

```bash
sudo ip netns exec seg11-servidor \
    sudo -u "$(id -un)" python3 -m http.server 18080 \
    --bind 0.0.0.0 \
    --directory "$HOME/seg11-lab/permitido"
```

```bash
sudo ip netns exec seg11-servidor \
    sudo -u "$(id -un)" python3 -m http.server 18081 \
    --bind 0.0.0.0 \
    --directory "$HOME/seg11-lab/restringido"
```

Los comandos anteriores generalizan el usuario y directorio personal para facilitar la reproducción.

Durante la ejecución original se utilizó el usuario `vanessa` y su directorio `/home/vanessa`.

| Servicio | PID observado |
|---|---:|
| TCP 18080 | 4007 |
| TCP 18081 | 4044 |

Se verificó que ambos puertos estuvieran en escucha dentro de `seg11-servidor` y no aparecieran en la lista de puertos TCP del entorno principal.

### 11.7. Restricción de reenvío IPv4

Se detectó que el namespace del servidor presentaba `net.ipv4.ip_forward = 1`.

Como el laboratorio no requiere funciones de enrutamiento, se modificó exclusivamente el parámetro del servidor experimental:

```bash
sudo ip netns exec seg11-servidor \
    sysctl -w net.ipv4.ip_forward=0
```

| Entorno | Antes | Después |
|---|---:|---:|
| Ubuntu principal | 1 | 1 |
| seg11-servidor | 1 | 0 |

### 11.8. Línea base HTTP

Se realizaron cuatro solicitudes HTTP antes de aplicar las reglas.

Ejemplo:

```bash
sudo ip netns exec seg11-cliente-ok \
    curl --noproxy '*' -i \
    --connect-timeout 3 --max-time 5 \
    http://10.211.11.1:18080/
```

| ID | Cliente | Puerto | Resultado | Bytes |
|---|---|---:|---|---:|
| LB01 | Autorizado | 18080 | HTTP 200 | 107 |
| LB02 | Autorizado | 18081 | HTTP 200 | 109 |
| LB03 | No autorizado | 18080 | HTTP 200 | 107 |
| LB04 | No autorizado | 18081 | HTTP 200 | 109 |

### 11.9. Resultado de P03

Laboratorio preparado satisfactoriamente.

Los tres namespaces, cuatro interfaces virtuales, dos servicios HTTP y cuatro solicitudes de línea base fueron comprobados.

## 12. P04 — Implementación de firewall

### 12.1. Respaldo inicial

```bash
sudo ip netns exec seg11-servidor nft list ruleset \
    > ~/seg11-lab/config/antes_firewall.nft

sudo nft list ruleset \
    > ~/seg11-lab/config/firewall_principal_antes.nft
```

Ambos archivos presentaron cero bytes, correspondientes a la ausencia de reglas nftables visibles en los entornos consultados.

### 12.2. Archivo reproducible

La configuración original utilizada durante el experimento se encuentra disponible en:

[seg11_firewall.nft](configuraciones/seg11/seg11_firewall.nft)

Su contenido es:

```nft
table inet seg11_firewall {

    chain input {
        type filter hook input priority 0;
        policy drop;

        # Descartar conexiones invalidas
        ct state invalid counter drop

        # Permitir comunicaciones locales
        iifname "lo" counter accept

        # Permitir conexiones establecidas y relacionadas
        ct state established,related counter accept

        # Permitir el servicio autorizado
        iifname "s11-srv-ok" ip saddr 10.211.11.2 \
        ip daddr 10.211.11.1 tcp dport 18080 \
        ct state new counter accept

        # Bloquear el puerto restringido
        tcp dport 18081 counter drop

        # Bloquear accesos restantes al servicio 18080
        tcp dport 18080 counter drop

        # Registrar de forma limitada y descartar el resto
        limit rate 5/second burst 10 packets \
        log prefix "SEG11-DROP: " level info

        counter drop
    }

    chain forward {
        type filter hook forward priority 0;
        policy drop;

        counter drop
    }

    chain output {
        type filter hook output priority 0;
        policy accept;
    }
}
```

### 12.3. Integridad de la configuración

Hash SHA-256 del archivo original:

```text
1d9f4b5060d7d3c07b9273679e3ac46d1051f09c43502fb001f4a05cd8e1e280
```

Después de copiar el archivo al repositorio, se verificó mediante PowerShell:

```powershell
Get-FileHash `
    docs/seguridad/configuraciones/seg11/seg11_firewall.nft `
    -Algorithm SHA256
```

La comparación con el hash original devolvió `True`.

### 12.4. Validación de sintaxis

```bash
sudo ip netns exec seg11-servidor \
    nft --check --file "$HOME/seg11-lab/config/seg11_firewall.nft"

echo "Codigo de salida: $?"
```

Resultado: código 0.

### 12.5. Aplicación

```bash
sudo ip netns exec seg11-servidor \
    nft --file "$HOME/seg11-lab/config/seg11_firewall.nft"

echo "Codigo de salida: $?"
```

Resultado: código 0.

**Advertencia:** esta configuración está diseñada para el namespace experimental. No debe aplicarse directamente sobre el entorno principal ni sobre servidores remotos sin adaptar las reglas y disponer de un procedimiento de recuperación.

### 12.6. Reglas efectivas

```bash
sudo ip netns exec seg11-servidor nft -a list ruleset
```

| Cadena | Política |
|---|---|
| input | drop |
| forward | drop |
| output | accept |

Se observaron ocho reglas dentro de la cadena input.

Los contadores iniciales de las reglas consultadas presentaron cero paquetes.

### 12.7. Conservación del entorno principal

```bash
sudo nft list ruleset \
    > ~/seg11-lab/config/firewall_principal_despues.nft

diff -u \
    ~/seg11-lab/config/firewall_principal_antes.nft \
    ~/seg11-lab/config/firewall_principal_despues.nft
```

Resultado: código de salida 0, sin diferencias observadas.

Los servicios SSH y Apache permanecieron activos.

Los dos procesos HTTP experimentales conservaron sus PID originales.

### 12.8. Resultado de P04

Configuración aplicada satisfactoriamente dentro del namespace experimental.

No se observaron modificaciones en las reglas nftables del entorno principal.

## 13. P05 — Pruebas positivas

### 13.1. F01 — Conexión autorizada

```bash
sudo ip netns exec seg11-cliente-ok \
    curl --noproxy '*' -i \
    --connect-timeout 3 --max-time 5 \
    http://10.211.11.1:18080/
```

Resultado:

- HTTP 200.
- 107 bytes recibidos.
- Código de salida 0.

### 13.2. F02 — Solicitudes consecutivas

```bash
for i in {1..5}; do
    echo "=== Solicitud $i ==="

    sudo ip netns exec seg11-cliente-ok \
        curl --noproxy '*' -sS \
        --connect-timeout 3 --max-time 5 \
        -o /dev/null \
        -w 'HTTP=%{http_code} Bytes=%{size_download}\n' \
        http://10.211.11.1:18080/

    echo "Codigo de salida: $?"
done
```

Las cinco solicitudes devolvieron HTTP 200, 107 bytes y código de salida 0.

Estas solicitudes verifican disponibilidad funcional consecutiva y no constituyen una prueba de carga.

### 13.3. Integridad del contenido

```bash
sudo ip netns exec seg11-cliente-ok \
    curl --noproxy '*' --fail --silent --show-error \
    --connect-timeout 3 --max-time 5 \
    http://10.211.11.1:18080/ \
    > ~/seg11-lab/logs/p05_respuesta_permitida.json

sha256sum ~/seg11-lab/permitido/index.html \
    ~/seg11-lab/logs/p05_respuesta_permitida.json

cmp -s ~/seg11-lab/permitido/index.html \
    ~/seg11-lab/logs/p05_respuesta_permitida.json

echo "Codigo de comparacion: $?"
```

Ambos hashes coincidieron:

```text
7eec7cccb6d3b40a7dce167243076ea09a2b3cb0bea2966181032381970be9e7
```

La comparación byte por byte devolvió código 0.

### 13.4. Evolución de contadores

| Regla | Inicial | Primera solicitud | Final P05 |
|---|---:|---:|---:|
| Conexiones establecidas y relacionadas | 0 | 5 | 36 |
| Conexiones nuevas autorizadas | 0 | 1 | 7 |
| Bloqueo TCP 18081 | 0 | 0 | 0 |
| Bloqueo TCP 18080 | 0 | 0 | 0 |
| Descarte residual | 0 | 0 | 0 |

### 13.5. Resultado de P05

Siete solicitudes HTTP satisfactorias:

- Una solicitud inicial.
- Cinco solicitudes consecutivas.
- Una solicitud para comprobar integridad.

Las reglas de aceptación incrementaron sus contadores y no se observaron incrementos en las reglas de bloqueo durante estas pruebas.

## 14. P06 — Pruebas negativas

### 14.1. F03 — Bloqueo por origen

```bash
sudo ip netns exec seg11-cliente-no \
    curl --noproxy '*' -sS \
    --connect-timeout 3 --max-time 5 \
    -o /dev/null \
    -w 'HTTP=%{http_code} Bytes=%{size_download}\n' \
    http://10.211.12.1:18080/

echo "Codigo de salida: $?"
```

Resultado:

- Timeout de aproximadamente 3002 ms.
- HTTP 000.
- Cero bytes recibidos.
- Código curl 28.
- Incremento de tres paquetes en la regla de bloqueo TCP 18080.

### 14.2. F04 — Bloqueo por puerto

```bash
sudo ip netns exec seg11-cliente-ok \
    curl --noproxy '*' -sS \
    --connect-timeout 3 --max-time 5 \
    -o /dev/null \
    -w 'HTTP=%{http_code} Bytes=%{size_download}\n' \
    http://10.211.11.1:18081/

echo "Codigo de salida: $?"
```

Resultado:

- Timeout.
- HTTP 000.
- Cero bytes recibidos.
- Código curl 28.
- Incremento de tres paquetes en la regla de bloqueo TCP 18081.

### 14.3. Prueba complementaria

```bash
sudo ip netns exec seg11-cliente-no \
    curl --noproxy '*' -sS \
    --connect-timeout 3 --max-time 5 \
    -o /dev/null \
    -w 'HTTP=%{http_code} Bytes=%{size_download}\n' \
    http://10.211.12.1:18081/

echo "Codigo de salida: $?"
```

Resultado: conexión bloqueada, código curl 28.

El contador correspondiente a TCP 18081 alcanzó seis paquetes.

### 14.4. F05 — Disponibilidad posterior

Se repitió la solicitud autorizada hacia TCP 18080.

Resultado: HTTP 200, 107 bytes y código de salida 0.

### 14.5. Denegación por defecto

Se generaron tres solicitudes ICMP echo:

```bash
sudo ip netns exec seg11-cliente-ok \
    ping -c 3 -W 1 10.211.11.1

echo "Codigo de salida: $?"
```

Resultado:

| Indicador | Valor |
|---|---:|
| Paquetes enviados | 3 |
| Paquetes recibidos | 0 |
| Pérdida | 100 % |
| Código de salida | 1 |
| Paquetes descartados por regla residual | 3 |
| Bytes descartados | 252 |

El contador de la última regla de descarte confirmó que el tráfico llegó al firewall y fue bloqueado.

### 14.6. Consulta de registros

```bash
sudo journalctl -k --since "5 minutes ago" --no-pager |
    grep 'SEG11-DROP:'

sudo dmesg | grep 'SEG11-DROP:' | tail -10
```

No se observaron registros con el prefijo configurado.

La regla de registro quedó implementada, pero su emisión efectiva no pudo acreditarse.

Los bloqueos sí quedaron comprobados mediante los contadores de nftables.

No se modificaron parámetros globales del kernel para habilitar estos registros.

### 14.7. Última comprobación positiva

Después de las pruebas ICMP, se volvió a comprobar el servicio autorizado.

Resultado: HTTP 200, 107 bytes y código de salida 0.

### 14.8. Contadores finales

Los valores registrados antes de retirar el firewall fueron:

| Regla | Paquetes | Bytes |
|---|---:|---:|
| Conexiones establecidas y relacionadas | 47 | 3164 |
| Conexiones nuevas autorizadas | 9 | 540 |
| Bloqueo TCP 18081 | 6 | 360 |
| Bloqueo TCP 18080 | 3 | 180 |
| Descarte residual | 3 | 252 |
| Descarte de tráfico inválido | 0 | 0 |
| Descarte de reenvío | 0 | 0 |

Total de paquetes bloqueados: 12.

Total de bytes descartados por las reglas comprobadas: 792.

Los contadores representan paquetes y bytes de red, no solicitudes HTTP individuales.

### 14.9. Resultado de P06

Las tres conexiones TCP no autorizadas fueron bloqueadas.

También se comprobó el descarte residual de ICMP y la conservación de las conexiones autorizadas después de las pruebas negativas.

La emisión de registros del kernel permanece sin comprobación satisfactoria.

## 15. P07 — Evaluación de infraestructura del proyecto

### 15.1. PostgreSQL nativo

Se verificó:

```powershell
Get-NetTCPConnection -State Listen -LocalPort 5432

Test-NetConnection 127.0.0.1 -Port 5432

Get-Service *postgres*
```

| Comprobación | Resultado |
|---|---|
| Servicio PostgreSQL 18 | Running |
| PID | 7308 |
| Escucha IPv4 | 0.0.0.0:5432 |
| Escucha IPv6 | [::]:5432 |
| Conexión TCP desde Windows localhost | True |

### 15.2. Reglas asociadas a PostgreSQL

Se consultaron reglas efectivas por puerto, nombre, aplicación y servicio.

Ejemplo:

```powershell
Get-NetFirewallRule -PolicyStore ActiveStore `
    -Enabled True -Direction Inbound -Action Allow |
    Get-NetFirewallApplicationFilter |
    Where-Object {
        $_.Program -match "postgres|pgsql"
    }
```

No se identificaron coincidencias específicas mediante las consultas realizadas.

Este resultado no descarta la existencia de reglas generales, rangos de puertos u otros filtros aplicables.

### 15.3. Conectividad desde WSL2

```python
import socket

host = "192.168.0.1"
port = 5432

try:
    with socket.create_connection((host, port), timeout=3):
        print("Conexion TCP: EXITOSA")
except OSError as error:
    print("Conexion TCP: FALLIDA")
    print(f"Detalle: {error}")
```

Resultado: timeout.

No se realizó autenticación ni consulta de información almacenada en PostgreSQL.

La incidencia previa de conectividad y el solapamiento de redes impiden atribuir el resultado exclusivamente al firewall.

### 15.4. Exposición de Docker

Se verificó nuevamente el inventario de contenedores.

El único contenedor activo correspondió a `cafeterias-dat12-n1r`, en estado saludable y sin puerto publicado hacia Windows.

Los contenedores detenidos conservaban sus configuraciones de publicación de puertos, pero no se encontraban disponibles para una prueba funcional de sus servicios.

### 15.5. Matriz de puertos locales

Se evaluaron 16 puertos TCP mediante Windows localhost IPv4.

| Puerto | Servicio relacionado | Conexión TCP |
|---:|---|---|
| 22 | SSH | True |
| 80 | Apache | False |
| 443 | HTTPS | False |
| 2222 | SSH experimental | False |
| 5432 | PostgreSQL nativo | True |
| 5433 | Nodo PostgreSQL | False |
| 5434 | Nodo PostgreSQL | False |
| 5435 | Nodo PostgreSQL | False |
| 5436 | Nodo PostgreSQL | False |
| 8000 | FastAPI | False |
| 8001 | FastAPI Docker | False |
| 8443 | HTTPS experimental | False |
| 27017 | MongoDB | False |
| 27018 | MongoDB analítico | False |
| 18080 | HTTP experimental SEG-11 | False |
| 18081 | HTTP experimental SEG-11 | False |

Resultado: 2/16 puertos accesibles mediante las conexiones TCP IPv4 locales realizadas.

Apache aparecía asociado a `::1` en Windows, mientras que las pruebas utilizaron `127.0.0.1`.

Por ello, el resultado negativo de TCP 80 en IPv4 no contradice el estado activo de Apache dentro de Ubuntu.

Los resultados negativos no se interpretan automáticamente como bloqueos del firewall, debido a que algunos servicios se encontraban detenidos o escuchaban en interfaces diferentes.

### 15.6. Política preliminar para Cafeterías UAA

| Servicio | Puerto propuesto | Origen autorizado | Restricción |
|---|---|---|---|
| API HTTPS | 443 o puerto acordado | Clientes autorizados | TLS |
| FastAPI interno | 8000/8001 según configuración | Proxy o componentes internos | No exposición innecesaria |
| SSH | 22 o puerto acordado | Administradores autorizados | Llaves criptográficas |
| PostgreSQL | 5432 | Backend y nodos requeridos | Red privada |
| Replicación PostgreSQL | Según topología | Nodos autorizados | Red privada y controles de BD |
| MongoDB | 27017 | Componentes internos autorizados | No exposición pública |
| Túneles | Según mecanismo seleccionado | Nodos autorizados | Cifrado y autenticación |
| Puertos experimentales | Según laboratorio | Entorno aislado | No publicación externa |
| Otros servicios | Cualquiera | Ninguno por defecto | Denegar |

Esta política deberá ajustarse a la topología definitiva, las direcciones reales, los mecanismos de acceso y las necesidades de cada componente.

### 15.7. Resultado de P07

Evaluación local completada.

Se identificaron riesgos residuales y se elaboró una propuesta de exposición mínima.

No se aplicaron modificaciones a PostgreSQL, Docker ni al firewall de Windows durante esta etapa.

## 16. P08 — Recuperación y cierre controlado

### 16.1. Respaldo final

```bash
sudo ip netns exec seg11-servidor nft -a list ruleset |
    tee ~/seg11-lab/logs/p08_reglas_finales.txt

sudo ip netns exec seg11-servidor nft list ruleset \
    > ~/seg11-lab/config/firewall_aplicado_final.nft
```

Se conservaron las reglas efectivas y sus contadores antes de retirar el firewall.

### 16.2. Retiro de reglas experimentales

```bash
sudo ip netns exec seg11-servidor \
    nft delete table inet seg11_firewall

echo "Codigo de salida: $?"

sudo ip netns exec seg11-servidor nft list ruleset
```

Resultado: código 0 y ausencia de reglas experimentales.

Los dos procesos HTTP permanecieron activos.

### 16.3. F07 — Recuperación HTTP

Se repitieron las cuatro solicitudes de la línea base.

| Cliente | Puerto | Resultado | Bytes |
|---|---:|---|---:|
| Autorizado | 18080 | HTTP 200 | 107 |
| Autorizado | 18081 | HTTP 200 | 109 |
| No autorizado | 18080 | HTTP 200 | 107 |
| No autorizado | 18081 | HTTP 200 | 109 |

Resultado: 4/4 conexiones recuperadas.

### 16.4. Recuperación ICMP

```bash
sudo ip netns exec seg11-cliente-ok \
    ping -c 3 -W 2 10.211.11.1
```

Resultado: tres paquetes enviados, tres recibidos, cero por ciento de pérdida y código de salida 0.

### 16.5. Finalización de servicios

Los servidores HTTP se detuvieron mediante Ctrl+C desde sus terminales independientes.

Se verificó la ausencia de procesos mediante:

```bash
sudo ip netns exec seg11-servidor ss -lntp

for nodo in seg11-cliente-ok seg11-cliente-no seg11-servidor; do
    echo "=== Procesos de $nodo ==="
    sudo ip netns pids "$nodo"
done
```

No se observaron procesos restantes en los namespaces experimentales.

### 16.6. Eliminación de namespaces

```bash
sudo ip netns del seg11-cliente-ok
sudo ip netns del seg11-cliente-no
sudo ip netns del seg11-servidor
```

Verificación:

```bash
sudo ip netns list
ip -br link
ip -4 route
```

Los tres namespaces fueron eliminados junto con sus interfaces virtuales.

### 16.7. F08 — Conciliación de Ubuntu

```bash
sudo nft list ruleset \
    > ~/seg11-lab/config/firewall_principal_final.nft

diff -u \
    ~/seg11-lab/config/firewall_principal_antes.nft \
    ~/seg11-lab/config/firewall_principal_final.nft

systemctl is-active ssh.service ssh.socket apache2.service

sysctl net.ipv4.ip_forward
```

| Componente | Inicial | Final |
|---|---|---|
| Interfaces principales | lo, eth0 | lo, eth0 |
| Namespaces registrados | 0 | 0 |
| Reglas nftables visibles | Ninguna | Ninguna |
| Reenvío IPv4 principal | 1 | 1 |
| SSH Service | Active | Active |
| SSH Socket | Active | Active |
| Apache | Active | Active |

La comparación de reglas nftables devolvió código 0.

### 16.8. Conciliación Docker

| Recurso | Inicial | Final |
|---|---:|---:|
| Contenedores totales | 16 | 16 |
| Contenedores activos | 1 | 1 |
| Redes | 8 | 8 |
| Volúmenes | 40 | 40 |

Se conservó el estado saludable del contenedor `cafeterias-dat12-n1r`.

Los inventarios observados y sus cantidades coincidieron.

### 16.9. Conciliación Windows

| Indicador | Inicial | Final |
|---|---|---|
| Perfiles habilitados | 3 | 3 |
| Política de entrada | Block | Block |
| Política de salida | Allow | Allow |
| Reglas identificadas | 796 | 796 |
| Reglas habilitadas | 554 | 554 |
| Reglas deshabilitadas | 242 | 242 |
| PostgreSQL | Running | Running |
| Conexión TCP local 5432 | Disponible | Disponible |

La comparación de cantidades y políticas no constituye una comparación exhaustiva del contenido de cada regla individual.

### 16.10. Cambios persistentes intencionales

Al finalizar el laboratorio se conservaron:

- Los paquetes nftables, libnftables1 y libnftnl11.
- El servicio nftables en estado masked e inactive.
- Los archivos experimentales en `~/seg11-lab`.
- Los instaladores locales en `~/seg11-paquetes`.
- Los paquetes descargados en Windows.
- La configuración reproducible incorporada al repositorio.

Por lo tanto, el entorno de red experimental fue retirado, pero no se realizó una reversión completa de la instalación de herramientas.

### 16.11. Resultado de P08

Recuperación y cierre controlado completados satisfactoriamente.

Se comprobó la recuperación de las conexiones y la conservación de los servicios originales, sin reiniciar la infraestructura existente.

## 17. Resultados experimentales consolidados

### 17.1. Matriz antes, durante y después

| Comunicación | Antes del firewall | Firewall activo | Después de retirar reglas |
|---|---|---|---|
| Autorizado → TCP 18080 | HTTP 200 | HTTP 200 | HTTP 200 |
| Autorizado → TCP 18081 | HTTP 200 | Bloqueado | HTTP 200 |
| No autorizado → TCP 18080 | HTTP 200 | Bloqueado | HTTP 200 |
| No autorizado → TCP 18081 | HTTP 200 | Bloqueado | HTTP 200 |
| ICMP echo autorizado | 3/3 | 0/3 | 3/3 |

### 17.2. Indicadores

| Indicador | Resultado |
|---|---|
| Etapas experimentales ejecutadas | 8/8 |
| Namespaces creados | 3 |
| Pares veth creados | 2 |
| Interfaces virtuales | 4 |
| Servicios sintéticos | 2 |
| Solicitudes HTTP de línea base | 4/4 satisfactorias |
| Solicitudes HTTP autorizadas con firewall | 9/9 satisfactorias |
| Conexiones TCP no autorizadas | 3/3 bloqueadas |
| Solicitudes ICMP bloqueadas | 3/3 |
| Paquetes descartados por reglas comprobadas | 12 |
| Bytes descartados | 792 |
| Integridad de contenido autorizado | SHA-256 y comparación byte por byte satisfactorios |
| Integridad de paquetes descargados | 3/3 |
| Integridad de configuración reproducible | Coincidente |
| Recuperación HTTP | 4/4 |
| Recuperación ICMP | 3/3 |
| Namespaces eliminados | 3/3 |
| Reglas nftables principales | Sin diferencias observadas |
| Contenedores conservados | 16 |
| Redes Docker conservadas | 8 |
| Volúmenes Docker conservados | 40 |
| Registros de bloqueo del kernel | No observados |
| Capturas seleccionadas | 85 |
| Referencias de evidencias verificadas | 85/85 |
| GitHub Actions del PR #163 | Success |
| Integración de la implementación en main | Completada |
| Evidencias revisadas visualmente | 85/85 |
| Solicitudes HTTP satisfactorias durante todo el ciclo | 17 |

### 17.3. Matriz de pruebas

| ID | Prueba | Resultado |
|---|---|---|
| F01 | Conexión desde origen autorizado | Satisfactorio |
| F02 | Cinco solicitudes consecutivas | Satisfactorio |
| F03 | Bloqueo de origen no autorizado | Satisfactorio |
| F04 | Bloqueo de puerto no autorizado | Satisfactorio |
| F05 | Disponibilidad posterior a bloqueos | Satisfactorio |
| F06 | Reglas y contadores | Satisfactorio |
| F07 | Recuperación de conectividad | Satisfactorio |
| F08 | Conservación de servicios originales | Satisfactorio |

La comprobación complementaria de emisión de registros de bloqueo no fue satisfactoria, debido a que no se observaron mensajes del kernel con el prefijo configurado.

## 18. Incidencias y acciones correctivas

| ID | Incidencia | Acción | Estado |
|---|---|---|---|
| I01 | nftables no disponible inicialmente | Evaluación del kernel e instalación controlada | Resuelta |
| I02 | Fallo de conectividad externa WSL2 | Diagnóstico comparativo Windows/Ubuntu | Pendiente de causa definitiva |
| I03 | Solapamiento de redes Wi-Fi y WSL2 | Registro del hallazgo sin modificar rutas | Pendiente de evaluación |
| I04 | Descarga APT fallida | Descarga HTTPS desde Windows | Resuelta mediante alternativa |
| I05 | Concatenación accidental de comandos curl y Get-ChildItem | Repetición individual del comando | Resuelta |
| I06 | Instalación local APT con --no-download fallida | Instalación mediante dpkg | Resuelta |
| I07 | Reenvío IPv4 habilitado en namespace experimental | Deshabilitación exclusiva del parámetro experimental | Resuelta |
| I08 | Registros SEG11-DROP no observados | Verificación mediante contadores y documentación de limitación | Pendiente |
| I09 | Concatenación accidental de comandos docker ps | Repetición del comando de inventario | Resuelta |

Las incidencias se conservaron como parte de la trazabilidad experimental.

No se ocultaron errores ni se presentaron comprobaciones no realizadas como resultados satisfactorios.

## 19. Evidencias experimentales

Las evidencias se encuentran en:

`docs/seguridad/evidencias/issue_160/`

Se recibieron 96 capturas originales y se seleccionaron 85 para documentar los resultados, omitiendo 11 capturas redundantes.

Las capturas seleccionadas conservaron su contenido original durante el proceso de organización y renombrado.

| Etapa | Evidencias |
|---|---:|
| P01 | 11 |
| P02 | 20 |
| P03 | 11 |
| P04 | 7 |
| P05 | 5 |
| P06 | 9 |
| P07 | 7 |
| P08 | 15 |
| **Total** | **85** |

### 19.1. P01 — Diagnóstico inicial

| ID | Evidencia |
|---|---|
| 01 | [Interfaces de Windows](evidencias/issue_160/issue160_01_p01_interfaces_windows.png) |
| 02 | [Perfiles de red](evidencias/issue_160/issue160_02_p01_perfiles_red_windows.png) |
| 03 | [Puertos de escucha](evidencias/issue_160/issue160_03_p01_puertos_escucha_windows.png) |
| 04 | [Contenedores y redes iniciales](evidencias/issue_160/issue160_04_p01_contenedores_redes_iniciales.png) |
| 05 | [Volúmenes iniciales](evidencias/issue_160/issue160_05_p01_volumenes_iniciales.png) |
| 06 | [Entorno WSL y rutas](evidencias/issue_160/issue160_06_p01_entorno_wsl_rutas.png) |
| 07 | [Herramientas disponibles](evidencias/issue_160/issue160_07_p01_herramientas_disponibles.png) |
| 08 | [Capacidades del kernel](evidencias/issue_160/issue160_08_p01_capacidades_kernel.png) |
| 09 | [Política efectiva de Windows](evidencias/issue_160/issue160_09_p01_politica_efectiva_windows.png) |
| 10 | [Reglas PostgreSQL por puerto y nombre](evidencias/issue_160/issue160_10_p01_reglas_postgresql_por_puerto_nombre.png) |
| 11 | [Servicios iniciales de Ubuntu](evidencias/issue_160/issue160_11_p01_servicios_ubuntu_iniciales.png) |

### 19.2. P02 — Diseño e instalación

| ID | Evidencia |
|---|---|
| 12 | [Versiones de herramientas](evidencias/issue_160/issue160_12_p02_versiones_herramientas.png) |
| 13 | [Namespace temporal](evidencias/issue_160/issue160_13_p02_namespace_temporal.png) |
| 14 | [Simulación APT](evidencias/issue_160/issue160_14_p02_simulacion_apt.png) |
| 15 | [Incidencia de descarga APT](evidencias/issue_160/issue160_15_p02_incidencia_descarga_apt.png) |
| 16 | [Servicio enmascarado e instalación fallida](evidencias/issue_160/issue160_16_p02_servicio_enmascarado_instalacion_fallida.png) |
| 17 | [Conectividad Windows](evidencias/issue_160/issue160_17_p02_conectividad_windows.png) |
| 18 | [Conectividad WSL fallida](evidencias/issue_160/issue160_18_p02_conectividad_wsl_fallida.png) |
| 19 | [Solapamiento de rutas](evidencias/issue_160/issue160_19_p02_solapamiento_rutas_windows.png) |
| 20 | [Ping al gateway WSL](evidencias/issue_160/issue160_20_p02_ping_gateway_wsl.png) |
| 21 | [Firewall Hyper-V](evidencias/issue_160/issue160_21_p02_firewall_hyperv.png) |
| 22 | [URLs y hashes APT](evidencias/issue_160/issue160_22_p02_urls_hashes_apt.png) |
| 23 | [Descarga de paquetes desde Windows](evidencias/issue_160/issue160_23_p02_descarga_paquetes_windows.png) |
| 24 | [SHA-256 Windows](evidencias/issue_160/issue160_24_p02_sha256_windows.png) |
| 25 | [Incidencia APT local](evidencias/issue_160/issue160_25_p02_incidencia_apt_local.png) |
| 26 | [Copia y SHA-256 Ubuntu](evidencias/issue_160/issue160_26_p02_copia_sha256_ubuntu.png) |
| 27 | [Simulación dpkg](evidencias/issue_160/issue160_27_p02_simulacion_dpkg.png) |
| 28 | [Instalación dpkg](evidencias/issue_160/issue160_28_p02_instalacion_dpkg.png) |
| 29 | [Verificación de instalación](evidencias/issue_160/issue160_29_p02_verificacion_instalacion.png) |
| 30 | [Tabla nft temporal](evidencias/issue_160/issue160_30_p02_tabla_nft_temporal.png) |
| 31 | [Comprobaciones previas](evidencias/issue_160/issue160_31_p02_comprobaciones_previas.png) |

### 19.3. P03 — Preparación del laboratorio

| ID | Evidencia |
|---|---|
| 32 | [Creación de namespaces](evidencias/issue_160/issue160_32_p03_creacion_namespaces.png) |
| 33 | [Creación de veth](evidencias/issue_160/issue160_33_p03_creacion_veth.png) |
| 34 | [Direccionamiento de interfaces](evidencias/issue_160/issue160_34_p03_direccionamiento_interfaces.png) |
| 35 | [Rutas del laboratorio](evidencias/issue_160/issue160_35_p03_rutas_laboratorio.png) |
| 36 | [Ping de línea base](evidencias/issue_160/issue160_36_p03_ping_linea_base.png) |
| 37 | [Contenido sintético y hashes](evidencias/issue_160/issue160_37_p03_contenido_sintetico_hashes.png) |
| 38 | [Estado previo y reenvío](evidencias/issue_160/issue160_38_p03_servidor_previo_reenvio.png) |
| 39 | [Servicios aislados](evidencias/issue_160/issue160_39_p03_servicios_aislados.png) |
| 40 | [Corrección de reenvío IPv4](evidencias/issue_160/issue160_40_p03_correccion_reenvio_ipv4.png) |
| 41 | [Línea base HTTP autorizado](evidencias/issue_160/issue160_41_p03_linea_base_http_autorizado.png) |
| 42 | [Línea base HTTP no autorizado](evidencias/issue_160/issue160_42_p03_linea_base_http_no_autorizado.png) |

### 19.4. P04 — Implementación de firewall

| ID | Evidencia |
|---|---|
| 43 | [Respaldos iniciales](evidencias/issue_160/issue160_43_p04_respaldos_iniciales.png) |
| 44 | [Configuración nftables](evidencias/issue_160/issue160_44_p04_configuracion_nft.png) |
| 45 | [Sintaxis y hash](evidencias/issue_160/issue160_45_p04_sintaxis_hash_configuracion.png) |
| 46 | [Servicios antes del firewall](evidencias/issue_160/issue160_46_p04_servicios_antes_firewall.png) |
| 47 | [Reglas aplicadas](evidencias/issue_160/issue160_47_p04_reglas_aplicadas.png) |
| 48 | [Conciliación del entorno principal](evidencias/issue_160/issue160_48_p04_conciliacion_entorno_principal.png) |
| 49 | [Servicios después del firewall](evidencias/issue_160/issue160_49_p04_servicios_despues_firewall.png) |

### 19.5. P05 — Pruebas positivas

| ID | Evidencia |
|---|---|
| 50 | [Solicitud autorizada](evidencias/issue_160/issue160_50_p05_solicitud_autorizada.png) |
| 51 | [Contadores de primera solicitud](evidencias/issue_160/issue160_51_p05_contadores_primera_solicitud.png) |
| 52 | [Cinco solicitudes consecutivas](evidencias/issue_160/issue160_52_p05_cinco_solicitudes.png) |
| 53 | [Integridad del contenido](evidencias/issue_160/issue160_53_p05_integridad_contenido.png) |
| 54 | [Contadores finales](evidencias/issue_160/issue160_54_p05_contadores_finales.png) |

### 19.6. P06 — Pruebas negativas

| ID | Evidencia |
|---|---|
| 55 | [Bloqueo por origen TCP 18080](evidencias/issue_160/issue160_55_p06_bloqueo_origen_18080.png) |
| 56 | [Bloqueo por puerto TCP 18081](evidencias/issue_160/issue160_56_p06_bloqueo_puerto_18081.png) |
| 57 | [Bloqueo por origen y puerto](evidencias/issue_160/issue160_57_p06_bloqueo_origen_puerto_18081.png) |
| 58 | [Acceso autorizado posterior](evidencias/issue_160/issue160_58_p06_acceso_autorizado_posterior.png) |
| 59 | [Contadores y servicios activos](evidencias/issue_160/issue160_59_p06_contadores_servicios.png) |
| 60 | [Bloqueo ICMP](evidencias/issue_160/issue160_60_p06_bloqueo_icmp.png) |
| 61 | [Contador residual](evidencias/issue_160/issue160_61_p06_contador_residual.png) |
| 62 | [Registros del kernel no observados](evidencias/issue_160/issue160_62_p06_registros_kernel_no_observados.png) |
| 63 | [Acceso HTTP después de ICMP](evidencias/issue_160/issue160_63_p06_acceso_http_tras_icmp.png) |

### 19.7. P07 — Evaluación de infraestructura

| ID | Evidencia |
|---|---|
| 64 | [PostgreSQL local](evidencias/issue_160/issue160_64_p07_postgresql_local.png) |
| 65 | [Reglas PostgreSQL por aplicación y servicio](evidencias/issue_160/issue160_65_p07_reglas_postgresql_aplicacion_servicio.png) |
| 66 | [Timeout PostgreSQL desde WSL](evidencias/issue_160/issue160_66_p07_timeout_postgresql_wsl.png) |
| 67 | [Exposición Docker](evidencias/issue_160/issue160_67_p07_exposicion_docker.png) |
| 68 | [Puertos de escucha del proyecto](evidencias/issue_160/issue160_68_p07_puertos_escucha_proyecto.png) |
| 69 | [Conectividad TCP local](evidencias/issue_160/issue160_69_p07_conectividad_tcp_local.png) |
| 70 | [Servicios de Ubuntu](evidencias/issue_160/issue160_70_p07_servicios_ubuntu.png) |

### 19.8. P08 — Recuperación y cierre

| ID | Evidencia |
|---|---|
| 71 | [Respaldo de reglas y contadores](evidencias/issue_160/issue160_71_p08_respaldo_reglas_contadores.png) |
| 72 | [Retiro del firewall](evidencias/issue_160/issue160_72_p08_retiro_firewall.png) |
| 73 | [Recuperación HTTP](evidencias/issue_160/issue160_73_p08_recuperacion_http.png) |
| 74 | [Recuperación ICMP](evidencias/issue_160/issue160_74_p08_recuperacion_icmp.png) |
| 75 | [Registros y cierre HTTP 18080](evidencias/issue_160/issue160_75_p08_registros_cierre_http_18080.png) |
| 76 | [Registros y cierre HTTP 18081](evidencias/issue_160/issue160_76_p08_registros_cierre_http_18081.png) |
| 77 | [Ausencia de procesos](evidencias/issue_160/issue160_77_p08_ausencia_procesos.png) |
| 78 | [Eliminación de namespaces](evidencias/issue_160/issue160_78_p08_eliminacion_namespaces.png) |
| 79 | [Conciliación Ubuntu](evidencias/issue_160/issue160_79_p08_conciliacion_ubuntu.png) |
| 80 | [Redes Docker finales](evidencias/issue_160/issue160_80_p08_redes_docker_finales.png) |
| 81 | [Volúmenes Docker finales](evidencias/issue_160/issue160_81_p08_volumenes_docker_finales.png) |
| 82 | [Totales Docker](evidencias/issue_160/issue160_82_p08_totales_docker.png) |
| 83 | [Conciliación firewall Windows](evidencias/issue_160/issue160_83_p08_conciliacion_firewall_windows.png) |
| 84 | [PostgreSQL y Git final](evidencias/issue_160/issue160_84_p08_postgresql_git_final.png) |
| 85 | [Contenedores finales](evidencias/issue_160/issue160_85_p08_contenedores_finales.png) |

### 19.9. Revisión de información sensible — 03/12/2026
Se realizó una revisión visual de las 85 evidencias PNG publicadas en main, con apoyo de ChatGPT. Se corroboró la correspondencia de las 85 referencias documentales con los archivos incorporados mediante el PR #163.

| Indicador | Resultado |
|---|---:|
| Evidencias revisadas | 85/85 |
| Contraseñas visibles identificadas | 0 |
| Tokens JWT identificados | 0 |
| Llaves privadas identificadas | 0 |
| Credenciales de bases de datos identificadas | 0 |
| Imágenes que requieren censura de secretos de acceso | 0 |

Las capturas contienen direcciones IP privadas, interfaces, puertos, direcciones MAC, identificadores locales, nombres de redes, rutas de archivos, configuraciones nftables, datos sintéticos y hashes de integridad. No se identificaron secretos de acceso visibles.

Se corroboraron los contadores finales de aceptación y descarte, los registros de los servicios HTTP y la recuperación de conectividad. Los registros finales acreditan 17 respuestas HTTP satisfactorias durante todo el ciclo experimental: 13 correspondientes al puerto 18080 y cuatro al puerto 18081.

La revisión se limita al contenido visual de las evidencias y no constituye una auditoría exhaustiva de secretos del repositorio.

## 20. Limitaciones y riesgos residuales

- La implementación corresponde a un laboratorio dentro de una misma computadora.
- Los namespaces representan entornos de red independientes, pero no servidores físicos remotos.
- Los servicios HTTP utilizados contienen información sintética y no corresponden a la API o las bases de datos reales.
- No se aplicó una política definitiva de firewall a la infraestructura distribuida del proyecto.
- No se verificó accesibilidad desde otros equipos físicos o desde Internet.
- No se comprobó de forma exhaustiva la exposición de servicios mediante IPv6.
- La política experimental utiliza una regla de denegación residual que bloquea nuevas solicitudes ICMP, incluyendo tráfico que podría ser necesario en una configuración IPv6 definitiva.
- Las reglas de origen, interfaz y puerto no sustituyen los mecanismos criptográficos de autenticación.
- La política de salida del laboratorio es permisiva.
- No se realizaron pruebas de carga, saturación o resistencia frente a ataques.
- No se observaron registros del kernel con el prefijo SEG11-DROP.
- La conectividad externa de WSL2 permanece pendiente de resolución.
- El solapamiento de redes es una hipótesis de la incidencia, no una causa demostrada.
- PostgreSQL nativo continúa escuchando en todas las interfaces.
- El timeout hacia PostgreSQL desde WSL2 no acredita por sí mismo un bloqueo causado por Windows Firewall.
- Los servicios detenidos no pudieron evaluarse durante su funcionamiento.
- La conciliación del firewall de Windows se basó en políticas y cantidades, no en una comparación exhaustiva de cada regla.
- Los paquetes nftables permanecen instalados y su servicio continúa enmascarado.

## 21. Criterios de aceptación

| Criterio | Estado |
|---|---|
| Diagnóstico inicial documentado | Cumplido |
| Política de firewall justificada | Cumplido |
| Reglas implementadas en laboratorio | Cumplido |
| Conexiones autorizadas satisfactorias | Cumplido |
| Conexiones no autorizadas bloqueadas | Cumplido |
| Contadores verificados | Cumplido |
| Configuración reproducible incorporada | Cumplido |
| Registro de bloqueos del kernel | Parcial: regla configurada, emisión no observada |
| Recuperación comprobada | Cumplido |
| Servicios originales conservados | Cumplido |
| Evaluación local de infraestructura | Cumplido |
| Evidencias organizadas | Cumplido |
| Correspondencia de referencias de evidencias | Cumplido: 85/85 |
| Documentación técnica | Incorporada en main |
| Bitácora de IA | Actualizada |
| Registro de decisiones | Actualizado: DEC-048 |
| Pull Request de implementación | Integrado — #163 |
| GitHub Actions | Python CI #402 — Success |
| Política aplicada a nodos definitivos | Pendiente |
| Revisión visual de información sensible | Cumplido: 85/85 evidencias |

La validación experimental local se considera completada. Los resultados acreditan el funcionamiento de las reglas de filtrado, los contadores de aceptación y descarte, la recuperación de las comunicaciones y la conservación de los recursos originales evaluados.

La emisión efectiva de registros de bloqueo del kernel permanece sin acreditar.

El cumplimiento integral de la rúbrica deberá evaluarse después de aplicar y comprobar la política de exposición mínima en la infraestructura definitiva.

**Estado experimental:** Completado.
**Estado de la rúbrica SEG-11:** Corregir.

## 22. Uso de inteligencia artificial

Se utilizó ChatGPT como herramienta de apoyo para:

- Planeación del laboratorio experimental.
- Selección y explicación de herramientas.
- Diseño de la política de firewall.
- Preparación de comandos.
- Interpretación de resultados.
- Diagnóstico de errores de conectividad e instalación.
- Propuesta de instalación mediante paquetes locales.
- Diseño de pruebas positivas y negativas.
- Procedimientos de recuperación.
- Organización y renombrado de evidencias.
- Elaboración de documentación técnica.

La responsable ejecutó directamente los comandos, revisó sus salidas, recopiló las evidencias y verificó la integridad de la configuración incorporada al repositorio.

La IA no ejecutó directamente modificaciones sobre los equipos ni sustituyó la revisión humana de seguridad.

El uso de IA se encuentra registrado en `docs/bitacora_ia.md`, vinculado al Issue #160, DEC-048 y commit de implementación `4217d59`.

## 23. Integración futura

Para aplicar SEG-11 a la arquitectura definitiva será necesario:

1. Identificar los nodos, interfaces y redes reales.
2. Inventariar los servicios que deben permanecer accesibles.
3. Definir los orígenes autorizados para API, SSH y bases de datos.
4. Determinar la necesidad de publicaciones Docker y traducción de direcciones.
5. Coordinar la política de firewall con SEG-12 y SEG-13.
6. Establecer procedimientos de recuperación y administración.
7. Aplicar las reglas adaptadas a cada nodo.
8. Verificar conexiones desde orígenes autorizados y no autorizados.
9. Comprobar la exposición efectiva desde otros equipos.
10. Documentar las reglas definitivas y las evidencias de integración.
11. Comprobar la emisión efectiva de registros de bloqueo y su relación con SEG-18.
12. Verificar la exposición efectiva de PostgreSQL y MongoDB desde orígenes autorizados y no autorizados.
13. Registrar los resultados y pendientes en el seguimiento de integración definitiva de infraestructura y Seguridad.

No debe trasladarse directamente la configuración experimental a los nodos definitivos sin revisar sus dependencias y requisitos de conectividad.

## 24. Trazabilidad

| Elemento | Referencia |
|---|---|
| Rúbrica | SEG-11 |
| Issue | [#160](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/issues/160) |
| Rama | feature/seg11-firewall |
| Configuración reproducible | [seg11_firewall.nft](configuraciones/seg11/seg11_firewall.nft) |
| Documento técnico | docs/seguridad/seg11_firewall.md |
| Evidencias | evidencias/issue_160/ |
| Antecedente SEG-08 | Issue #20 |
| Antecedente SEG-09 | Issue #24 |
| Antecedente SEG-10 | Issue #33 |
| Antecedente SEG-26 | Issue #139 |
| Antecedente SEG-30 | Issue #55 |
| Bitácora IA | docs/bitacora_ia.md |
| Registro de decisiones | docs/registro_decisiones.md |
| Decisión técnica | DEC-048 |
| Commit de implementación | `4217d59` |
| Commit de trazabilidad | `f47a859` |
| Commit de sincronización con main | `b5f4a88` |
| Commit de vinculación del PR | `592694c1e740f603b84218fd4e5081df0421ba5b` |
| Pull Request | [#163](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/163) |
| GitHub Actions | [Python CI #402 — Success](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47028697219) |
| Merge commit | `e6c67a5b423029178b91323e72e33c69b4a3f5ce` |
| Integración en main | Completada el 02/12/2026 |
| Estado experimental | Completado |
| Integración definitiva | Pendiente |

## 25. Conclusión

Se implementó y verificó satisfactoriamente una política de firewall mediante nftables dentro de un laboratorio aislado de Ubuntu WSL2.
Los resultados demostraron que es posible restringir conexiones por interfaz, dirección de origen y puerto de destino, manteniendo disponibles las comunicaciones expresamente autorizadas.
Se obtuvieron nueve solicitudes HTTP autorizadas satisfactorias con el firewall activo, tres conexiones TCP no autorizadas bloqueadas y tres solicitudes ICMP descartadas.
Los contadores de nftables confirmaron el descarte de doce paquetes y 792 bytes. También se comprobó la integridad del contenido sintético recibido.
El retiro controlado de las reglas permitió recuperar las cuatro conexiones HTTP originales y la conectividad ICMP, conservando los procesos HTTP durante la comparación experimental.
La conciliación final confirmó la conservación de los servicios originales, las interfaces principales, las cantidades de recursos Docker y las políticas observadas del firewall de Windows.
Las ocho etapas experimentales quedaron ejecutadas y respaldadas mediante 85 evidencias PNG y una configuración nftables reproducible, incluyendo las incidencias y limitaciones identificadas.
La implementación original fue incorporada en main mediante el PR #163, con Python CI #402 satisfactorio. Se consolidó su trazabilidad mediante DEC-048 y se verificó la correspondencia de las 85 referencias de evidencias.
La implementación constituye una base técnica reproducible para establecer una política de exposición mínima dentro del proyecto Cafeterías UAA.
La emisión efectiva de registros de bloqueo del kernel permanece sin acreditar. La política definitiva deberá adaptarse a los servicios, interfaces, direcciones y comunicaciones reales, en coordinación con SEG-12 y SEG-13.
Los pendientes se conservarán en el seguimiento de integración definitiva de infraestructura y Seguridad.

**Estado experimental:** Completado.
**Integración de la implementación en main:** Completada.
**Integración definitiva de firewall:** Pendiente.
**Estado de la rúbrica SEG-11:** Corregir.

El cierre experimental no acredita un despliegue definitivo.