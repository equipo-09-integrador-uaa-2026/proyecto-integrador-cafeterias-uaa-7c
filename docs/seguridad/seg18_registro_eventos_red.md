# SEG-18 — Registro de eventos de red mediante NFLOG, nftables y Python

- **Fecha:** 03/12/2026.
- **Proyecto:** Cafeterías UAA.
- **Materia:** Seguridad en Sistemas de Cómputo I.
- **Bloque:** 3.
- **Responsable:** @carii-tr.
- **Rúbrica:** SEG-18 — Registro de eventos de red.
- **Issue:** #183.
- **Decisión técnica:** DEC-055.
- **Rama:** `feature/seg18-registro-eventos-red`.
- **Commit de implementación:** `6110f73`.
- **Pull Request:** #186.
- **Estado:** Implementado y validado experimentalmente.
- **Estado de integración:** PR #186 abierto, pendiente de merge a main.
- **Revisión independiente:** Pendiente.

## Objetivo y alcance

Registrar eventos de red autorizados y bloqueados, conservar sus metadatos y permitir su consulta posterior. Se utilizó tráfico sintético en un laboratorio aislado WSL2, sin modificar las reglas principales ni los contenedores Docker existentes. Los servicios PostgreSQL y MongoDB se representaron mediante HTTP sobre sus respectivos puertos; no se analizaron sus protocolos nativos.

## P01. Diagnóstico inicial

| Herramienta | Versión o estado |
|---|---|
| Ubuntu | 24.04.2 LTS |
| Kernel | 6.6.87.1-microsoft-standard-WSL2 |
| nftables | 1.0.9 |
| tcpdump | 4.99.4 |
| libpcap | 1.10.4 |
| Python | 3.12.3 |
| OpenSSL | 3.0.13 |
| systemd | 255 |
| journald y rsyslog | Activos |
| ulogd2 | Inactivo |

Se identificó `nfnetlink_log` disponible, `CONFIG_NETFILTER_NETLINK_LOG=y` y la interfaz `nflog` de tcpdump. El parámetro global `nf_log_all_netns` permaneció en 0. Se eligió NFLOG grupo 18 para recolectar eventos dentro del router experimental sin instalar paquetes adicionales ni modificar journald o rsyslog.

## P02. Diseño y preparación

```mermaid
flowchart TD
    C[Cliente 10.218.1.2] --> R[Router nftables NFLOG 18]
    R --> A[API 10.218.2.2]
    R --> P[PG sintético 10.218.3.2]
    R --> M[Mongo sintético 10.218.4.2]
    R --> N[Recolector NFLOG]
    N --> F[PCAP]
    F --> J[Python JSON y CSV]
```

| Namespace | Interfaz local | IPv4 | Gateway | Interfaz router / índice |
|---|---|---|---|---|
| seg18-cliente | s18-cli | 10.218.1.2/24 | 10.218.1.1 | s18-r-cli / 11 |
| seg18-api | s18-api | 10.218.2.2/24 | 10.218.2.1 | s18-r-api / 13 |
| seg18-pg | s18-pg | 10.218.3.2/24 | 10.218.3.1 | s18-r-pg / 15 |
| seg18-mongo | s18-mon | 10.218.4.2/24 | 10.218.4.1 | s18-r-mon / 17 |

El quinto namespace `seg18-router` dispone de las cuatro interfaces anteriores, reenvío IPv4 habilitado y ninguna ruta predeterminada. Se crearon cuatro pares veth y se aprobaron nueve pruebas de conectividad ICMP. La prueba preliminar NFLOG registró dos solicitudes ICMP, 168 bytes IP y cero pérdidas de captura por el kernel.

### Recreación del laboratorio (Linux, con sudo)

Ejecutar únicamente si no existen los namespaces ni `/tmp/seg18-lab`. Desde el directorio `docs/seguridad/configuraciones/seg18`:

