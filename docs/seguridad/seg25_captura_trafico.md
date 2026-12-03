# SEG-25 — Captura y análisis de tráfico mediante tcpdump

- **Fecha:** 03/12/2026.
- **Proyecto:** Cafeterías UAA.
- **Materia:** Seguridad en Sistemas de Cómputo I.
- **Responsable:** @carii-tr.
- **Rúbrica:** SEG-25 — Captura y análisis de tráfico de red.
- **Issue:** #173.
- **Decisión técnica:** DEC-054.
- **Rama:** `feature/seg25-captura-trafico`.
- **Commit de implementación:** `dfa815a`.
- **Pull Request:** #182.
- **Estado:** Implementado y validado experimentalmente.
- **Estado de integración:** PR #182 abierto, pendiente de merge a main.
- **Revisión independiente:** Pendiente.

## Objetivo y alcance
Capturar, conservar y analizar tráfico generado exclusivamente por el equipo en un laboratorio WSL2 aislado. Identificar protocolos, direcciones, puertos y banderas TCP; contrastar HTTP con TLS real y correlacionar capturas en dos interfaces con reglas ACL. Los puertos 5432 y 27017 representan servicios de datos mediante HTTP sintético, no protocolos nativos. No se capturó tráfico de usuarios ni se modificó el firewall principal.

## P01–P02. Diagnóstico y herramientas
Ubuntu 24.04.2 LTS, tcpdump 4.99.4, libpcap 1.10.4, OpenSSL 3.0.13, Python 3.12.3 y curl 8.5.0. El inventario inicial muestra 16 contenedores, uno activo y healthy (DAT-12), ocho redes y 40 volúmenes. Las subredes Docker 172.17–22.0.0/16 no se solapan con los segmentos seleccionados.

INC-SEG25-01: APT resolvió DNS pero no logró conectar por IPv4 (timeout) ni IPv6 (red inaccesible). Se reutilizó el procedimiento de SEG-11: `apt-get --print-uris --yes --no-install-recommends install tcpdump`, consulta de SHA256 mediante `apt-cache show`, descarga HTTPS desde archive.ubuntu.com en Windows, comparación de hashes y transferencia a Ubuntu. Instalación mediante `dpkg -i` de los cinco paquetes amd64, sin actualizar el resto del sistema. La instalación se verificó con `tcpdump --version`, `dpkg --audit` y enumeración de interfaces. La causa raíz de conectividad WSL2 no fue determinada.

| Paquete | Versión |
|---|---|
| libnl-3-200 | 3.7.0-0.3build1.1 |
| libnl-route-3-200 | 3.7.0-0.3build1.1 |
| libibverbs1 | 50.0-2ubuntu0.2 |
| libpcap0.8t64 | 1.10.4-4.1ubuntu3.2 |
| tcpdump | 4.99.4-3ubuntu4.24.04.1 |

## P03. Topología y servicios

```mermaid
flowchart TD
 C[Cliente 10.225.1.2] ---|s25-r-cli| R[Router seg25-router]
 R ---|s25-r-api| A[API 10.225.2.2 HTTP y HTTPS]
 R ---|s25-r-pg| P[Servicio sintético 10.225.3.2 TCP 5432]
 R ---|s25-r-mon| M[Servicio sintético 10.225.4.2 TCP 27017]
```

| Namespace | Interfaz | IPv4 | Gateway |
|---|---|---|---|
| seg25-cliente | s25-cli | 10.225.1.2/24 | 10.225.1.1 |
| seg25-api | s25-api | 10.225.2.2/24 | 10.225.2.1 |
| seg25-pg | s25-pg | 10.225.3.2/24 | 10.225.3.1 |
| seg25-mongo | s25-mon | 10.225.4.2/24 | 10.225.4.1 |
| seg25-router | s25-r-cli, s25-r-api, s25-r-pg, s25-r-mon | 10.225.1.1–10.225.4.1/24 | Sin ruta predeterminada |

