# SEG-12 — Diseño y verificación de NAT según topología

## 1. Información general

| Campo | Valor |
|---|---|
| Proyecto | Cafeterías UAA |
| Materia | Seguridad en Sistemas de Cómputo I |
| Bloque | 3 — Redes y comunicaciones |
| Rúbrica | SEG-12 — Diseñar NAT según topología |
| Requisito | Justificar y configurar traducción de direcciones si corresponde a infraestructura |
| Evidencia solicitada | Diagrama/reglas y prueba |
| Entrega original | Segunda, 18/11/2026 |
| Fecha límite | 04/12/2026 |
| Ejecución experimental | 02/12/2026 (hora local; algunas respuestas HTTP muestran 03/12 en GMT) |
| Responsable | @carii-tr |
| Issue | [#164](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/issues/164) |
| Rama | `feature/seg12-nat-topologia` |
| Base de trabajo | `537d018` |
| Main incorporado durante la sincronización | `ff6d211` |
| Decisión técnica | DEC-049 |
| Estado | Validación experimental local completada e integrada en main; evaluación definitiva pendiente |
| Estado de la rúbrica | Corregir, hasta confirmar la necesidad de NAT en la infraestructura definitiva |
| Pull Request | [#168](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/168) — integrado en main |

## 2. Objetivo

Analizar dónde resulta necesaria la traducción de direcciones de red en Cafeterías UAA y verificar SNAT, masquerade y DNAT mediante nftables en un laboratorio IPv4 aislado. Comprobar la interacción entre traducción, enrutamiento y filtrado, la integridad de las respuestas y la recuperación de la configuración inicial.

## 3. Alcance y restricciones

El trabajo comprende ocho etapas, P01–P08: diagnóstico, diseño, preparación, SNAT, DNAT, restricciones, evaluación de la topología y recuperación. Las pruebas utilizan servicios HTTP sintéticos, dos segmentos privados y tres namespaces en Ubuntu WSL2. No se modifica el NAT de Windows, Hyper-V o Docker Desktop, ni se publican bases de datos o servicios reales. No se conecta el laboratorio a Internet, no se altera deliberadamente la red institucional y no se habilita reenvío global. La validación no equivale a una implementación en nodos físicos definitivos.

## 4. Fundamentos técnicos

| Mecanismo | Función | Aplicación experimental |
|---|---|---|
| Enrutamiento | Selecciona el siguiente salto y transporta paquetes entre redes | Rutas específicas y reenvío IPv4 en el router |
| SNAT | Modifica la dirección de origen | `postrouting`, IP de salida fija |
| Masquerade | Selecciona la dirección de origen de la interfaz de salida | Alternativa a SNAT fijo |
| DNAT | Modifica la dirección y, si procede, el puerto de destino | `prerouting`, publicación sintética |
| Firewall | Permite o descarta tráfico según reglas | Cadena `forward` con política `drop` |
| Conntrack | Mantiene estado de conexiones y asociaciones NAT | Traducción de respuesta y `ct status dnat` |

NAT no cifra ni autentica conexiones y no sustituye al firewall. En nftables, la primera coincidencia NAT establece la asociación de traducción de una conexión; los siguientes paquetes utilizan el estado de conntrack. Por eso los contadores de cadenas NAT no equivalen al volumen completo de tráfico. Las reglas de filtrado, en cambio, contabilizan los paquetes que las atraviesan y coinciden.

## 5. Antecedentes

- SEG-08: HTTPS/TLS (#20).
- SEG-09: SSH con llaves (#24).
- SEG-10: túnel SSH (#33).
- SEG-11: firewall aislado (#160, PR #163, DEC-048), que permitió disponer de nftables y comprobar namespaces y veth.
- SEG-26: descubrimiento autorizado (#139).
- SEG-30: auditoría Docker (#55).
- DAT-11 y DAT-12: fragmentación y replicación PostgreSQL.

Se reutilizan herramientas instaladas en SEG-11; no fue necesario instalar paquetes adicionales. El antecedente de solapamiento entre Wi-Fi y WSL2 no se corrige en esta actividad.

## 6. Herramientas y organización

| Herramienta | Versión observada |
|---|---|
| Ubuntu WSL2 | 24.04.2 LTS |
| Kernel | 6.6.87.1-microsoft-standard-WSL2 |
| nftables | 1.0.9 |
| iproute2 | 6.1.0 |
| Python | 3.12.3 |
| curl | 8.5.0 |
| PowerShell / Docker | Herramientas existentes; sin instalación adicional |

Terminales: PowerShell normal para Git y Docker; PowerShell administrador para consultas Windows; Ubuntu 1 para configuración y pruebas; Ubuntu 2 y 3 para servicios HTTP interno y externo. Los comandos Linux que modifican reglas se ejecutan exclusivamente mediante `ip netns exec seg12-router` o en el namespace temporal de diagnóstico. Los archivos de trabajo se conservan en `~/seg12-lab/`.

## 7. Topología experimental

```mermaid
flowchart LR
    A["seg12-interno<br/>10.212.12.2/24<br/>s12-int · HTTP 18080"]
    B["seg12-router<br/>s12-r-int: 10.212.12.1/24<br/>s12-r-ext: 10.212.13.1/24<br/>IPv4 forwarding · nftables"]
    C["seg12-externo<br/>10.212.13.2/24<br/>s12-ext · HTTP 18080"]
    A <-->|"veth · 10.212.12.0/24"| B
    B <-->|"veth · 10.212.13.0/24"| C
```

| Namespace | Interfaz | IPv4 | Reenvío |
|---|---|---|---|
| seg12-interno | s12-int | 10.212.12.2/24 | 0 |
| seg12-router | s12-r-int | 10.212.12.1/24 | 1 |
| seg12-router | s12-r-ext | 10.212.13.1/24 | 1 |
| seg12-externo | s12-ext | 10.212.13.2/24 | 0 |

El nodo externo es un segmento simulado, no Internet. Los extremos actúan como cliente y servidor, reduciendo los cinco componentes lógicos a tres namespaces. No existen rutas predeterminadas IPv4 en el laboratorio ni enlaces con interfaces físicas o redes Docker.

## 8. P01 — Diagnóstico inicial

### 8.1. Docker y Windows

PowerShell normal:

```powershell
docker ps -a --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
docker network ls
[PSCustomObject]@{
    ContenedoresTotales = @(docker ps -aq).Count
    ContenedoresActivos = @(docker ps -q).Count
    Redes = @(docker network ls -q).Count
    Volumenes = @(docker volume ls -q).Count
}
```

Resultado: 16 contenedores, uno activo (`cafeterias-dat12-n1r`, healthy, sin publicación), 15 detenidos, ocho redes y 40 volúmenes.

PowerShell administrador:

```powershell
Get-NetNat | Format-List
Get-NetNatStaticMapping | Format-Table -AutoSize
Get-NetIPInterface -AddressFamily IPv4 | Format-Table InterfaceAlias, InterfaceIndex, ConnectionState, Forwarding -AutoSize
Get-NetRoute -AddressFamily IPv4 | Sort-Object InterfaceIndex, DestinationPrefix | Format-Table InterfaceAlias, DestinationPrefix, NextHop, RouteMetric -AutoSize
```

No se observaron registros mediante los dos cmdlets NAT; esto no descarta mecanismos internos de WSL2, HNS o Docker. Las nueve interfaces consultadas tenían reenvío IPv4 deshabilitado. Se observó la coexistencia de Wi-Fi `192.168.0.0/24`, WSL `192.168.0.0/20`, red host-only `192.168.56.0/24` y direccionamiento link-local de Tailscale. El solapamiento Wi-Fi/WSL no demuestra por sí solo la causa de problemas de conectividad.

### 8.2. Linux y capacidades

```bash
cat /etc/os-release
uname -r
nft --version
ip -V
python3 --version
curl --version | head -n 1
systemctl is-enabled nftables.service
systemctl is-active nftables.service
zcat /proc/config.gz | grep -E '^CONFIG_(NET_NS|VETH|NETFILTER|NF_TABLES|NF_CONNTRACK|NF_NAT|NFT_NAT|NFT_MASQ|NFT_REDIR|NFT_CT|NF_TABLES_IPV4|NF_TABLES_INET)='
ip -br addr
ip -4 route
sudo ip netns list
sysctl net.ipv4.ip_forward
sudo nft list ruleset
systemctl is-active ssh.service ssh.socket apache2.service
```

| Capacidad | Valor |
|---|---|
| NET_NS, VETH, NETFILTER, NF_CONNTRACK, NF_NAT | y |
| NF_TABLES, NF_TABLES_INET, NF_TABLES_IPV4, NFT_NAT, NFT_MASQ | y |
| NFT_CT, NFT_REDIR | m |

Doce opciones configuradas; la comprobación funcional se realiza en etapas posteriores. El servicio nftables estaba enmascarado e inactivo. El entorno principal tenía `lo`, `eth0` (192.168.4.154/20), ruta predeterminada vía 192.168.0.1, reenvío IPv4 en 1, ningún namespace registrado y ninguna regla nftables visible. SSH service, SSH socket y Apache estaban activos. Ausencia de reglas nftables visibles no equivale a ausencia de todos los controles de seguridad.

## 9. P02 — Diseño y justificación

Se seleccionaron las redes `10.212.12.0/24` y `10.212.13.0/24`, sin solapamiento con las subredes Docker identificadas (172.17.0.0/16 a 172.22.0.0/16). Se verificó la capacidad de crear cadenas NAT en un namespace efímero.

```powershell
docker network ls -q | ForEach-Object {
    docker network inspect $_ --format '{{.Name}} | {{range .IPAM.Config}}{{.Subnet}} {{end}}'
}
```

```bash
sudo unshare --net -- bash -c '
set -e
nft add table ip seg12_prueba
nft "add chain ip seg12_prueba prerouting { type nat hook prerouting priority dstnat; policy accept; }"
nft "add chain ip seg12_prueba postrouting { type nat hook postrouting priority srcnat; policy accept; }"
nft list table ip seg12_prueba
nft delete table ip seg12_prueba
'
echo "Codigo de salida: $?"
sudo ip netns list
sudo nft list ruleset
sysctl net.ipv4.ip_forward
```

Resultado: código 0, cadenas creadas y retiradas, estado principal conservado. La prueba de cadenas no demuestra traducción efectiva hasta P04/P05.

| Flujo | Original | Traducido esperado |
|---|---|---|
| SNAT | Origen 10.212.12.2 | Origen 10.212.13.1 |
| Masquerade | Origen 10.212.12.2 | IP de s12-r-ext: 10.212.13.1 |
| DNAT | Destino 10.212.13.1:19080 | Destino 10.212.12.2:18080 |

## 10. P03 — Preparación del laboratorio

### 10.1. Namespaces, interfaces y rutas

Ejecutar únicamente en equipo autorizado y con los nombres experimentales disponibles. No reutilizar namespaces ajenos. Detenerse ante cualquier error.

```bash
sudo ip netns add seg12-interno
sudo ip netns add seg12-router
sudo ip netns add seg12-externo
for ns in seg12-interno seg12-router seg12-externo; do
    sudo ip -n "$ns" link set lo up
done
sudo ip link add s12-int type veth peer name s12-r-int
sudo ip link add s12-ext type veth peer name s12-r-ext
sudo ip link set s12-int netns seg12-interno
sudo ip link set s12-r-int netns seg12-router
sudo ip link set s12-ext netns seg12-externo
sudo ip link set s12-r-ext netns seg12-router
sudo ip -n seg12-interno addr add 10.212.12.2/24 dev s12-int
sudo ip -n seg12-router addr add 10.212.12.1/24 dev s12-r-int
sudo ip -n seg12-router addr add 10.212.13.1/24 dev s12-r-ext
sudo ip -n seg12-externo addr add 10.212.13.2/24 dev s12-ext
sudo ip -n seg12-interno link set s12-int up
sudo ip -n seg12-router link set s12-r-int up
sudo ip -n seg12-router link set s12-r-ext up
sudo ip -n seg12-externo link set s12-ext up
sudo ip -n seg12-interno route add 10.212.13.0/24 via 10.212.12.1
sudo ip -n seg12-externo route add 10.212.12.0/24 via 10.212.13.1
sudo ip netns exec seg12-router sysctl -w net.ipv4.ip_forward=1
sudo ip netns exec seg12-interno sysctl -w net.ipv4.ip_forward=0
sudo ip netns exec seg12-externo sysctl -w net.ipv4.ip_forward=0
for ns in seg12-interno seg12-router seg12-externo; do
    sudo ip -n "$ns" -br addr
    sudo ip -n "$ns" -4 route
    sudo ip netns exec "$ns" sysctl net.ipv4.ip_forward
done
```

### 10.2. Conectividad sin NAT

```bash
sudo ip netns exec seg12-interno ping -c 3 10.212.12.1
sudo ip netns exec seg12-externo ping -c 3 10.212.13.1
sudo ip netns exec seg12-interno ping -c 3 10.212.13.2
sudo ip netns exec seg12-externo ping -c 3 10.212.12.2
sudo ip netns exec seg12-router nft list ruleset
sudo nft list ruleset
```

Las cuatro pruebas ICMP fueron satisfactorias (12/12 paquetes, 0 % de pérdida). TTL 64 hacia router y 63 entre segmentos, consistente con un salto. Sin reglas NAT ni filtro experimental inicial; el entorno principal conservó interfaces, rutas y reenvío.

### 10.3. Servicios sintéticos

```bash
mkdir -p ~/seg12-lab/{interno,externo,logs,config}
cat > ~/seg12-lab/interno/index.html <<'DATA'
{"proyecto":"Cafeterias UAA","prueba":"SEG-12","servicio":"interno","datos":"sinteticos"}
DATA
cat > ~/seg12-lab/externo/index.html <<'DATA'
{"proyecto":"Cafeterias UAA","prueba":"SEG-12","servicio":"externo","datos":"sinteticos"}
DATA
wc -c ~/seg12-lab/{interno,externo}/index.html
sha256sum ~/seg12-lab/{interno,externo}/index.html
```

Ubuntu 2:

```bash
sudo ip netns exec seg12-interno sudo -u "$USER" python3 -u -m http.server 18080 --bind 10.212.12.2 --directory "$HOME/seg12-lab/interno" 2>&1 | tee "$HOME/seg12-lab/logs/servidor_interno.log"
```

Ubuntu 3:

```bash
sudo ip netns exec seg12-externo sudo -u "$USER" python3 -u -m http.server 18080 --bind 10.212.13.2 --directory "$HOME/seg12-lab/externo" 2>&1 | tee "$HOME/seg12-lab/logs/servidor_externo.log"
```

Ubuntu 1:

```bash
for ns in seg12-interno seg12-externo seg12-router; do
    sudo ip netns exec "$ns" ss -ltnp
done
sudo ss -ltnp | grep ':18080' || echo 'Sin escucha TCP 18080'
```

Ambos servicios escuchaban en sus respectivas direcciones. Cada respuesta sintética tiene 90 bytes (incluyendo salto de línea).

### 10.4. Línea base HTTP

```bash
sudo ip netns exec seg12-interno curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.2:18080/
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.12.2:18080/
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.1:19080/
echo "Codigo de salida curl: $?"
cat ~/seg12-lab/logs/servidor_{interno,externo}.log
```

| Prueba | Resultado | Origen registrado |
|---|---|---|
| LB01 interno → externo | HTTP 200 | 10.212.12.2 |
| LB02 externo → interno | HTTP 200 | 10.212.13.2 |
| LB03 puerto 19080 antes de publicación | Sin conexión | No llega al servidor interno |

La línea base de registros se confirma también en P04. Las respuestas directas prueban que el enrutamiento puede funcionar sin NAT.

## 11. P04 — SNAT estático y masquerade

### 11.1. Respaldo y configuración inicial

```bash
sudo ip netns exec seg12-router nft list ruleset > ~/seg12-lab/config/router_antes_nat.nft
sudo nft list ruleset > ~/seg12-lab/config/principal_antes_nat.nft
wc -c ~/seg12-lab/config/*antes_nat.nft
cat ~/seg12-lab/logs/servidor_{interno,externo}.log
```

Respaldos iniciales de cero bytes. Archivo original: [seg12_snat.nft](configuraciones/seg12/seg12_snat.nft).

```nft
table ip seg12_nat {
    chain prerouting {
        type nat hook prerouting priority dstnat;
        policy accept;
    }
    chain postrouting {
        type nat hook postrouting priority srcnat;
        policy accept;
        oifname "s12-r-ext" ip saddr 10.212.12.2 ip daddr 10.212.13.2 tcp dport 18080 counter snat to 10.212.13.1
    }
}
```

La regla limita la traducción a interfaz, origen, destino y puerto. Para reproducir, copiar los archivos originales desde `configuraciones/seg12/` a `~/seg12-lab/config/` antes de las pruebas. Los fragmentos ilustrativos del documento no sustituyen los archivos verificados por hash.

```bash
sudo ip netns exec seg12-router nft --check --file "$HOME/seg12-lab/config/seg12_snat.nft"
echo "Codigo de validacion: $?"
# Aplicar solo si la validacion devuelve 0.
sudo ip netns exec seg12-router nft --file "$HOME/seg12-lab/config/seg12_snat.nft"
echo "Codigo de aplicacion: $?"
sudo ip netns exec seg12-router nft -a list ruleset
sudo ip netns exec seg12-interno curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.2:18080/
tail -n 10 ~/seg12-lab/logs/servidor_externo.log
sudo ip netns exec seg12-router nft -a list chain ip seg12_nat postrouting
```

Validación y aplicación: código 0. Handle 3. HTTP 200, 90 bytes; origen observado 10.212.13.1 frente a 10.212.12.2 de la línea base. Contador de 0 a 1 paquete / 60 bytes.

```bash
sudo nft list ruleset > ~/seg12-lab/config/principal_durante_snat.nft
diff -u ~/seg12-lab/config/principal_antes_nat.nft ~/seg12-lab/config/principal_durante_snat.nft
echo "Codigo de comparacion: $?"
sysctl net.ipv4.ip_forward
sudo ip netns exec seg12-router nft -a list table ip seg12_nat > ~/seg12-lab/logs/p04_snat_estatico.txt
```

Comparación código 0; reenvío principal 1. Respaldo de 361 bytes.

### 11.2. Masquerade

Archivo original: [seg12_masquerade.nft](configuraciones/seg12/seg12_masquerade.nft).

```nft
replace rule ip seg12_nat postrouting handle 3 oifname "s12-r-ext" ip saddr 10.212.12.2 ip daddr 10.212.13.2 tcp dport 18080 counter masquerade
```

**Verificar el handle vigente antes de aplicar.** El 3 corresponde exclusivamente a la ejecución documentada; si cambia, preparar una copia adaptada para esa ejecución, sin alterar el original versionado.

```bash
sudo ip netns exec seg12-router nft -a list chain ip seg12_nat postrouting
sudo ip netns exec seg12-router nft --check --file "$HOME/seg12-lab/config/seg12_masquerade.nft"
# Aplicar solo si se confirmo el handle y la validacion es correcta.
sudo ip netns exec seg12-router nft --file "$HOME/seg12-lab/config/seg12_masquerade.nft"
sudo ip netns exec seg12-interno curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.2:18080/
tail -n 10 ~/seg12-lab/logs/servidor_externo.log
sudo ip netns exec seg12-router nft -a list chain ip seg12_nat postrouting
sudo ip netns exec seg12-router nft -a list table ip seg12_nat > ~/seg12-lab/logs/p04_masquerade.txt
```

Validación y aplicación código 0; contador 1 paquete / 60 bytes; HTTP 200, 90 bytes. Respaldo 352 bytes. La IP de salida permaneció fija durante el experimento; no se verificó un cambio dinámico de dirección.

| Hora local | Mecanismo | Origen observado |
|---|---|---|
| 22:58:27 | Sin NAT | 10.212.12.2 |
| 23:03:27 | SNAT | 10.212.13.1 |
| 23:08:40 | Masquerade | 10.212.13.1 |

## 12. P05 — DNAT e integridad

### 12.1. Restauración de SNAT y publicación

Archivo [seg12_restaurar_snat.nft](configuraciones/seg12/seg12_restaurar_snat.nft): sustituye masquerade por SNAT fijo en handle 3. Confirmar el handle antes de aplicar.

```bash
sudo ip netns exec seg12-router nft -a list chain ip seg12_nat postrouting
sudo ip netns exec seg12-router nft --check --file "$HOME/seg12-lab/config/seg12_restaurar_snat.nft"
# Solo con validacion correcta y handle confirmado:
sudo ip netns exec seg12-router nft --file "$HOME/seg12-lab/config/seg12_restaurar_snat.nft"
sudo ip netns exec seg12-router nft -a list ruleset
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.1:19080/
echo "Codigo de salida curl: $?"
```

Restauración correcta; puerto 19080 antes de DNAT: curl 7, rechazo tras 1 ms.

Archivo original [seg12_dnat.nft](configuraciones/seg12/seg12_dnat.nft):

```nft
add rule ip seg12_nat prerouting iifname "s12-r-ext" ip saddr 10.212.13.2 ip daddr 10.212.13.1 tcp dport 19080 counter dnat to 10.212.12.2:18080
```

```bash
sudo ip netns exec seg12-router nft --check --file "$HOME/seg12-lab/config/seg12_dnat.nft"
# Solo si la validacion devuelve 0:
sudo ip netns exec seg12-router nft --file "$HOME/seg12-lab/config/seg12_dnat.nft"
sudo ip netns exec seg12-router nft -a list ruleset
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.1:19080/
tail -n 10 ~/seg12-lab/logs/servidor_interno.log
sudo ip netns exec seg12-router nft -a list chain ip seg12_nat prerouting
```

Validación y aplicación código 0, DNAT handle 5. El cliente solicita `10.212.13.1:19080`; recibe HTTP 200 del servicio interno de 90 bytes. El servidor interno escucha en `10.212.12.2:18080` y registra origen 10.212.13.2. Primer contador DNAT: 1 paquete / 60 bytes. La dirección y puerto traducidos se acreditan por la regla aplicada, destino solicitado, servicio alcanzado y contador, no por una captura de paquetes en el enlace.

### 12.2. Integridad del contenido

```bash
sudo ip netns exec seg12-externo curl --noproxy '*' --fail --silent --show-error --connect-timeout 3 --max-time 5 http://10.212.13.1:19080/ > ~/seg12-lab/logs/respuesta_dnat.html
echo "Codigo de salida curl: $?"
wc -c ~/seg12-lab/interno/index.html ~/seg12-lab/logs/respuesta_dnat.html
sha256sum ~/seg12-lab/interno/index.html ~/seg12-lab/logs/respuesta_dnat.html
cmp ~/seg12-lab/interno/index.html ~/seg12-lab/logs/respuesta_dnat.html
echo "Codigo de comparacion: $?"
```

Ambos archivos de 90 bytes. curl y cmp: código 0. SHA-256 idéntico:

`8325a8053ab0ad4ce7f963bd120a8ef2e49d1e908e7b03f2c01c700d4671180b`

### 12.3. Coexistencia y aislamiento

```bash
sudo ip netns exec seg12-interno curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.2:18080/
tail -n 10 ~/seg12-lab/logs/servidor_externo.log
sudo ip netns exec seg12-router nft -a list table ip seg12_nat
sudo ip netns exec seg12-router nft -a list table ip seg12_nat > ~/seg12-lab/logs/p05_snat_dnat.txt
sudo ip netns exec seg12-router nft list table ip seg12_nat > ~/seg12-lab/config/seg12_nat_aplicado.nft
sudo nft list ruleset > ~/seg12-lab/config/principal_durante_dnat.nft
diff -u ~/seg12-lab/config/principal_antes_nat.nft ~/seg12-lab/config/principal_durante_dnat.nft
sysctl net.ipv4.ip_forward
```

SNAT continúa devolviendo HTTP 200, origen observado 10.212.13.1. Contadores: SNAT 1/60, DNAT 2/120 (paquetes/bytes). Respaldos 506 y 451 bytes, respectivamente. Comparación del entorno principal código 0 y reenvío 1.

## 13. P06 — Pruebas negativas y restricciones

### 13.1. Comportamiento previo al filtro

```bash
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.12.2:18080/
echo "Codigo de salida curl: $?"
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.1:19081/
echo "Codigo de salida curl: $?"
```

Acceso directo HTTP 200 (curl 0); puerto 19081 sin publicación, curl 7. El segundo resultado no se atribuye a un firewall: no había regla DNAT ni escucha en ese puerto del router.

### 13.2. Política de filtrado independiente

Archivo [seg12_forward.nft](configuraciones/seg12/seg12_forward.nft):

```nft
table ip seg12_filtro {
    chain forward {
        type filter hook forward priority filter;
        policy drop;
        ct state invalid counter drop
        ct state established,related counter accept
        iifname "s12-r-int" oifname "s12-r-ext" ip saddr 10.212.12.2 ip daddr 10.212.13.2 tcp dport 18080 ct state new counter accept
        iifname "s12-r-ext" oifname "s12-r-int" ip saddr 10.212.13.2 ip daddr 10.212.12.2 tcp dport 18080 ct status dnat ct state new counter accept
        counter drop
    }
}
```

`ct status dnat` diferencia una conexión traducida de una conexión directa al mismo destino y puerto. La cadena `forward` filtra paquetes después de la traducción de destino y antes de SNAT en postrouting. No controla por sí misma tráfico local del router (input/output). Las conexiones establecidas o relacionadas se permiten antes de evaluar reglas para conexiones nuevas.

```bash
sudo ip netns exec seg12-router nft --check --file "$HOME/seg12-lab/config/seg12_forward.nft"
# Solo con validacion correcta:
sudo ip netns exec seg12-router nft --file "$HOME/seg12-lab/config/seg12_forward.nft"
sudo ip netns exec seg12-router nft -a list ruleset
```

Validación y aplicación código 0. Ambas tablas coexisten.

### 13.3. Pruebas con filtro activo

```bash
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.12.2:18080/
echo "Codigo de salida curl: $?"
sudo ip netns exec seg12-router nft -a list chain ip seg12_filtro forward
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.1:19080/
echo "Codigo de salida curl: $?"
sudo ip netns exec seg12-interno curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.2:18080/
echo "Codigo de salida curl: $?"
sudo ip netns exec seg12-interno ping -c 3 10.212.12.1
sudo ip netns exec seg12-interno ping -c 3 -W 1 10.212.13.2
echo "Codigo de salida ping: $?"
```

| Prueba | Resultado observado |
|---|---|
| Acceso directo externo → interno | curl 28, timeout 3003 ms |
| DNAT autorizado | HTTP 200, curl 0, 90 bytes |
| SNAT autorizado | HTTP 200, curl 0, 90 bytes |
| ICMP hacia router local | 3/3, 0 % pérdida |
| ICMP entre segmentos | 0/3, 100 % pérdida, ping 1 |

Tras el intento TCP directo, el contador residual pasó a 3 paquetes / 180 bytes. Tras ICMP entre segmentos, a 6 paquetes / 432 bytes: diferencia de 3 paquetes / 252 bytes consistente con las tres solicitudes ICMP.

### 13.4. Contadores finales antes de recuperación

```bash
tail -n 10 ~/seg12-lab/logs/servidor_interno.log
tail -n 10 ~/seg12-lab/logs/servidor_externo.log
sudo ip netns exec seg12-router nft -a list table ip seg12_nat
sudo ip netns exec seg12-router nft -a list table ip seg12_filtro
sudo ip netns exec seg12-router nft -a list ruleset > ~/seg12-lab/logs/p06_nat_firewall.txt
sudo nft list ruleset > ~/seg12-lab/config/principal_durante_filtro.nft
diff -u ~/seg12-lab/config/principal_antes_nat.nft ~/seg12-lab/config/principal_durante_filtro.nft
sysctl net.ipv4.ip_forward
```

| Tabla | Regla | Handle | Paquetes | Bytes |
|---|---|---:|---:|---:|
| NAT | SNAT | 3 | 2 | 120 |
| NAT | DNAT | 5 | 3 | 180 |
| Filtro | Invalid drop | 2 | 0 | 0 |
| Filtro | Established/related accept | 3 | 22 | 1870 |
| Filtro | Interno → externo new accept | 4 | 1 | 60 |
| Filtro | DNAT new accept | 5 | 1 | 60 |
| Filtro | Residual drop | 6 | 6 | 432 |

Filtro: 24 paquetes aceptados / 1990 bytes y seis descartados / 432 bytes; total 30 paquetes / 2422 bytes. Estas proporciones describen exclusivamente las pruebas, no una medición de rendimiento. Los contadores SNAT y DNAT corresponden a las reglas vigentes tras restaurar SNAT; no suman las pruebas de versiones anteriores. La comparación principal devolvió código 0 y el reenvío permaneció en 1.

## 14. P07 — Evaluación de la infraestructura de Cafeterías UAA

### 14.1. Configuración declarada

```powershell
$composeFiles = @(git ls-files | Where-Object { $_ -match '(?i)(docker-compose|compose).*\.ya?ml$' })
$composeFiles
foreach ($archivo in $composeFiles) {
    Write-Host "`n=== $archivo ==="
    Select-String -LiteralPath $archivo -Pattern '^\s*ports:' -Context 0,5
}
```

Siete archivos Compose identificados. Seis publicaciones locales declaradas:

| Archivo | Publicaciones host → contenedor |
|---|---|
| backend/compose.yaml | 127.0.0.1:8001 → 8000 |
| backend/mongodb/compose.yaml | 127.0.0.1:27018 → 27017 |
| database/postgresql/fragmentacion/compose.yaml | 127.0.0.1:5433, 5434, 5435, 5436 → 5432 de N0, N1, N2, N3 respectivamente |
| database/postgresql/replicacion/compose.yaml | No se observó sección ports |
| database/postgresql/failover_dat16/compose.yaml | No se observó sección ports |
| database/postgresql/particion_red_dat17/compose.yaml | No se observó sección ports |
| database/postgresql/resincronizacion_dat18/compose.yaml | No se observó sección ports |

La inspección corresponde a la configuración versionada; no acredita ejecución de todos los servicios.

### 14.2. Redes y publicaciones configuradas

```powershell
docker network ls -q | ForEach-Object {
    docker network inspect $_ --format 'Red={{.Name}} | Driver={{.Driver}} | Interna={{.Internal}} | Opciones={{json .Options}}'
}
docker ps -aq | ForEach-Object {
    docker inspect $_ --format 'Contenedor={{.Name}} | Estado={{.State.Status}} | Red={{.HostConfig.NetworkMode}} | Publicaciones={{json .HostConfig.PortBindings}}'
}
```

Seis redes driver bridge, una host y una null. `Internal=false` en las redes consultadas; la red bridge predeterminada muestra `com.docker.network.bridge.enable_ip_masquerade=true`. Esta opción no demuestra traducción efectiva de paquetes durante la consulta ni configura necesariamente todas las redes igual. Cinco contenedores detenidos tenían publicaciones locales de PostgreSQL/MongoDB. La réplica activa DAT-12 no tiene publicación. No se observó escucha local de FastAPI en el conjunto de puertos consultado. Docker gestiona las publicaciones declaradas; no se requieren reglas DNAT manuales adicionales para reproducir esas publicaciones locales.

### 14.3. Windows y PostgreSQL

```powershell
$puertos = @(22,443,5432,5433,5434,5435,5436,8000,8001,27017,27018)
Get-NetTCPConnection -State Listen | Where-Object { $_.LocalPort -in $puertos } | Sort-Object LocalPort,LocalAddress | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize
Get-Service -Name '*postgres*' | Format-Table Name,Status,StartType -AutoSize
Test-NetConnection -ComputerName 127.0.0.1 -Port 5432
```

| Puerto | Escucha | PID |
|---|---|---:|
| 22 | ::1, 127.0.0.1 | 27284 |
| 5432 | ::, 0.0.0.0 | 7308 |

`postgresql-x64-18`: Running, Automatic, TCP local True. Una dirección de escucha amplia no acredita accesibilidad desde otras máquinas; requiere evaluación autorizada del firewall y las rutas. No se modificó PostgreSQL.

### 14.4. Decisiones de enrutamiento

```bash
sudo ip -n seg12-interno route get 10.212.13.2
sudo ip -n seg12-externo route get 10.212.12.2
sudo ip -n seg12-router route get 10.212.12.2
sudo ip -n seg12-router route get 10.212.13.2
```

| Origen | Destino | Siguiente salto | Interfaz | IP fuente elegida |
|---|---|---|---|---|
| Interno | 10.212.13.2 | 10.212.12.1 | s12-int | 10.212.12.2 |
| Externo | 10.212.12.2 | 10.212.13.1 | s12-ext | 10.212.13.2 |
| Router | 10.212.12.2 | Directo | s12-r-int | 10.212.12.1 |
| Router | 10.212.13.2 | Directo | s12-r-ext | 10.212.13.1 |

Cuatro decisiones de ruta coherentes con el diseño. `route get` no demuestra por sí solo NAT ni conectividad bajo el filtro.

## 15. P08 — Recuperación y cierre controlado

### 15.1. Respaldo y retiro del firewall

```bash
sudo ip netns exec seg12-router nft -a list ruleset > ~/seg12-lab/logs/p08_reglas_finales.txt
sudo ip netns exec seg12-router nft list ruleset > ~/seg12-lab/config/seg12_configuracion_final.nft
sha256sum ~/seg12-lab/config/seg12_configuracion_final.nft
sudo ip netns exec seg12-router nft delete table ip seg12_filtro
echo "Codigo de eliminacion: $?"
sudo ip netns exec seg12-router nft -a list ruleset
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.12.2:18080/
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.1:19080/
```

El respaldo final de 1017 bytes conserva contadores históricos de P06. Eliminación de filtro código 0; la tabla NAT permaneció. Acceso directo recuperado HTTP 200 a las 23:32:41 y DNAT HTTP 200 a las 23:32:56.

### 15.2. Retiro de NAT y comprobación de recuperación

```bash
sudo ip netns exec seg12-router nft delete table ip seg12_nat
echo "Codigo de eliminacion: $?"
sudo ip netns exec seg12-router nft list ruleset
sudo ip netns exec seg12-interno curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.2:18080/
tail -n 5 ~/seg12-lab/logs/servidor_externo.log
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.13.1:19080/
echo "Codigo de salida curl: $?"
sudo ip netns exec seg12-externo curl --noproxy '*' -i --connect-timeout 3 --max-time 5 http://10.212.12.2:18080/
sudo ip netns exec seg12-interno ping -c 3 10.212.13.2
sudo ip netns exec seg12-externo ping -c 3 10.212.12.2
```

Eliminación código 0; ninguna regla visible en el router. Interno → externo HTTP 200 a las 23:33:42; el servidor observa nuevamente 10.212.12.2. Puerto anteriormente publicado 19080: curl 7, rechazo tras 4 ms. Externo → interno HTTP 200 a las 23:34:14. ICMP 6/6, 0 % pérdida y TTL 63 en ambos sentidos. Se utilizaron conexiones nuevas; no se vació conntrack globalmente.

### 15.3. Limpieza de recursos

Detener los servidores en Ubuntu 2 y 3 mediante Ctrl+C. Comprobar que no quedan procesos antes de eliminar los namespaces:

```bash
sudo ip netns pids seg12-interno
sudo ip netns pids seg12-externo
sudo ip netns pids seg12-router
ls -lh ~/seg12-lab/logs/
# Solo cuando no queden procesos experimentales:
sudo ip netns delete seg12-interno
sudo ip netns delete seg12-externo
sudo ip netns delete seg12-router
sudo ip netns list
ip -br addr
ip -4 route
```

Ambos servidores detenidos, sin PIDs restantes, tres namespaces retirados y pares veth eliminados. Registros conservados: respaldos de SNAT, masquerade, SNAT/DNAT, NAT/firewall, configuración final, respuesta DNAT y dos logs HTTP. Los registros finales muestran ocho solicitudes HTTP 200 en el servidor interno y seis en el externo (14 respuestas satisfactorias durante todo el ciclo, incluyendo línea base y recuperación).

### 15.4. Conciliación final

```bash
sudo nft list ruleset > ~/seg12-lab/config/principal_despues_nat.nft
diff -u ~/seg12-lab/config/principal_antes_nat.nft ~/seg12-lab/config/principal_despues_nat.nft
echo "Codigo de comparacion: $?"
sysctl net.ipv4.ip_forward
systemctl is-active ssh.service ssh.socket apache2.service
systemctl is-enabled nftables.service
systemctl is-active nftables.service
```

Repetir inventario Docker de P01, consultas NAT y reenvío Windows, y prueba local PostgreSQL de P07. Los resultados se consolidan en la sección 20. Se conserva `~/seg12-lab/` para documentación y reproducción; no se pretende eliminar los paquetes nftables instalados en SEG-11.

## 16. Matriz consolidada de pruebas

| ID | Prueba | Esperado | Observado | Estado |
|---|---|---|---|---|
| N01 | Comunicación sin NAT | Línea base | ICMP 12/12; HTTP 2/2 | Satisfactorio |
| N02 | SNAT de origen | IP traducida | 10.212.13.1 | Satisfactorio |
| N03 | Respuesta SNAT | HTTP 200 | 90 bytes | Satisfactorio |
| N04 | DNAT IP y puerto | Servicio interno | HTTP 200 desde publicación 19080 | Satisfactorio |
| N05 | Integridad DNAT | SHA-256 coincidente | 90 bytes, cmp 0 | Satisfactorio |
| N06 | Puerto no publicado | Sin conexión | 19081, curl 7 | Satisfactorio |
| N07 | Acceso directo no autorizado | Bloqueado | curl 28, 3003 ms, contador 3/180 | Satisfactorio |
| N08 | Comunicación fuera de reglas NAT | Sin traducción indebida | ICMP local 3/3 sin incremento de coincidencias atribuible a ICMP; ICMP reenviado 0/3 por filtro | Satisfactorio dentro del alcance |
| N09 | Reglas y contadores | Coincidentes | NAT 5/300; filtro 24 aceptados y 6 descartados | Satisfactorio |
| N10 | Recuperación | Restauración comportamiento | Acceso directo, origen original, DNAT retirado, ICMP 6/6 | Satisfactorio |
| N11 | Infraestructura original | Conservada | Conciliación de elementos evaluados | Satisfactorio |
| Complementaria | Masquerade | IP de salida | 10.212.13.1, HTTP 200 | Satisfactorio |

N08 se limita a los flujos probados: no constituye inspección exhaustiva de todas las traducciones posibles.

## 17. Comparación de mecanismos y recuperación

```mermaid
flowchart LR
    A["Cliente 10.212.12.2"] --> B["Router SNAT o masquerade"] --> C["Servidor externo<br/>origen observado: 10.212.13.1"]
    D["Cliente externo 10.212.13.2<br/>destino solicitado: 10.212.13.1:19080"] --> E["Router DNAT"] --> F["Servidor interno<br/>10.212.12.2:18080"]
```

| Escenario | IP origen observada en servidor externo | Hora local |
|---|---|---|
| Línea base | 10.212.12.2 | 22:58:27 |
| SNAT estático | 10.212.13.1 | 23:03:27 |
| Masquerade | 10.212.13.1 | 23:08:40 |
| SNAT restaurado | 10.212.13.1 | 23:17:04 |
| SNAT con filtro | 10.212.13.1 | 23:22:56 |
| Recuperación sin NAT | 10.212.12.2 | 23:33:42 |

| Comunicación | Línea base | NAT + filtro | Solo NAT en recuperación | Sin ambos |
|---|---|---|---|---|
| HTTP interno → externo | 200 | 200 | No repetida | 200 |
| HTTP externo → interno directo | 200 | Bloqueada | 200 | 200 |
| Router 19080 | Sin conexión | 200 | 200 | Sin conexión |
| ICMP entre segmentos | 6/6 entre segmentos (12/12 incluyendo router local en P03) | 0/3 en dirección probada | No repetido | 6/6 |

El acceso directo se recupera al quitar el firewall incluso con NAT activo. La publicación desaparece al retirar DNAT. Enrutamiento directo sigue siendo suficiente para las conexiones autorizadas entre redes con rutas compatibles. El filtro, no NAT, es el mecanismo que bloqueó el acceso directo.

## 18. Propuesta de arquitectura del proyecto

```mermaid
flowchart TD
    A["Flutter móvil / web / escritorio"] -->|HTTPS| B["Acceso controlado<br/>Firewall · proxy o DNAT si corresponde"]
    B --> C["FastAPI"]
    C -->|Red privada autorizada| D["PostgreSQL N0–N3 y réplicas"]
    C -->|Red privada autorizada| E["MongoDB analítico"]
    F["Administración autorizada"] -->|SSH o túnel privado| B
```

Diagrama conceptual; no representa un despliegue confirmado.

| Comunicación | Necesidad de NAT | Justificación |
|---|---|---|
| Flutter → FastAPI | Condicional | HTTPS y punto de acceso alcanzable; proxy o DNAT solo si requiere atravesar un límite de direccionamiento |
| Host → FastAPI Docker | Gestionada por Docker | Publicación local 8001→8000 declarada |
| Host → PostgreSQL/MongoDB Docker | Gestionada por Docker | Mantener publicaciones de localhost necesarias para desarrollo |
| API → PostgreSQL | No necesariamente | Red privada y rutas autorizadas, evitar traducción adicional |
| Primario → réplicas | No necesariamente | Preferir conectividad privada directa y direcciones de nodos identificables |
| Backend/alimentación → MongoDB | No necesariamente | Conectividad privada y ACL |
| Administración SSH | No necesariamente | Acceso privado/túnel autorizado, sin publicación indiscriminada |
| Red privada → otra red/Internet | Condicional | SNAT fijo o masquerade según direccionamiento y rutas de retorno |
| Publicación externa de API | Condicional | Evaluar proxy inverso, DNAT o acceso directo protegido |
| Publicación de bases de datos a Internet | No recomendada | Restringir a componentes autorizados |

La opción recomendada es evitar NAT adicional entre componentes internos cuando existan rutas privadas válidas. Antes de aplicar una regla real deben confirmarse IP, interfaz, puertos, rutas de retorno, autorización y requisitos de SEG-11 y SEG-13. Un proxy inverso es una alternativa de publicación de aplicación, no un sinónimo de DNAT. La decisión definitiva depende del despliegue acordado por el equipo.

## 19. Configuraciones originales e integridad

| Archivo | Bytes | SHA-256 |
|---|---:|---|
| [seg12_snat.nft](configuraciones/seg12/seg12_snat.nft) | 346 | `0689a07e2c77cab9bb4b0fe975d21f7e6ace741eecf25fc05b4cfb9dbeec0b24` |
| [seg12_masquerade.nft](configuraciones/seg12/seg12_masquerade.nft) | 144 | `324bb6a9470c02bb1b16c99d0414697426ff6817aa4f4310fd7ba78a688732d8` |
| [seg12_restaurar_snat.nft](configuraciones/seg12/seg12_restaurar_snat.nft) | 153 | `40e421fa25c52fdea14eac7383f9236cfa696382d9559571166907d4a6ea568b` |
| [seg12_dnat.nft](configuraciones/seg12/seg12_dnat.nft) | 145 | `57db91b591c813bbf84759489ee3251d3063d270e1d5ead3df54d92a3c7a8e38` |
| [seg12_forward.nft](configuraciones/seg12/seg12_forward.nft) | 523 | `7825d6d3fcee8e7f0670e89a2651255f34aa13e89234106b8c5e77e2ca585bea` |
| [seg12_nat_aplicado.nft](configuraciones/seg12/seg12_nat_aplicado.nft) | 451 | `9165a15978a59cc6c63c368ff4cacc6a07d4c27b03a903c7bf03a0a049450ef0` |
| [seg12_configuracion_final.nft](configuraciones/seg12/seg12_configuracion_final.nft) | 1017 | `dd0f7301e1677bf68b0d6a1ae9e19702b42266542307d73038597ef416a0e052` |
| Total | 2779 | 7/7 coincidencias |

Los primeros cinco archivos se ejecutan en el orden de P04–P06, no simultáneamente ni mediante un comodín. Los dos últimos son instantáneas de reglas con contadores históricos, conservadas como respaldo; no se ejecutan encima de las tablas existentes. No se presume que los handles sean idénticos en otra ejecución. No aplicar en el namespace principal.

La copia original desde WSL se comprobó en Windows con `Get-FileHash -Algorithm SHA256`. Los tamaños y hashes reportados coinciden con los originales. La integridad de los siete archivos nftables dentro del commit `5bed577` se verificó mediante la comparación de los identificadores de los blobs de Git con los archivos originales, utilizando `git hash-object --no-filters` y `git rev-parse`. Los siete archivos presentaron coincidencia exacta (7/7), acreditando la conservación de sus bytes originales.


## 20. Conciliación de infraestructura

| Indicador | Inicial | Final |
|---|---|---|
| Contenedores Docker | 16 | 16 |
| Activos / detenidos | 1 / 15 | 1 / 15 |
| Redes / volúmenes | 8 / 40 | 8 / 40 |
| Réplica DAT-12 | Healthy | Healthy |
| Namespaces registrados | 0 | 0 |
| Interfaces principales | lo, eth0 | lo, eth0 |
| IPv4 eth0 | 192.168.4.154/20 | 192.168.4.154/20 |
| Gateway | 192.168.0.1 | 192.168.0.1 |
| Reenvío IPv4 principal | 1 | 1 |
| Reglas nftables principales visibles | Ninguna | Ninguna |
| SSH service/socket, Apache | Activos | Activos |
| nftables.service | masked, inactive | masked, inactive |
| Get-NetNat / StaticMapping | Sin registros | Sin registros |
| Reenvío IPv4 de interfaces Windows consultadas | Disabled | Disabled |
| PostgreSQL nativo | Running, Automatic | Running, Automatic |
| TCP localhost:5432 (P07/P08) | True | True |

La comparación de reglas nftables principales devolvió código 0. Las comprobaciones de inventario y estado no constituyen una comparación exhaustiva de todos los recursos, reglas Windows o servicios del sistema.

## 21. Índice de evidencias

Se seleccionaron 84 imágenes PNG de 89 originales. Se omitieron cinco redundantes (una P02, tres P03 y una P04). Las 84 imágenes seleccionadas conservan sus bytes originales; se contrastaron los SHA-256 con el ZIP fuente. Los nombres conservan la fecha y hora de captura. Los enlaces siguientes son relativos a este documento y corresponden a los nombres del ZIP organizado. No se generaron capturas artificiales.

| Etapa | Evidencias |
|---|---:|
| P01 — Diagnóstico inicial | 8 |
| P02 — Diseño y justificación | 2 |
| P03 — Preparación del laboratorio | 12 |
| P04 — SNAT y masquerade | 13 |
| P05 — DNAT | 10 |
| P06 — Pruebas negativas | 13 |
| P07 — Evaluación de topología | 7 |
| P08 — Recuperación y cierre | 17 |
| CONFIG — Inventario y hashes de configuraciones | 2 |
| Total | 84 |

### P01 — Diagnóstico inicial

- [01 — inventario contenedores](evidencias/issue_164/seg12_p01_01_inventario_contenedores_2026-12-02T223857.png)
- [02 — redes volumenes](evidencias/issue_164/seg12_p01_02_redes_volumenes_2026-12-02T223913.png)
- [03 — consulta nat windows](evidencias/issue_164/seg12_p01_03_consulta_nat_windows_2026-12-02T224259.png)
- [04 — interfaces rutas windows](evidencias/issue_164/seg12_p01_04_interfaces_rutas_windows_2026-12-02T224304.png)
- [05 — versiones herramientas](evidencias/issue_164/seg12_p01_05_versiones_herramientas_2026-12-02T224337.png)
- [06 — capacidades kernel nat](evidencias/issue_164/seg12_p01_06_capacidades_kernel_nat_2026-12-02T224402.png)
- [07 — estado inicial ubuntu](evidencias/issue_164/seg12_p01_07_estado_inicial_ubuntu_2026-12-02T224433.png)
- [08 — servicios originales](evidencias/issue_164/seg12_p01_08_servicios_originales_2026-12-02T224439.png)

### P02 — Diseño y justificación

- [01 — subredes docker](evidencias/issue_164/seg12_p02_01_subredes_docker_2026-12-02T224835.png)
- [02 — prueba cadenas nat](evidencias/issue_164/seg12_p02_02_prueba_cadenas_nat_2026-12-02T224845.png)

### P03 — Preparación del laboratorio

- [01 — creacion namespaces](evidencias/issue_164/seg12_p03_01_creacion_namespaces_2026-12-02T225049.png)
- [02 — asignacion veth](evidencias/issue_164/seg12_p03_02_asignacion_veth_2026-12-02T225109.png)
- [03 — direccionamiento ipv4](evidencias/issue_164/seg12_p03_03_direccionamiento_ipv4_2026-12-02T225129.png)
- [04 — rutas reenvio](evidencias/issue_164/seg12_p03_04_rutas_reenvio_2026-12-02T225205.png)
- [05 — icmp hacia router](evidencias/issue_164/seg12_p03_05_icmp_hacia_router_2026-12-02T225229.png)
- [06 — icmp entre segmentos](evidencias/issue_164/seg12_p03_06_icmp_entre_segmentos_2026-12-02T225237.png)
- [07 — aislamiento inicial](evidencias/issue_164/seg12_p03_07_aislamiento_inicial_2026-12-02T225252.png)
- [08 — archivos sinteticos hashes](evidencias/issue_164/seg12_p03_08_archivos_sinteticos_hashes_2026-12-02T225457.png)
- [09 — escucha servicios](evidencias/issue_164/seg12_p03_09_escucha_servicios_2026-12-02T225819.png)
- [10 — http interno externo](evidencias/issue_164/seg12_p03_10_http_interno_externo_2026-12-02T225832.png)
- [11 — http externo interno](evidencias/issue_164/seg12_p03_11_http_externo_interno_2026-12-02T225847.png)
- [12 — puerto dnat sin publicar](evidencias/issue_164/seg12_p03_12_puerto_dnat_sin_publicar_2026-12-02T225854.png)

### P04 — SNAT y masquerade

- [01 — respaldos linea base](evidencias/issue_164/seg12_p04_01_respaldos_linea_base_2026-12-02T230216.png)
- [02 — configuracion snat hash](evidencias/issue_164/seg12_p04_02_configuracion_snat_hash_2026-12-02T230250.png)
- [03 — validacion snat](evidencias/issue_164/seg12_p04_03_validacion_snat_2026-12-02T230302.png)
- [04 — aplicacion snat](evidencias/issue_164/seg12_p04_04_aplicacion_snat_2026-12-02T230321.png)
- [05 — http snat](evidencias/issue_164/seg12_p04_05_http_snat_2026-12-02T230336.png)
- [06 — origen traducido snat](evidencias/issue_164/seg12_p04_06_origen_traducido_snat_2026-12-02T230348.png)
- [07 — contador snat](evidencias/issue_164/seg12_p04_07_contador_snat_2026-12-02T230407.png)
- [08 — aislamiento snat](evidencias/issue_164/seg12_p04_08_aislamiento_snat_2026-12-02T230422.png)
- [09 — configuracion validacion masquerade](evidencias/issue_164/seg12_p04_09_configuracion_validacion_masquerade_2026-12-02T230808.png)
- [10 — aplicacion masquerade](evidencias/issue_164/seg12_p04_10_aplicacion_masquerade_2026-12-02T230832.png)
- [11 — http masquerade](evidencias/issue_164/seg12_p04_11_http_masquerade_2026-12-02T230847.png)
- [12 — origen contador masquerade](evidencias/issue_164/seg12_p04_12_origen_contador_masquerade_2026-12-02T230911.png)
- [13 — respaldos snat masquerade](evidencias/issue_164/seg12_p04_13_respaldos_snat_masquerade_2026-12-02T230927.png)

### P05 — DNAT

- [01 — restauracion snat](evidencias/issue_164/seg12_p05_01_restauracion_snat_2026-12-02T231445.png)
- [02 — puerto antes dnat](evidencias/issue_164/seg12_p05_02_puerto_antes_dnat_2026-12-02T231504.png)
- [03 — configuracion dnat hash](evidencias/issue_164/seg12_p05_03_configuracion_dnat_hash_2026-12-02T231531.png)
- [04 — validacion dnat](evidencias/issue_164/seg12_p05_04_validacion_dnat_2026-12-02T231548.png)
- [05 — aplicacion dnat](evidencias/issue_164/seg12_p05_05_aplicacion_dnat_2026-12-02T231602.png)
- [06 — http dnat](evidencias/issue_164/seg12_p05_06_http_dnat_2026-12-02T231615.png)
- [07 — registro contador dnat](evidencias/issue_164/seg12_p05_07_registro_contador_dnat_2026-12-02T231631.png)
- [08 — integridad sha256 dnat](evidencias/issue_164/seg12_p05_08_integridad_sha256_dnat_2026-12-02T231655.png)
- [09 — coexistencia snat dnat](evidencias/issue_164/seg12_p05_09_coexistencia_snat_dnat_2026-12-02T231714.png)
- [10 — respaldos aislamiento dnat](evidencias/issue_164/seg12_p05_10_respaldos_aislamiento_dnat_2026-12-02T231743.png)

### P06 — Pruebas negativas

- [01 — acceso directo antes filtro](evidencias/issue_164/seg12_p06_01_acceso_directo_antes_filtro_2026-12-02T232021.png)
- [02 — puerto no publicado](evidencias/issue_164/seg12_p06_02_puerto_no_publicado_2026-12-02T232030.png)
- [03 — configuracion forward hash](evidencias/issue_164/seg12_p06_03_configuracion_forward_hash_2026-12-02T232100.png)
- [04 — validacion forward](evidencias/issue_164/seg12_p06_04_validacion_forward_2026-12-02T232111.png)
- [05 — aplicacion forward](evidencias/issue_164/seg12_p06_05_aplicacion_forward_2026-12-02T232151.png)
- [06 — acceso directo bloqueado](evidencias/issue_164/seg12_p06_06_acceso_directo_bloqueado_2026-12-02T232224.png)
- [07 — contador descarte tcp](evidencias/issue_164/seg12_p06_07_contador_descarte_tcp_2026-12-02T232236.png)
- [08 — dnat con firewall](evidencias/issue_164/seg12_p06_08_dnat_con_firewall_2026-12-02T232249.png)
- [09 — snat con firewall](evidencias/issue_164/seg12_p06_09_snat_con_firewall_2026-12-02T232305.png)
- [10 — icmp local y bloqueado](evidencias/issue_164/seg12_p06_10_icmp_local_y_bloqueado_2026-12-02T232432.png)
- [11 — registros contadores nat](evidencias/issue_164/seg12_p06_11_registros_contadores_nat_2026-12-02T232448.png)
- [12 — contadores firewall respaldo](evidencias/issue_164/seg12_p06_12_contadores_firewall_respaldo_2026-12-02T232504.png)
- [13 — aislamiento firewall](evidencias/issue_164/seg12_p06_13_aislamiento_firewall_2026-12-02T232518.png)

### P07 — Evaluación de topología

- [01 — inventario compose](evidencias/issue_164/seg12_p07_01_inventario_compose_2026-12-02T232740.png)
- [02 — publicaciones compose](evidencias/issue_164/seg12_p07_02_publicaciones_compose_2026-12-02T232748.png)
- [03 — opciones redes docker](evidencias/issue_164/seg12_p07_03_opciones_redes_docker_2026-12-02T232810.png)
- [04 — publicaciones contenedores](evidencias/issue_164/seg12_p07_04_publicaciones_contenedores_2026-12-02T232830.png)
- [05 — puertos escucha windows](evidencias/issue_164/seg12_p07_05_puertos_escucha_windows_2026-12-02T232847.png)
- [06 — postgresql local](evidencias/issue_164/seg12_p07_06_postgresql_local_2026-12-02T232907.png)
- [07 — decisiones enrutamiento](evidencias/issue_164/seg12_p07_07_decisiones_enrutamiento_2026-12-02T232921.png)

### P08 — Recuperación y cierre

- [01 — respaldo final hash](evidencias/issue_164/seg12_p08_01_respaldo_final_hash_2026-12-02T233201.png)
- [02 — retiro firewall](evidencias/issue_164/seg12_p08_02_retiro_firewall_2026-12-02T233216.png)
- [03 — recuperacion acceso directo](evidencias/issue_164/seg12_p08_03_recuperacion_acceso_directo_2026-12-02T233249.png)
- [04 — dnat sin firewall](evidencias/issue_164/seg12_p08_04_dnat_sin_firewall_2026-12-02T233301.png)
- [05 — retiro nat](evidencias/issue_164/seg12_p08_05_retiro_nat_2026-12-02T233321.png)
- [06 — recuperacion origen snat](evidencias/issue_164/seg12_p08_06_recuperacion_origen_snat_2026-12-02T233355.png)
- [07 — retiro publicacion dnat](evidencias/issue_164/seg12_p08_07_retiro_publicacion_dnat_2026-12-02T233407.png)
- [08 — http directo sin nat](evidencias/issue_164/seg12_p08_08_http_directo_sin_nat_2026-12-02T233420.png)
- [09 — recuperacion icmp](evidencias/issue_164/seg12_p08_09_recuperacion_icmp_2026-12-02T233458.png)
- [10 — detencion servidor interno](evidencias/issue_164/seg12_p08_10_detencion_servidor_interno_2026-12-02T233511.png)
- [11 — detencion servidor externo](evidencias/issue_164/seg12_p08_11_detencion_servidor_externo_2026-12-02T233516.png)
- [12 — procesos registros finales](evidencias/issue_164/seg12_p08_12_procesos_registros_finales_2026-12-02T233604.png)
- [13 — eliminacion namespaces](evidencias/issue_164/seg12_p08_13_eliminacion_namespaces_2026-12-02T233621.png)
- [14 — conciliacion ubuntu](evidencias/issue_164/seg12_p08_14_conciliacion_ubuntu_2026-12-02T233650.png)
- [15 — conciliacion docker](evidencias/issue_164/seg12_p08_15_conciliacion_docker_2026-12-02T233713.png)
- [16 — conciliacion nat windows](evidencias/issue_164/seg12_p08_16_conciliacion_nat_windows_2026-12-02T233732.png)
- [17 — disponibilidad postgresql](evidencias/issue_164/seg12_p08_17_disponibilidad_postgresql_2026-12-02T233748.png)

### CONFIG — Inventario y hashes de configuraciones

- [01 — inventario archivos nft](evidencias/issue_164/seg12_config_01_inventario_archivos_nft_2026-12-02T234042.png)
- [02 — hashes archivos nft](evidencias/issue_164/seg12_config_02_hashes_archivos_nft_2026-12-02T234049.png)

### Revisión de información sensible — 03/12/2026

Se realizó una revisión visual de las 84 evidencias PNG publicadas en main, con apoyo de ChatGPT. Se corroboró la correspondencia entre los 84 nombres registrados en el documento y los archivos relacionados con el PR #168.

| Indicador | Resultado |
|---|---:|
| Evidencias revisadas | 84/84 |
| Contraseñas visibles identificadas | 0 |
| Tokens JWT identificados | 0 |
| Llaves privadas identificadas | 0 |
| Credenciales de bases de datos identificadas | 0 |
| Imágenes que requieren censura de secretos de acceso | 0 |

Las capturas contienen direcciones IP privadas, interfaces, puertos, identificadores locales, configuraciones nftables, datos sintéticos y hashes de integridad. Los nombres de las variables de credenciales de MongoDB aparecen sin sus valores reales; las solicitudes de contraseña de sudo no muestran las contraseñas introducidas.

Se conservan las evidencias originales para acreditar los procedimientos ante los docentes. Se recomienda minimizar los identificadores personales y los detalles de redes ajenas al laboratorio si las capturas se distribuyen fuera del contexto académico. Esta revisión se limita al contenido visual de las imágenes y no constituye una auditoría exhaustiva de secretos del repositorio.

## 22. Criterios de aceptación

- [x] Diagnóstico inicial documentado.
- [x] Necesidad o ausencia de NAT justificada según topología, dentro del alcance evaluado.
- [x] Diagrama de arquitectura experimental.
- [x] Reglas de traducción documentadas y reproducibles, con precondiciones de ejecución.
- [x] Traducción SNAT comprobada experimentalmente.
- [x] Traducción DNAT comprobada experimentalmente.
- [x] Direcciones y puertos antes y después acreditados por reglas, registros, solicitudes y servicio alcanzado; sin captura exhaustiva de paquetes.
- [x] Conexiones autorizadas satisfactorias.
- [x] Restricciones de acceso verificadas.
- [x] Reglas y contadores comprobados.
- [x] Diferenciación entre NAT, enrutamiento y firewall documentada.
- [x] Procedimiento de recuperación comprobado.
- [x] Servicios e infraestructura originales conservados en los elementos evaluados.
- [x] Documento técnico, configuraciones y evidencias incorporados en main mediante el PR #168.
- [x] Bitácora IA y registro de decisiones actualizados.
- [x] Pull Request vinculado.
- [x] GitHub Actions del PR #168 satisfactorio (Python CI #414).
- [x] Revisión visual de las 84 evidencias sin identificar secretos de acceso visibles.
- [ ] Evaluación de la necesidad de NAT en la infraestructura definitiva y aplicación cuando corresponda.

## 23. Limitaciones y riesgos residuales

- Se utilizaron namespaces de una misma máquina WSL2, no nodos físicos distribuidos.
- La red externa se simuló con direccionamiento privado; no se probó acceso real a Internet.
- Las pruebas utilizan HTTP sintético, no FastAPI, PostgreSQL ni MongoDB reales a través de las reglas experimentales.
- Masquerade se comprobó sin cambios de dirección IP de salida.
- No se realizó captura de paquetes; los resultados se respaldan con registros de aplicación, reglas y contadores.
- Las pruebas se limitaron a IPv4 y flujos concretos; no son pruebas de rendimiento, saturación ni auditoría completa.
- El filtro controla reenvío; no implementa una política completa input/output del router ni la totalidad de SEG-13.
- El puerto no publicado fue inaccesible por falta de escucha/traducción; no debe confundirse con el descarte acreditado por el filtro.
- Las reglas NAT dependen del estado de conntrack; retirar reglas no elimina automáticamente asociaciones previas. Se verificaron conexiones nuevas.
- No se modificó ni se diagnosticó exhaustivamente el mecanismo NAT de WSL2, Hyper-V o Docker Desktop.
- `Get-NetNat` sin registros no acredita ausencia de NAT en Windows. Las opciones de Docker no equivalen a una captura de tráfico traducido.
- PostgreSQL nativo continúa escuchando en todas las interfaces; la accesibilidad remota no se acreditó.
- La conciliación preserva los indicadores observados, no prueba identidad de todos los estados internos del sistema.
- No se ha confirmado la necesidad definitiva de NAT por nodo ni la aprobación de la propuesta por el equipo.
- La revisión visual de evidencias y el CI del repositorio no sustituyen la validación de la infraestructura definitiva.

## 24. Trazabilidad y uso de IA

| Elemento | Referencia |
|---|---|
| Issue | #164 |
| Rama | `feature/seg12-nat-topologia` |
| Base | `537d018` |
| Antecedente | SEG-11, #160, PR #163, DEC-048 |
| Documento | `docs/seguridad/seg12_nat_topologia.md` |
| Configuraciones | `docs/seguridad/configuraciones/seg12/` |
| Evidencias | `docs/seguridad/evidencias/issue_164/` |
| Bitácora IA | `docs/bitacora_ia.md` — registro de SEG-12 |
| Decisión técnica | DEC-049 — `docs/registro_decisiones.md` |
| Commit de implementación | `5bed577` |
| Commit de sincronización | `65295c9` |
| Main de referencia | `ff6d211` |
| Commit de trazabilidad | `f173dc3` |
| Pull Request | [#168](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/168) |
| Commit de vinculación del PR | `5ed00a4b6ce45b9b60bd940442de76a4363e2f09` |
| Merge commit | `061499d3c214f42b0fe1b7333fc0c0809095cb8f` |
| GitHub Actions | [Python CI #414 — Success](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/actions/runs/47051838965) |
| Integración en main | Completada |
| Estado experimental | Completado |
| Evaluación definitiva | Pendiente de integración |
| PR de cierre documental | [#189](https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c/pull/189) |

**Nota de numeración:** SEG-11 se registró originalmente como DEC-047 y fue renumerada como DEC-048 en main. La decisión de SEG-12 corresponde a DEC-049. La duplicidad histórica con SEG-29 se regularizó mediante DEC-051.

Se utilizó ChatGPT como apoyo para planificar el laboratorio, diseñar reglas nftables, preparar comandos, interpretar resultados, organizar evidencias y elaborar el documento. La responsable ejecutó los comandos y pruebas en su equipo, generó las capturas originales y comprobó los hashes de configuraciones en Windows. La IA no ejecutó las pruebas en el equipo de la responsable. La selección de evidencias se verificó contra los ZIP originales. La responsable confirmó la validez de los 84 enlaces de evidencias en el repositorio local antes del commit de implementación. El 03/12/2026 se revisaron visualmente las 84 evidencias, se contrastaron los registros finales de los servidores (14 respuestas HTTP satisfactorias) y los contadores del firewall (24 paquetes y 1990 bytes aceptados; 6 paquetes y 432 bytes descartados), y se corroboraron las referencias de evidencias, el merge del PR #168 y Python CI #414. No se repitieron las pruebas experimentales durante esta revisión documental. El CI acredita las comprobaciones automatizadas del repositorio y no sustituye las pruebas manuales del laboratorio.

## 25. Conclusión

Se completaron las ocho etapas experimentales de SEG-12. Se verificaron SNAT estático, masquerade y DNAT con respuestas HTTP satisfactorias, cambios de origen observados y comprobación de integridad del contenido recibido. Se demostró la coexistencia de NAT y filtrado, el bloqueo de acceso directo por la política de reenvío, y la recuperación de las comunicaciones después de retirar las reglas. Los tres namespaces experimentales se eliminaron y los indicadores de infraestructura original permanecieron conservados.

La recomendación para Cafeterías UAA es utilizar enrutamiento privado entre componentes internos cuando resulte viable, aprovechar los mecanismos de publicación gestionados por Docker y aplicar NAT adicional solo cuando la topología definitiva lo justifique. El trabajo aporta 84 evidencias y siete configuraciones originales, con hashes verificados en la copia local. El alcance experimental y la integración de la implementación original en main mediante el PR #168 se encuentran completados. La aplicación definitiva de NAT queda condicionada a la evaluación de la topología real y su necesidad técnica. Los pendientes se conservarán en el seguimiento de integración de infraestructura y Seguridad. El estado de la rúbrica SEG-12 permanece como Corregir hasta completar dicha evaluación. El cierre experimental no acredita un despliegue definitivo.