```bash
set -e
SRC="$PWD"
BASE=/tmp/seg18-lab
mkdir -m 700 "$BASE"
mkdir -p "$BASE"/{configuraciones,servicios,registros,capturas,tls,pruebas}
chmod 700 "$BASE"/{tls,registros}
cp "$SRC/configuraciones/"*.nft "$BASE/configuraciones/"
cp "$SRC/servidor_https.py" "$BASE/"
for ns in cliente api pg mongo router; do sudo ip netns add "seg18-$ns"; done
while read -r ns nic n; do
  sudo ip link add "s18-$nic" type veth peer name "s18-r-$nic"
  sudo ip link set "s18-$nic" netns "seg18-$ns"
  sudo ip link set "s18-r-$nic" netns seg18-router
  sudo ip -n "seg18-$ns" addr add "10.218.$n.2/24" dev "s18-$nic"
  sudo ip -n seg18-router addr add "10.218.$n.1/24" dev "s18-r-$nic"
  sudo ip -n "seg18-$ns" link set "s18-$nic" up
  sudo ip -n seg18-router link set "s18-r-$nic" up
  sudo ip -n "seg18-$ns" link set lo up
  sudo ip -n "seg18-$ns" route add default via "10.218.$n.1"
done <<'EOF'
cliente cli 1
api api 2
pg pg 3
mongo mon 4
EOF
sudo ip -n seg18-router link set lo up
sudo ip netns exec seg18-router sysctl -w net.ipv4.ip_forward=1
sudo ip -n seg18-router -j link show > "$BASE/configuraciones/interfaces_router.json"
```

Los índices de interfaz de una recreación pueden cambiar; utilizar el mapeo recién generado para las nuevas capturas. Para la prueba preliminar, validar y aplicar `nflog_prueba.nft` con `nft -c -f` y `nft -f` dentro del router, iniciar tcpdump sobre `nflog:18`, ejecutar dos pings desde cliente a API y detener el recolector. Retirar únicamente `table inet seg18_prueba`.

## P03. Configuración de registro

Se reutilizó el servidor HTTPS de SEG-25 adaptado a SEG-18, con certificado experimental RSA 3072, SAN 10.218.2.2 y negociación TLS 1.3 validada mediante `curl --cacert`. El contenido sintético fue `SEG18-EVENTO-SINTETICO-2026`. Se comprobaron siete conexiones TCP antes de aplicar restricciones.

### Servicios experimentales

| Servicio | IP | Puerto |
|---|---|---:|
| HTTP | 10.218.2.2 | 80 |
| HTTPS | 10.218.2.2 | 443 |
| PostgreSQL sintético | 10.218.3.2 | 5432 |
| MongoDB sintético | 10.218.4.2 | 27017 |
| Servicio adicional | 10.218.2.2 | 8080 |

Para recrearlos, generar un certificado propio (no versionar la clave) y ejecutar los servidores en terminales controladas:

```bash
printf 'SEG18-EVENTO-SINTETICO-2026\n' > /tmp/seg18-lab/servicios/index.html
(umask 077; openssl req -x509 -newkey rsa:3072 -sha256 -nodes -days 2 \
  -keyout /tmp/seg18-lab/tls/seg18.key -out /tmp/seg18-lab/tls/seg18.crt \
  -subj '/CN=10.218.2.2' -addext 'subjectAltName=IP:10.218.2.2' \
  -addext 'extendedKeyUsage=serverAuth')
sudo ip netns exec seg18-api python3 -u /tmp/seg18-lab/servidor_https.py
```

En otra terminal, iniciar cada servicio HTTP con `sudo ip netns exec seg18-api python3 -u -m http.server 80 --bind 10.218.2.2 --directory /tmp/seg18-lab/servicios`, adaptando namespace, puerto e IP según la tabla (8080 también en API). Verificar con `ss -lntp` y `nc -z -w 3` desde los orígenes correspondientes antes de aplicar las ACL.

```bash
sudo ip netns exec seg18-router nft -c -f /tmp/seg18-lab/configuraciones/seg18_registro.nft
sudo ip netns exec seg18-router nft -f /tmp/seg18-lab/configuraciones/seg18_registro.nft
```

La configuración utiliza política DROP, aceptación de conexiones establecidas/relacionadas, registro de conexiones nuevas autorizadas y descartes IPv4 seleccionados. Los prefijos identifican la acción; `group 18 snaplen 64 queue-threshold 1` restringe la porción IP registrada y solicita entrega sin acumulación. No equivale a registro de todos los paquetes ni garantiza excluir cualquier contenido de aplicación.