Cinco namespaces, cuatro pares veth, ocho interfaces virtuales y 18/18 respuestas ICMP iniciales. Se habilitó IPv4 forwarding exclusivamente en el router experimental. Cuatro servicios escucharon en direcciones explícitas del laboratorio. HTTPS negoció TLS 1.3, TLS_AES_256_GCM_SHA384, X25519 y RSASSA-PSS; certificado autofirmado RSA 3072, SAN IP 10.225.2.2, validado mediante `curl --cacert` sin desactivar la verificación. Vigencia: 3–5 diciembre de 2026. La clave privada se mantuvo fuera del repositorio.

El contenido `SEG25-DATO-SINTETICO-2026` con salto de línea (26 bytes) se recibió por HTTP y HTTPS con SHA256 idéntico al original: `ab00cef5128e1cd3cd6ddc0d82a1fe01f5d3b14278a326eea73e0dccd4a9b3f1`.

### Procedimiento reproducible de preparación (solo laboratorio nuevo)
Ejecutar en Ubuntu con permisos administrativos, comprobar previamente que los nombres no existen y detenerse ante cualquier error. No ejecutar sobre infraestructura productiva.

```bash
set -e
mkdir -p /tmp/seg25-lab/{servicios,capturas,tls,registros}
chmod 700 /tmp/seg25-lab/tls
for ns in cliente api pg mongo router; do sudo ip netns add "seg25-$ns"; done
while read -r ns nic n; do
  sudo ip link add "s25-$nic" type veth peer name "s25-r-$nic"
  sudo ip link set "s25-$nic" netns "seg25-$ns"
  sudo ip link set "s25-r-$nic" netns seg25-router
  sudo ip -n "seg25-$ns" addr add "10.225.$n.2/24" dev "s25-$nic"
  sudo ip -n seg25-router addr add "10.225.$n.1/24" dev "s25-r-$nic"
  sudo ip -n "seg25-$ns" link set "s25-$nic" up
  sudo ip -n seg25-router link set "s25-r-$nic" up
  sudo ip -n "seg25-$ns" link set lo up
  sudo ip -n "seg25-$ns" route add default via "10.225.$n.1"
done <<'EOF'
cliente cli 1
api api 2
pg pg 3
mongo mon 4
EOF
sudo ip -n seg25-router link set lo up
sudo ip netns exec seg25-router sysctl -w net.ipv4.ip_forward=1
printf 'SEG25-DATO-SINTETICO-2026\n' > /tmp/seg25-lab/servicios/index.html
(umask 077; openssl req -x509 -newkey rsa:3072 -sha256 -nodes -days 2 -keyout /tmp/seg25-lab/tls/seg25.key -out /tmp/seg25-lab/tls/seg25.crt -subj '/CN=10.225.2.2' -addext 'subjectAltName=IP:10.225.2.2' -addext 'extendedKeyUsage=serverAuth')
```

Desde la raíz del repositorio en Ubuntu, copiar únicamente el servidor HTTPS a `/tmp/seg25-lab/servidor_https.py` y ejecutarlo con `sudo ip netns exec seg25-api python3 -u /tmp/seg25-lab/servidor_https.py`. En terminales separadas ejecutar los tres servidores HTTP (detener con Ctrl+C al finalizar):

```bash
sudo ip netns exec seg25-api python3 -u -m http.server 80 --bind 10.225.2.2 --directory /tmp/seg25-lab/servicios
sudo ip netns exec seg25-pg python3 -u -m http.server 5432 --bind 10.225.3.2 --directory /tmp/seg25-lab/servicios
sudo ip netns exec seg25-mongo python3 -u -m http.server 27017 --bind 10.225.4.2 --directory /tmp/seg25-lab/servicios
```

## P04. Captura de paquetes
En una terminal de captura se ejecutó tcpdump exclusivamente en interfaces del router, con `-nn -s 0 -U -w` y filtros explícitos. En otra terminal se generó el tráfico y se detuvo la captura con Ctrl+C. Ejemplo:

```bash
sudo ip netns exec seg25-router tcpdump -i s25-r-cli -nn -s 0 -U -w /tmp/seg25-lab/capturas/cap03_http.pcap 'tcp and host 10.225.1.2 and host 10.225.2.2 and port 80'
# En otra terminal
sudo ip netns exec seg25-cliente curl --noproxy '*' --max-time 5 -fsS http://10.225.2.2/
```