## P04. Recolección de eventos

Antes y después de las pruebas se respaldó `nft -j list table inet seg18_registro` en archivos JSON. El recolector se inició antes de generar las comunicaciones:

```bash
sudo ip netns exec seg18-router tcpdump -i nflog:18 -nn -s 0 -U -w /tmp/seg18-lab/capturas/nflog_eventos.pcap
```

Desde otra terminal se ejecutaron cuatro solicitudes curl (HTTP, HTTPS con certificado, API a PG y API a Mongo) y tres intentos `nc -zv -w 3` desde el cliente hacia los puertos 5432, 27017 y 8080. Las cuatro autorizadas devolvieron el contenido sintético y las tres bloqueadas no establecieron conexión. El recolector se detuvo con Ctrl+C.

| Prefijo | Acción | Eventos | Bytes IP |
|---|---|---:|---:|
| SEG18_ALLOW_HTTP | ACCEPT | 1 | 60 |
| SEG18_ALLOW_HTTPS | ACCEPT | 1 | 60 |
| SEG18_ALLOW_PG | ACCEPT | 1 | 60 |
| SEG18_ALLOW_MONGO | ACCEPT | 1 | 60 |
| SEG18_DROP_PG | DROP | 3 | 180 |
| SEG18_DROP_MONGO | DROP | 3 | 180 |
| SEG18_DROP_DEFAULT | DROP | 3 | 180 |
| **Total** | | **13** | **780** |

Se registraron cuatro SYN autorizados y nueve SYN descartados (tres intentos con retransmisiones), sin pérdidas de captura informadas por el kernel. Otros 46 paquetes establecidos/relacionados fueron aceptados sin registro NFLOG. Los avisos de checksum incorrecto son compatibles con offloading; no se diagnosticó corrupción.

## P05. Análisis y consultas

El analizador Python usa únicamente biblioteca estándar. Interpreta PCAP clásico con linktype 239, cabecera NFLOG IPv4 y atributos TLV; convierte índices a nombres mediante el mapeo de interfaces y deriva ACCEPT/DROP de los prefijos configurados. Exporta 16 campos por evento: identificador, fecha UTC de captura, grupo, categoría, acción, índices y nombres de interfaces, IP origen/destino, protocolo, puertos, banderas TCP y bytes IP. La interfaz de salida prevista no acredita reenvío de un paquete bloqueado.

Desde `docs/seguridad/configuraciones/seg18`, con Python 3 y Bash:

```bash
python3 analizar_nflog.py capturas/nflog_prueba.pcap configuraciones/interfaces_router.json /tmp/seg18-reprocesado/preliminar
python3 analizar_nflog.py capturas/nflog_eventos.pcap configuraciones/interfaces_router.json /tmp/seg18-reprocesado/definitivo
python3 analizar_nflog.py capturas/nflog_complementario.pcap configuraciones/interfaces_router.json /tmp/seg18-reprocesado/complementario
python3 consultar_eventos.py registros/definitivo/eventos.json --accion DROP --puerto 5432
python3 verificar_contadores.py
python3 verificar_formatos.py
bash verificar_consultas.sh
```

| Grupo | Resultado |
|---|---:|
| Correlación de prefijos, paquetes y bytes | 7/7 |
| Consultas | 24/24 |
| Equivalencia JSON/CSV (preliminar y definitivo) | 2/2 |
| Metadatos (15 eventos preliminares y definitivos) | 13/13 |
| **Total P05** | **46/46** |

Los filtros incluyen acción, IP, puerto destino, protocolo, interfaz de entrada, prefijo e intervalo temporal con zona horaria explícita. Las 24 consultas comprueban el conjunto histórico definitivo, no cantidades universales para futuras capturas. La consulta entre 19:50:29 y 19:50:32 UTC del 03/12/2026 recuperó tres DROP hacia PG. Los resultados de metadatos se respaldan en TXT; esa comprobación se ejecutó como bloque Python de terminal, no como script independiente versionado.

## P06. Persistencia e integridad

Se consultaron nueve eventos DROP después de detener el recolector. Se regeneraron los cuatro archivos JSON/CSV preliminares y definitivos con igualdad byte a byte (4/4). La prueba complementaria usó tres recolectores simultáneos: NFLOG grupo 18, entrada `s18-r-cli` y salida `s18-r-pg`, con filtro Ethernet para el flujo cliente a PG TCP 5432. Se realizó un nuevo intento bloqueado y se conservaron contadores antes y después.

| Fuente | Resultado |
|---|---:|
| Entrada Ethernet | 3 |
| Salida Ethernet | 0 |
| NFLOG complementario | 3 |
| JSON complementario | 3 |
| Delta contador DROP PG | 3 paquetes / 180 bytes |
| Correlación complementaria | 7/7 |

El contador DROP PG pasó de 3 paquetes/180 bytes a 6/360. Los códigos 124 de timeout fueron esperados. El PCAP de salida tiene 24 bytes (solo cabecera); el snaplen Ethernet de 64 bytes limita la captura de opciones TCP, sin invalidar el conteo.

| Archivo PCAP | Registros | Bytes |
|---|---:|---:|
| nflog_prueba.pcap | 2 | 472 |
| nflog_eventos.pcap | 13 | 2660 |
| nflog_complementario.pcap | 3 | 624 |
| complementario_entrada.pcap | 3 | 264 |
| complementario_salida.pcap | 0 | 24 |
| Total | 21 | 4044 |

Son 18 eventos NFLOG (2 preliminares, 4 ACCEPT y 12 DROP), más tres observaciones Ethernet de los mismos eventos complementarios. No son 21 paquetes únicos. Se verificaron los hashes originales de las dos primeras capturas, los cinco PCAP y los diez archivos de registros y contadores.

```bash
(cd capturas && sha256sum -c SHA256SUMS.txt)
(cd registros && sha256sum -c SHA256SUMS.txt)
```

## P07. Recuperación y conservación

Se adaptaron los verificadores a rutas relativas al script y se ejecutaron satisfactoriamente desde el repositorio. Se revisaron los cinco PCAP y los registros estructurados: no se encontraron indicadores sensibles mediante la búsqueda de patrones aplicada. Se respaldaron solo los archivos seleccionados, sin claves privadas ni logs generales del sistema. Los 15 hashes se verificaron tras la transferencia.

Se retiró únicamente la tabla `inet seg18_registro`; los tres flujos bloqueados recuperaron conectividad (3/3). Se detuvieron cinco servicios y se eliminaron cinco namespaces después de comprobar ausencia de procesos. Se consultaron nuevamente nueve eventos DROP y se correlacionaron las siete categorías sin laboratorio activo.

### INC-SEG18-01 — Proceso HTTPS residual

La verificación previa al desmontaje detectó el PID 3273 en `seg18-api` y abortó la eliminación. Se identificó el servidor HTTPS, se interrumpió mediante Ctrl+C y se observó el mensaje de finalización. El intento posterior de SIGTERM devolvió código 1 (`No such process`), pues el proceso ya había terminado. Se confirmó ausencia de procesos y puertos y se eliminaron los cinco namespaces. Estado: resuelta; no se atribuye la solución a SIGTERM.

| Recurso | Inicial | Final |
|---|---:|---:|
| Contenedores Docker | 16 | 16 |
| Contenedores activos | 1 | 1 |
| Redes Docker | 8 | 8 |
| Volúmenes Docker | 40 | 40 |
| Réplica DAT-12 | Healthy | Healthy |
| Namespaces | 0 | 0 |
| Interfaces principales | 2 | 2 |
| Reenvío IPv4 global | 1 | 1 |
| nf_log_all_netns | 0 | 0 |
| Reglas nftables principales visibles | Ninguna | Ninguna |
| journald, rsyslog, SSH, Apache | Activos | Activos |
| ulogd2, nftables | Inactivos | Inactivos |

La conciliación acredita los estados e inventarios observados, no la integridad interna de todas las bases de datos. Los CSV inicialmente estaban ignorados por `*.csv` en el `.gitignore` general; se agregó una excepción local específica. `.gitattributes` conserva LF en scripts y JSON, y evita normalizar CSV y PCAP para preservar hashes. La verificación tras staging/checkout sigue pendiente.