| ID | Interfaz | Filtro y tráfico generado |
|---|---|---|
| CAP-01 | s25-r-cli | icmp entre cliente y API; ping -c 4 |
| CAP-02 | s25-r-cli | tcp entre cliente y API puerto 80; nc -zv -w 3 |
| CAP-03 | s25-r-cli | tcp entre cliente y API puerto 80; curl HTTP |
| CAP-04 | s25-r-cli | tcp entre cliente y API puerto 443; curl HTTPS --cacert |
| CAP-05 | s25-r-pg | tcp entre API y PG puerto 5432; curl HTTP |
| CAP-06 | s25-r-mon | tcp entre API y Mongo puerto 27017; curl HTTP |

INC-SEG25-02: CAP-03 sobrescribió el archivo CAP-02 por reutilizar su nombre. Se identificó la solicitud GET, HTTP 200 y marcador sintético en el archivo mal nombrado, se renombró a cap03_http.pcap sin sobrescribir un destino existente y se volvió a capturar CAP-02. Se verificaron los seis archivos definitivos. El error y su corrección se conservaron en las evidencias.

## P05. Análisis y filtrado
Lectura mediante `tcpdump -nn -r archivo.pcap`, filtros `icmp`, `tcp`, `src host`, `tcp dst port`, `tcp port` y `tcp[tcpflags]`. En CAP-02 se observaron un SYN, un SYN-ACK, tres ACK sin otras banderas, dos FIN-ACK y ningún RST. El marcador HTTP fue encontrado en el byte 954 de CAP-03 y no apareció en CAP-04 mediante `grep -aobF`. Esto respalda la comparación junto con la negociación TLS comprobada; no constituye auditoría criptográfica completa.

| Filtro | Archivo / expresión | Esperado y obtenido |
|---|---|---:|
| FIL-01 | CAP-01 / icmp | 8 |
| FIL-02 | CAP-01 / src host 10.225.1.2 | 4 |
| FIL-03 | CAP-01 / src host 10.225.2.2 | 4 |
| FIL-04 | CAP-01 / tcp | 0 |
| FIL-05 | CAP-02 / tcp port 80 | 7 |
| FIL-06 | CAP-03 / tcp port 80 | 12 |
| FIL-07 | CAP-03 / tcp port 443 | 0 |
| FIL-08 | CAP-04 / tcp port 443 | 14 |
| FIL-09 | CAP-04 / tcp port 80 | 0 |
| FIL-10 | CAP-05 / tcp port 5432 | 12 |
| FIL-11 | CAP-06 / tcp port 27017 | 12 |
| FIL-12 | CAP-06 / tcp port 5432 | 0 |

12/12 filtros satisfactorios. Se verificaron seis hashes y cero paquetes fuera del rango experimental.

## P06. Correlación de ACL y capturas
Tras una pausa de varias horas se comprobó la conservación de namespaces, servicios, certificado y seis PCAP. Se validó y aplicó `seg25_acl.nft` exclusivamente en seg25-router (códigos 0). La política de reenvío fue drop, con permisos explícitos para cliente–API 80/443 y API–datos 5432/27017, seguimiento de conexiones y contadores. Se capturó simultáneamente en interfaces de cliente y destino durante ventanas de 45 segundos con `timeout -s INT 45s tcpdump`. El código 124 corresponde al vencimiento del timeout.

| Prueba | Entrada | Salida | nftables | Conexión |
|---|---:|---:|---|---|
| CAP-09 cliente–HTTPS | 14 | 14 | 14 aceptados, 3974 bytes | 0 |
| CAP-10 cliente–PG | 3 | 0 | 3 descartados, 180 bytes | 1 |

En CAP-10 se observaron tres SYN del mismo intento de conexión y ningún paquete en la interfaz hacia PG. El PCAP de salida contiene únicamente 24 bytes de cabecera válida. En CAP-09 las dos capturas registraron cero descartes por el kernel. Los contadores se consultaron antes de generar las tres comunicaciones adicionales autorizadas (HTTP, API–PG y API–Mongo), todas satisfactorias. El respaldo aplicado posterior incluye estas comunicaciones adicionales. La regla cliente–Mongo fue definida pero no se ejecutó prueba negativa específica.

La captura PCAP permite observar paquetes en un punto de red; el contador nftables cuantifica coincidencias con reglas. Ninguno equivale por sí solo a un registro persistente de eventos (SEG-18).

## P07. Recuperación, integridad y conservación
Se preservaron los seis hashes iniciales, se generó manifiesto final para diez PCAP y se verificaron nuevamente tras copiar al repositorio. Se comprobó cero paquetes fuera del rango IPv4 10.225.0.0/16 en los diez archivos. La búsqueda preliminar de indicadores Authorization, Cookie, Set-Cookie, password, token y claves privadas no encontró coincidencias; no equivale a auditoría exhaustiva. Los binarios PCAP no fueron entregados al asistente para revisión directa: los resultados proceden de terminales y capturas. No se copiaron claves ni paquetes de instalación.

Se retiró únicamente la tabla seg25_acl (código 0), recuperando el acceso cliente–PG; cliente–Mongo y HTTPS también funcionaron después. Se detuvieron cuatro servidores y eliminaron cinco namespaces. No quedaron procesos de captura en el router. Los registros temporales se conservaron fuera del repositorio.

| Recurso | Inicial | Final |
|---|---|---|
| Contenedores Docker | 16 | 16 |
| Activos | 1 | 1 |
| Redes | 8 | 8 |
| Volúmenes | 40 | 40 |
| DAT-12 | healthy | healthy |
| Namespaces registrados | 0 | 0 |
| Interfaces principales | 2 | 2 |
| IPv4 anfitrión | 192.168.4.154/20 | 192.168.4.154/20 |
| Gateway | 192.168.0.1 | 192.168.0.1 |
| IPv4 forwarding anfitrión | 1 | 1 |
| Reglas nftables visibles anfitrión | ninguna | ninguna |
| SSH / Apache | active / active | active / active |
| nftables servicio | inactive | inactive |
| tcpdump | no instalado | 4.99.4 |

Conciliación de inventarios y estado observado, no auditoría de integridad interna de datos.

## Matriz final de pruebas
| ID | Resultado | Estado |
|---|---|---|
| CAP-01 | 8 ICMP | PASS |
| CAP-02 | 7 TCP | PASS |
| CAP-03 | marcador HTTP visible | PASS |
| CAP-04 | TLS 1.3, marcador no encontrado | PASS |
| CAP-05 | 12 TCP puerto 5432 | PASS |
| CAP-06 | 12 TCP puerto 27017 | PASS |
| CAP-07 | filtro IP correcto | PASS |
| CAP-08 | filtros protocolo y puerto correctos | PASS |
| CAP-09 | 14 entrada / 14 salida | PASS |
| CAP-10 | 3 entrada / 0 salida | PASS |
| CAP-11 | 10/10 PCAP legibles | PASS |
| CAP-12 | 10/10 hashes verificados tras copia | PASS |
| CAP-13 | conexión cliente–PG recuperada | PASS |
| CAP-14 | recursos evaluados conservados | PASS |

14/14 pruebas principales, 12/12 filtros complementarios. Dos incidencias resueltas.

## Archivos técnicos

| Archivo | Registros | Bytes |
|---|---:|---:|
| [cap01_icmp.pcap](configuraciones/seg25/capturas/cap01_icmp.pcap) | 8 | 936 |
| [cap02_tcp.pcap](configuraciones/seg25/capturas/cap02_tcp.pcap) | 7 | 614 |
| [cap03_http.pcap](configuraciones/seg25/capturas/cap03_http.pcap) | 12 | 1308 |
| [cap04_https.pcap](configuraciones/seg25/capturas/cap04_https.pcap) | 14 | 4144 |
| [cap05_postgresql.pcap](configuraciones/seg25/capturas/cap05_postgresql.pcap) | 12 | 1313 |
| [cap06_mongodb.pcap](configuraciones/seg25/capturas/cap06_mongodb.pcap) | 12 | 1314 |
| [cap09_permitido_entrada.pcap](configuraciones/seg25/capturas/cap09_permitido_entrada.pcap) | 14 | 4418 |
| [cap09_permitido_salida.pcap](configuraciones/seg25/capturas/cap09_permitido_salida.pcap) | 14 | 4418 |
| [cap10_bloqueado_entrada.pcap](configuraciones/seg25/capturas/cap10_bloqueado_entrada.pcap) | 3 | 294 |
| [cap10_bloqueado_salida.pcap](configuraciones/seg25/capturas/cap10_bloqueado_salida.pcap) | 0 | 24 |
| Total | 96 | 18783 |