## P08. Resultados y entregables

| Comprobación | Resultado |
|---|---:|
| Conectividad ICMP inicial | 9/9 |
| Conectividad TCP inicial | 7/7 |
| Comunicaciones autorizadas | 4/4 |
| Comunicaciones bloqueadas | 3/3 |
| Correlación categorías | 7/7 |
| Consultas | 24/24 |
| Equivalencia JSON/CSV | 2/2 |
| Metadatos | 13/13 |
| Reproducibilidad | 4/4 |
| Correlación complementaria | 7/7 |
| Integridad PCAP | 5/5 |
| Integridad registros | 10/10 |
| Recuperación | 3/3 |
| **Total** | **98/98** |

El total agrupa comprobaciones experimentales y automatizadas, sin volver a contar sus repeticiones; no representa 98 requisitos independientes de la rúbrica.

### Criterios de aceptación propuestos en el Issue

| ID | Resultado experimental |
|---|---|
| REG-01 | Herramientas y NFLOG identificados |
| REG-02 | Sintaxis y aplicación correctas |
| REG-03 | 4 comunicaciones autorizadas y registradas |
| REG-04 | 3 intentos bloqueados y registrados |
| REG-05 | Fecha UTC disponible |
| REG-06 | IP y puertos identificados |
| REG-07 | ACCEPT y DROP diferenciados |
| REG-08 | 24/24 consultas |
| REG-09 | 7/7 categorías correlacionadas |
| REG-10 | 7/7 comprobaciones complementarias |
| REG-11 | Consulta después de detener y desmontar el laboratorio |
| REG-12 | 15/15 hashes verificados |
| REG-13 | Revisión preliminar de alcance e indicadores sensibles |
| REG-14 | 5 servicios detenidos y 5 namespaces eliminados |
| REG-15 | Recursos originales evaluados conservados |

Los criterios son los propuestos para la implementación; no se dispone aquí del texto literal de la rúbrica docente.

### Archivos técnicos

- [.gitattributes](configuraciones/seg18/.gitattributes)
- [.gitignore](configuraciones/seg18/.gitignore)
- [analizar_nflog.py](configuraciones/seg18/analizar_nflog.py)
- [consultar_eventos.py](configuraciones/seg18/consultar_eventos.py)
- [servidor_https.py](configuraciones/seg18/servidor_https.py)
- [verificar_consultas.sh](configuraciones/seg18/verificar_consultas.sh)
- [verificar_contadores.py](configuraciones/seg18/verificar_contadores.py)
- [verificar_formatos.py](configuraciones/seg18/verificar_formatos.py)
- [capturas/complementario_entrada.pcap](configuraciones/seg18/capturas/complementario_entrada.pcap)
- [capturas/complementario_salida.pcap](configuraciones/seg18/capturas/complementario_salida.pcap)
- [capturas/nflog_complementario.pcap](configuraciones/seg18/capturas/nflog_complementario.pcap)
- [capturas/nflog_eventos.pcap](configuraciones/seg18/capturas/nflog_eventos.pcap)
- [capturas/nflog_prueba.pcap](configuraciones/seg18/capturas/nflog_prueba.pcap)
- [capturas/SHA256SUMS.txt](configuraciones/seg18/capturas/SHA256SUMS.txt)
- [configuraciones/interfaces_router.json](configuraciones/seg18/configuraciones/interfaces_router.json)
- [configuraciones/nflog_prueba.nft](configuraciones/seg18/configuraciones/nflog_prueba.nft)
- [configuraciones/seg18_registro.nft](configuraciones/seg18/configuraciones/seg18_registro.nft)
- [pruebas/comunicaciones_autorizadas.txt](configuraciones/seg18/pruebas/comunicaciones_autorizadas.txt)
- [pruebas/comunicaciones_bloqueadas.txt](configuraciones/seg18/pruebas/comunicaciones_bloqueadas.txt)
- [pruebas/correlacion_complementaria.txt](configuraciones/seg18/pruebas/correlacion_complementaria.txt)
- [pruebas/correlacion_contadores.txt](configuraciones/seg18/pruebas/correlacion_contadores.txt)
- [pruebas/recuperacion.txt](configuraciones/seg18/pruebas/recuperacion.txt)
- [pruebas/verificacion_consultas.txt](configuraciones/seg18/pruebas/verificacion_consultas.txt)
- [pruebas/verificacion_formatos.txt](configuraciones/seg18/pruebas/verificacion_formatos.txt)
- [pruebas/verificacion_metadatos.txt](configuraciones/seg18/pruebas/verificacion_metadatos.txt)
- [pruebas/verificacion_reproducibilidad.txt](configuraciones/seg18/pruebas/verificacion_reproducibilidad.txt)
- [registros/contadores_complementarios_antes.json](configuraciones/seg18/registros/contadores_complementarios_antes.json)
- [registros/contadores_complementarios_despues.json](configuraciones/seg18/registros/contadores_complementarios_despues.json)
- [registros/contadores_finales.json](configuraciones/seg18/registros/contadores_finales.json)
- [registros/contadores_iniciales.json](configuraciones/seg18/registros/contadores_iniciales.json)
- [registros/SHA256SUMS.txt](configuraciones/seg18/registros/SHA256SUMS.txt)
- [registros/preliminar/eventos.csv](configuraciones/seg18/registros/preliminar/eventos.csv)
- [registros/preliminar/eventos.json](configuraciones/seg18/registros/preliminar/eventos.json)
- [registros/definitivo/eventos.csv](configuraciones/seg18/registros/definitivo/eventos.csv)
- [registros/definitivo/eventos.json](configuraciones/seg18/registros/definitivo/eventos.json)
- [registros/complementario/eventos.csv](configuraciones/seg18/registros/complementario/eventos.csv)
- [registros/complementario/eventos.json](configuraciones/seg18/registros/complementario/eventos.json)