96 registros, incluyendo observaciones del mismo tráfico en interfaces distintas; no son necesariamente paquetes únicos.

- [seg25_acl.nft](configuraciones/seg25/seg25_acl.nft)
- [seg25_acl_aplicada.nft](configuraciones/seg25/seg25_acl_aplicada.nft)
- [servidor_https.py](configuraciones/seg25/servidor_https.py)
- [capturas/SHA256SUMS.txt](configuraciones/seg25/capturas/SHA256SUMS.txt)
- [capturas/SHA256SUMS_inicial.txt](configuraciones/seg25/capturas/SHA256SUMS_inicial.txt)
- [.gitattributes](configuraciones/seg25/.gitattributes): configuración local de Git para conservar terminadores LF en archivos nftables, Python y manifiestos de integridad, así como preservar los archivos PCAP en formato binario.

Para verificar desde el directorio `configuraciones/seg25/capturas` en Linux: `sha256sum -c SHA256SUMS.txt`. Para inspeccionar: `tcpdump -nn -r cap01_icmp.pcap`. Las capturas se realizaron con filtros explícitos sobre las interfaces del laboratorio; no se recomienda capturar interfaces externas.

## P08. Evidencias
114 PNG originales, sin modificaciones de bytes ni duplicados exactos; se conservan capturas de intentos fallidos y correcciones. Los nombres se asignaron por orden cronológico y etapa. La revisión visual se hizo mediante hojas de contacto y resultados detallados aportados en la conversación.

### P01

- [Inventario docker](evidencias/issue_173/issue173_001_p01_inventario_docker.png)
- [Diagnostico ubuntu](evidencias/issue_173/issue173_002_p01_diagnostico_ubuntu.png)
- [Herramientas disponibles](evidencias/issue_173/issue173_003_p01_herramientas_disponibles.png)
- [Disponibilidad tcpdump](evidencias/issue_173/issue173_004_p01_disponibilidad_tcpdump.png)

### P02

- [Diagnostico conectividad](evidencias/issue_173/issue173_005_p02_diagnostico_conectividad.png)
- [Incidencia apt](evidencias/issue_173/issue173_006_p02_incidencia_apt.png)
- [Urls paquetes](evidencias/issue_173/issue173_007_p02_urls_paquetes.png)
- [Hashes referencia](evidencias/issue_173/issue173_008_p02_hashes_referencia.png)
- [Carpeta descargas](evidencias/issue_173/issue173_009_p02_carpeta_descargas.png)
- [Descarga windows](evidencias/issue_173/issue173_010_p02_descarga_windows.png)
- [Verificacion windows](evidencias/issue_173/issue173_011_p02_verificacion_windows.png)
- [Transferencia ubuntu](evidencias/issue_173/issue173_012_p02_transferencia_ubuntu.png)
- [Instalacion dpkg](evidencias/issue_173/issue173_013_p02_instalacion_dpkg.png)
- [Auditoria instalacion](evidencias/issue_173/issue173_014_p02_auditoria_instalacion.png)
- [Versiones herramientas](evidencias/issue_173/issue173_015_p02_versiones_herramientas.png)
- [Subredes docker](evidencias/issue_173/issue173_016_p02_subredes_docker.png)
- [Directorio repositorio](evidencias/issue_173/issue173_017_p02_directorio_repositorio.png)
- [Directorios laboratorio](evidencias/issue_173/issue173_018_p02_directorios_laboratorio.png)