### Evidencias PNG

#### P01

- [inventario docker](evidencias/issue_183/issue183_001_p01_inventario_docker.png)
- [diagnostico ubuntu](evidencias/issue_183/issue183_002_p01_diagnostico_ubuntu.png)
- [herramientas](evidencias/issue_183/issue183_003_p01_herramientas.png)
- [servicios registro](evidencias/issue_183/issue183_004_p01_servicios_registro.png)
- [compatibilidad nflog](evidencias/issue_183/issue183_005_p01_compatibilidad_nflog.png)

#### P02

- [subredes docker](evidencias/issue_183/issue183_006_p02_subredes_docker.png)
- [rutas windows](evidencias/issue_183/issue183_007_p02_rutas_windows.png)
- [rutas ubuntu](evidencias/issue_183/issue183_008_p02_rutas_ubuntu.png)
- [directorios](evidencias/issue_183/issue183_009_p02_directorios.png)
- [namespaces](evidencias/issue_183/issue183_010_p02_namespaces.png)
- [configuracion veth](evidencias/issue_183/issue183_011_p02_configuracion_veth.png)
- [verificacion topologia](evidencias/issue_183/issue183_012_p02_verificacion_topologia.png)
- [conectividad icmp](evidencias/issue_183/issue183_013_p02_conectividad_icmp.png)
- [regla preliminar](evidencias/issue_183/issue183_014_p02_regla_preliminar.png)
- [aplicacion preliminar](evidencias/issue_183/issue183_015_p02_aplicacion_preliminar.png)
- [recolector preliminar](evidencias/issue_183/issue183_016_p02_recolector_preliminar.png)
- [ping preliminar](evidencias/issue_183/issue183_017_p02_ping_preliminar.png)
- [estadisticas preliminares](evidencias/issue_183/issue183_018_p02_estadisticas_preliminares.png)
- [lectura nflog preliminar](evidencias/issue_183/issue183_019_p02_lectura_nflog_preliminar.png)

#### P03