### P03

- [Namespaces](evidencias/issue_173/issue173_019_p03_namespaces.png)
- [Pares veth](evidencias/issue_173/issue173_020_p03_pares_veth.png)
- [Asignacion interfaces](evidencias/issue_173/issue173_021_p03_asignacion_interfaces.png)
- [Direcciones ipv4](evidencias/issue_173/issue173_022_p03_direcciones_ipv4.png)
- [Interfaces activas](evidencias/issue_173/issue173_023_p03_interfaces_activas.png)
- [Rutas reenvio](evidencias/issue_173/issue173_024_p03_rutas_reenvio.png)
- [Icmp parte1](evidencias/issue_173/issue173_025_p03_icmp_parte1.png)
- [Icmp parte2](evidencias/issue_173/issue173_026_p03_icmp_parte2.png)
- [Interfaces captura](evidencias/issue_173/issue173_027_p03_interfaces_captura.png)
- [Contenido sintetico](evidencias/issue_173/issue173_028_p03_contenido_sintetico.png)
- [Generacion certificado](evidencias/issue_173/issue173_029_p03_generacion_certificado.png)
- [Certificado permisos](evidencias/issue_173/issue173_030_p03_certificado_permisos.png)
- [Codigo https](evidencias/issue_173/issue173_031_p03_codigo_https.png)
- [Inicio https](evidencias/issue_173/issue173_032_p03_inicio_https.png)
- [Inicio http](evidencias/issue_173/issue173_033_p03_inicio_http.png)
- [Inicio pg](evidencias/issue_173/issue173_034_p03_inicio_pg.png)
- [Inicio mongo](evidencias/issue_173/issue173_035_p03_inicio_mongo.png)
- [Puertos escucha](evidencias/issue_173/issue173_036_p03_puertos_escucha.png)
- [Prueba http](evidencias/issue_173/issue173_037_p03_prueba_http.png)
- [Prueba https](evidencias/issue_173/issue173_038_p03_prueba_https.png)
- [Prueba datos](evidencias/issue_173/issue173_039_p03_prueba_datos.png)
- [Integridad contenido](evidencias/issue_173/issue173_040_p03_integridad_contenido.png)

### P04

- [Inicio icmp](evidencias/issue_173/issue173_041_p04_inicio_icmp.png)
- [Ping](evidencias/issue_173/issue173_042_p04_ping.png)
- [Estadisticas icmp](evidencias/issue_173/issue173_043_p04_estadisticas_icmp.png)
- [Lectura icmp](evidencias/issue_173/issue173_044_p04_lectura_icmp.png)
- [Inicio tcp](evidencias/issue_173/issue173_045_p04_inicio_tcp.png)
- [Conexion tcp](evidencias/issue_173/issue173_046_p04_conexion_tcp.png)
- [Lectura tcp original](evidencias/issue_173/issue173_047_p04_lectura_tcp_original.png)
- [Incidencia nombre http](evidencias/issue_173/issue173_048_p04_incidencia_nombre_http.png)
- [Respuesta http](evidencias/issue_173/issue173_049_p04_respuesta_http.png)
- [Estadisticas http](evidencias/issue_173/issue173_050_p04_estadisticas_http.png)
- [Error archivo faltante](evidencias/issue_173/issue173_051_p04_error_archivo_faltante.png)
- [Busqueda archivo faltante](evidencias/issue_173/issue173_052_p04_busqueda_archivo_faltante.png)
- [Prueba https](evidencias/issue_173/issue173_053_p04_prueba_https.png)
- [Estadisticas https](evidencias/issue_173/issue173_054_p04_estadisticas_https.png)
- [Lectura hex https](evidencias/issue_173/issue173_055_p04_lectura_hex_https.png)
- [Inventario incompleto](evidencias/issue_173/issue173_056_p04_inventario_incompleto.png)
- [Conteo incompleto](evidencias/issue_173/issue173_057_p04_conteo_incompleto.png)
- [Identificacion http](evidencias/issue_173/issue173_058_p04_identificacion_http.png)
- [Renombrado http](evidencias/issue_173/issue173_059_p04_renombrado_http.png)
- [Inicio tcp recuperado](evidencias/issue_173/issue173_060_p04_inicio_tcp_recuperado.png)
- [Conexion tcp recuperada](evidencias/issue_173/issue173_061_p04_conexion_tcp_recuperada.png)
- [Lectura tcp recuperado](evidencias/issue_173/issue173_062_p04_lectura_tcp_recuperado.png)
- [Comparacion http https](evidencias/issue_173/issue173_063_p04_comparacion_http_https.png)
- [Inicio pg](evidencias/issue_173/issue173_064_p04_inicio_pg.png)
- [Respuesta pg](evidencias/issue_173/issue173_065_p04_respuesta_pg.png)
- [Estadisticas pg](evidencias/issue_173/issue173_066_p04_estadisticas_pg.png)
- [Lectura pg](evidencias/issue_173/issue173_067_p04_lectura_pg.png)
- [Inicio mongo](evidencias/issue_173/issue173_068_p04_inicio_mongo.png)
- [Respuesta mongo](evidencias/issue_173/issue173_069_p04_respuesta_mongo.png)
- [Estadisticas mongo](evidencias/issue_173/issue173_070_p04_estadisticas_mongo.png)
- [Inventario corregido](evidencias/issue_173/issue173_071_p04_inventario_corregido.png)
- [Conteo final](evidencias/issue_173/issue173_072_p04_conteo_final.png)