- [retiro regla preliminar](evidencias/issue_183/issue183_020_p03_retiro_regla_preliminar.png)
- [servidor https adaptado](evidencias/issue_183/issue183_021_p03_servidor_https_adaptado.png)
- [certificado tls](evidencias/issue_183/issue183_022_p03_certificado_tls.png)
- [inicio https](evidencias/issue_183/issue183_023_p03_inicio_https.png)
- [inicio servicios](evidencias/issue_183/issue183_024_p03_inicio_servicios.png)
- [linea base tcp](evidencias/issue_183/issue183_025_p03_linea_base_tcp.png)
- [validacion https](evidencias/issue_183/issue183_026_p03_validacion_https.png)
- [configuracion nft](evidencias/issue_183/issue183_027_p03_configuracion_nft.png)
- [validacion nft](evidencias/issue_183/issue183_028_p03_validacion_nft.png)
- [aplicacion nft](evidencias/issue_183/issue183_029_p03_aplicacion_nft.png)
- [mapeo interfaces](evidencias/issue_183/issue183_030_p03_mapeo_interfaces.png)

#### P04

- [servicios contadores iniciales](evidencias/issue_183/issue183_031_p04_servicios_contadores_iniciales.png)
- [recolector definitivo](evidencias/issue_183/issue183_032_p04_recolector_definitivo.png)
- [comunicaciones autorizadas](evidencias/issue_183/issue183_033_p04_comunicaciones_autorizadas.png)
- [comunicaciones bloqueadas](evidencias/issue_183/issue183_034_p04_comunicaciones_bloqueadas.png)
- [contadores finales](evidencias/issue_183/issue183_035_p04_contadores_finales.png)
- [estadisticas definitivas](evidencias/issue_183/issue183_036_p04_estadisticas_definitivas.png)
- [lectura nflog definitivo](evidencias/issue_183/issue183_037_p04_lectura_nflog_definitivo.png)
- [categorias nflog](evidencias/issue_183/issue183_038_p04_categorias_nflog.png)

#### P05

- [codigo analizador](evidencias/issue_183/issue183_039_p05_codigo_analizador.png)
- [analisis preliminar](evidencias/issue_183/issue183_040_p05_analisis_preliminar.png)
- [analisis definitivo](evidencias/issue_183/issue183_041_p05_analisis_definitivo.png)
- [ejemplos json](evidencias/issue_183/issue183_042_p05_ejemplos_json.png)
- [codigo verificador contadores](evidencias/issue_183/issue183_043_p05_codigo_verificador_contadores.png)
- [correlacion contadores](evidencias/issue_183/issue183_044_p05_correlacion_contadores.png)
- [codigo consultas](evidencias/issue_183/issue183_045_p05_codigo_consultas.png)
- [consultas individuales](evidencias/issue_183/issue183_046_p05_consultas_individuales.png)
- [consulta temporal](evidencias/issue_183/issue183_047_p05_consulta_temporal.png)
- [codigo pruebas consultas](evidencias/issue_183/issue183_048_p05_codigo_pruebas_consultas.png)
- [verificacion consultas](evidencias/issue_183/issue183_049_p05_verificacion_consultas.png)
- [verificacion formatos](evidencias/issue_183/issue183_050_p05_verificacion_formatos.png)
- [codigo metadatos](evidencias/issue_183/issue183_051_p05_codigo_metadatos.png)
- [verificacion metadatos](evidencias/issue_183/issue183_052_p05_verificacion_metadatos.png)

#### P06

- [persistencia sin recolector](evidencias/issue_183/issue183_053_p06_persistencia_sin_recolector.png)
- [reprocesamiento](evidencias/issue_183/issue183_054_p06_reprocesamiento.png)
- [comparacion reproducibilidad](evidencias/issue_183/issue183_055_p06_comparacion_reproducibilidad.png)
- [contador antes](evidencias/issue_183/issue183_056_p06_contador_antes.png)
- [capturas simultaneas](evidencias/issue_183/issue183_057_p06_capturas_simultaneas.png)
- [intento bloqueado](evidencias/issue_183/issue183_058_p06_intento_bloqueado.png)
- [estadisticas complementarias](evidencias/issue_183/issue183_059_p06_estadisticas_complementarias.png)
- [analisis complementario](evidencias/issue_183/issue183_060_p06_analisis_complementario.png)
- [codigo correlacion complementaria](evidencias/issue_183/issue183_061_p06_codigo_correlacion_complementaria.png)
- [resultado correlacion complementaria](evidencias/issue_183/issue183_062_p06_resultado_correlacion_complementaria.png)
- [integridad pcap](evidencias/issue_183/issue183_063_p06_integridad_pcap.png)
- [integridad registros](evidencias/issue_183/issue183_064_p06_integridad_registros.png)