### P05

- [Protocolos](evidencias/issue_173/issue173_073_p05_protocolos.png)
- [Filtro ip](evidencias/issue_173/issue173_074_p05_filtro_ip.png)
- [Filtro puerto](evidencias/issue_173/issue173_075_p05_filtro_puerto.png)
- [Banderas tcp](evidencias/issue_173/issue173_076_p05_banderas_tcp.png)
- [Pruebas filtros](evidencias/issue_173/issue173_077_p05_pruebas_filtros.png)
- [Manifiesto inicial](evidencias/issue_173/issue173_078_p05_manifiesto_inicial.png)
- [Alcance inicial](evidencias/issue_173/issue173_079_p05_alcance_inicial.png)

### P06

- [Estado pausa](evidencias/issue_173/issue173_080_p06_estado_pausa.png)
- [Vigencia certificado](evidencias/issue_173/issue173_081_p06_vigencia_certificado.png)
- [Conectividad pausa](evidencias/issue_173/issue173_082_p06_conectividad_pausa.png)
- [Integridad pausa](evidencias/issue_173/issue173_083_p06_integridad_pausa.png)
- [Configuracion acl](evidencias/issue_173/issue173_084_p06_configuracion_acl.png)
- [Validacion acl](evidencias/issue_173/issue173_085_p06_validacion_acl.png)
- [Aplicacion acl](evidencias/issue_173/issue173_086_p06_aplicacion_acl.png)
- [Inicio cap09](evidencias/issue_173/issue173_087_p06_inicio_cap09.png)
- [Conexion cap09](evidencias/issue_173/issue173_088_p06_conexion_cap09.png)
- [Estadisticas cap09](evidencias/issue_173/issue173_089_p06_estadisticas_cap09.png)
- [Conteo cap09](evidencias/issue_173/issue173_090_p06_conteo_cap09.png)
- [Inicio cap10](evidencias/issue_173/issue173_091_p06_inicio_cap10.png)
- [Conexion cap10](evidencias/issue_173/issue173_092_p06_conexion_cap10.png)
- [Archivos cap10](evidencias/issue_173/issue173_093_p06_archivos_cap10.png)
- [Lectura cap10](evidencias/issue_173/issue173_094_p06_lectura_cap10.png)
- [Conteo cap10](evidencias/issue_173/issue173_095_p06_conteo_cap10.png)
- [Contadores acl](evidencias/issue_173/issue173_096_p06_contadores_acl.png)
- [Comunicaciones adicionales](evidencias/issue_173/issue173_097_p06_comunicaciones_adicionales.png)
- [Respaldo acl](evidencias/issue_173/issue173_098_p06_respaldo_acl.png)

### P07

- [Integridad original](evidencias/issue_173/issue173_099_p07_integridad_original.png)
- [Manifiesto final](evidencias/issue_173/issue173_100_p07_manifiesto_final.png)
- [Alcance final](evidencias/issue_173/issue173_101_p07_alcance_final.png)
- [Revision indicadores](evidencias/issue_173/issue173_102_p07_revision_indicadores.png)
- [Transferencia repositorio](evidencias/issue_173/issue173_103_p07_transferencia_repositorio.png)
- [Integridad transferencia](evidencias/issue_173/issue173_104_p07_integridad_transferencia.png)
- [Procesos router](evidencias/issue_173/issue173_105_p07_procesos_router.png)
- [Retiro acl](evidencias/issue_173/issue173_106_p07_retiro_acl.png)
- [Recuperacion](evidencias/issue_173/issue173_107_p07_recuperacion.png)
- [Detener https](evidencias/issue_173/issue173_108_p07_detener_https.png)
- [Procesos restantes](evidencias/issue_173/issue173_109_p07_procesos_restantes.png)
- [Detener servicios](evidencias/issue_173/issue173_110_p07_detener_servicios.png)
- [Eliminar namespaces](evidencias/issue_173/issue173_111_p07_eliminar_namespaces.png)
- [Estado ubuntu](evidencias/issue_173/issue173_112_p07_estado_ubuntu.png)
- [Conciliacion docker](evidencias/issue_173/issue173_113_p07_conciliacion_docker.png)
- [Inventario repositorio](evidencias/issue_173/issue173_114_p07_inventario_repositorio.png)

## P09. Trazabilidad y limitaciones

- **Issue:** #173.
- **Rúbrica:** SEG-25.
- **Decisión técnica:** DEC-054.
- **Rama:** `feature/seg25-captura-trafico`.
- **Commit de implementación:** `dfa815a`.
- **Pull Request:** #182.
- **Estado de integración:** Pendiente de merge a main.
- **Bitácora IA:** Actualizada.
- **Registro de decisiones:** Actualizado.
- **Evidencias PNG:** 114.
- **Archivos PCAP:** 10.
- **Enlaces documentales verificados:** 129/129 antes de incorporar .gitattributes.

### Antecedentes

- SEG-11 — Issue #160, PR #163 y DEC-048.
- SEG-12 — Issue #164, PR #168 y DEC-049.
- SEG-13 — Issue #169, PR #172 y DEC-050.

### Limitaciones y pendientes

- No se evaluaron los protocolos nativos de PostgreSQL y MongoDB.
- No se capturó tráfico productivo ni comunicaciones de usuarios reales.
- No se realizó una auditoría criptográfica exhaustiva.
- No se realizó una auditoría integral de tráfico IPv6.
- No se verificó el registro persistente de eventos de red, correspondiente a SEG-18.
- No se comprobó la exposición externa de los servicios reales.
- La revisión independiente permanece pendiente.
- La revisión final del contenido de los archivos PCAP permanece pendiente.
- GitHub Actions y la integración en main permanecen pendientes.

El cumplimiento corresponde al alcance experimental documentado y no acredita seguridad integral de producción.

## Conclusión

Se implementó y verificó un procedimiento controlado de captura y análisis de tráfico mediante tcpdump en un laboratorio de red aislado.

Se obtuvieron 14/14 pruebas principales satisfactorias, 12/12 verificaciones de filtros, diez archivos PCAP con 96 registros de paquetes y 114 evidencias documentales.

Se comprobó experimentalmente la diferencia entre comunicaciones HTTP y HTTPS con TLS 1.3, así como el comportamiento de los paquetes autorizados y bloqueados mediante ACL.

La integridad de las capturas fue verificada mediante SHA-256 antes y después de su transferencia al repositorio.

Se recuperó la conectividad previamente bloqueada, se eliminaron los recursos experimentales y se conservaron los recursos originales evaluados.

El requisito técnico de SEG-25 se considera satisfecho dentro del alcance experimental documentado. Los resultados constituyen un antecedente para SEG-18 y futuras actividades de auditoría de red.