#### P07

- [rutas portables](evidencias/issue_183/issue183_065_p07_rutas_portables.png)
- [verificadores portables](evidencias/issue_183/issue183_066_p07_verificadores_portables.png)
- [revision capturas](evidencias/issue_183/issue183_067_p07_revision_capturas.png)
- [respaldo comandos](evidencias/issue_183/issue183_068_p07_respaldo_comandos.png)
- [inventario respaldo](evidencias/issue_183/issue183_069_p07_inventario_respaldo.png)
- [gitattributes](evidencias/issue_183/issue183_070_p07_gitattributes.png)
- [integridad respaldo](evidencias/issue_183/issue183_071_p07_integridad_respaldo.png)
- [verificadores repositorio](evidencias/issue_183/issue183_072_p07_verificadores_repositorio.png)
- [retiro acl](evidencias/issue_183/issue183_073_p07_retiro_acl.png)
- [recuperacion conexiones](evidencias/issue_183/issue183_074_p07_recuperacion_conexiones.png)
- [identificacion servicios](evidencias/issue_183/issue183_075_p07_identificacion_servicios.png)
- [detencion cuatro servicios](evidencias/issue_183/issue183_076_p07_detencion_cuatro_servicios.png)
- [proceso https residual](evidencias/issue_183/issue183_077_p07_proceso_https_residual.png)
- [interrupcion https](evidencias/issue_183/issue183_078_p07_interrupcion_https.png)
- [verificacion proceso ausente](evidencias/issue_183/issue183_079_p07_verificacion_proceso_ausente.png)
- [eliminacion namespaces](evidencias/issue_183/issue183_080_p07_eliminacion_namespaces.png)
- [consulta historica](evidencias/issue_183/issue183_081_p07_consulta_historica.png)
- [conservacion ubuntu](evidencias/issue_183/issue183_082_p07_conservacion_ubuntu.png)
- [conservacion docker](evidencias/issue_183/issue183_083_p07_conservacion_docker.png)

## P09. Trazabilidad y limitaciones

- **Issue:** #183.
- **Rúbrica:** SEG-18.
- **Decisión técnica:** DEC-055.
- **Rama:** `feature/seg18-registro-eventos-red`.
- **Commit de implementación:** `6110f73`.
- **Pull Request:** #186.
- **Estado de integración:** Pendiente de merge a main.
- **Bitácora IA:** Actualizada.
- **Registro de decisiones:** Actualizado.
- **Evidencias PNG:** 83.
- **Archivos técnicos:** 37.
- **Enlaces documentales verificados:** 120/120.
- **Antecedentes:** SEG-11 (#160, PR #163, DEC-048), SEG-12 (#164, PR #168, DEC-049), SEG-13 (#169, PR #172, DEC-050) y SEG-25 (#173, PR #182, DEC-054).

La persistencia se verificó después de detener el recolector y eliminar el laboratorio, no después de reiniciar WSL2 o el equipo. No se implementó monitoreo permanente ni un SIEM; no se evaluó tráfico productivo, protocolos nativos de bases de datos, todos los eventos de firewall ni IPv6. SHA-256 comprueba igualdad de bytes respecto a manifiestos conocidos, no autenticidad por sí solo. La revisión de privacidad es preliminar. Pendientes: revisión independiente, comprobación de integridad tras versionamiento, checks y merge.

## Conclusión

Se implementó un procedimiento de registro de eventos mediante nftables, NFLOG y tcpdump, con procesamiento y consulta en Python. Se obtuvieron 18 eventos NFLOG, 16 campos por evento, 98/98 comprobaciones agrupadas y 15/15 hashes verificados tras el respaldo. Se demostró la consulta histórica sin infraestructura experimental activa y se conservaron los recursos originales evaluados. El cumplimiento se limita al alcance experimental documentado.
