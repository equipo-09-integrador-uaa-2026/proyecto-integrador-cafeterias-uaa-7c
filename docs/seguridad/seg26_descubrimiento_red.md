
# SEG-26 — Descubrimiento autorizado de red y servicios mediante Nmap

**Proyecto:** Sistema multiplataforma de Cafeterías UAA.  
**Materia:** Seguridad en Sistemas de Cómputo I.  
**Entrega:** Final (04/12/2026).  
**Issue:** #139.  
**Rama:** `feature/seg26-descubrimiento-red`.  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr).  
**Fecha de ejecución:** 01/12/2026.

## 1. Objetivo y alcance

Realizar un descubrimiento autorizado de los puertos y servicios de la infraestructura local del proyecto Cafeterías UAA mediante Nmap, identificando su disponibilidad, exposición y correspondencia con la configuración de los contenedores Docker.

### Requisito de la rúbrica

Usar Nmap únicamente sobre la infraestructura autorizada del propio equipo.

**Entregable:** Reporte de puertos y servicios.

### Alcance de las pruebas

- Equipo Windows de laboratorio.
- Dirección localhost (127.0.0.1).
- Dirección IPv4 de la interfaz Wi-Fi del propio equipo.
- Contenedores activos del proyecto.
- Redes privadas Docker de fragmentación y analítica.
- Identificación de servicios PostgreSQL y MongoDB.
- Revisión de la política efectiva del firewall de Windows.
- Verificación de conectividad interna PostgreSQL.

No se realizaron escaneos sobre equipos ajenos, redes públicas, redes VPN ni infraestructura universitaria.

No se realizaron pruebas de explotación de vulnerabilidades ni modificaciones de las configuraciones de los servicios evaluados.

## 2. Antecedentes

Se reutilizó la infraestructura implementada durante las actividades de Ingeniería de Datos I.

| Actividad | Issue | Relación |
|---|---|---|
| DAT-32 | #44, #113 | Fragmentación horizontal y directorio |
| DAT-15 | #51 | Replicación PostgreSQL |
| DAT-19 | #72 | Monitoreo de nodos |
| DAT-20 | #79 | Usuarios y conexiones activas |
| DAT-25 | #99 | Cifrado de conexiones PostgreSQL |
| DAT-31 | #128 | Consultas distribuidas |
| SEG-30 | #55 | Auditoría de contenedores y puertos expuestos |

No fue necesario reconstruir los laboratorios existentes.

## 3. Infraestructura utilizada

| Componente | Configuración |
|---|---|
| Sistema operativo | Windows |
| Terminal | PowerShell |
| Virtualización | WSL2 |
| Distribución Linux | Ubuntu |
| Contenedores | Docker Desktop |
| Nmap | 7.993 |
| Npcap | 1.90 |
| PostgreSQL | Versión principal 18 |
| MongoDB | 8.0.38 |
| Contenedores existentes | 16 |
| Contenedores activos | 6 |
| Contenedores detenidos | 10 |
| Redes Docker identificadas | 8 |

Las pruebas se realizaron en una sola computadora utilizando servicios previamente configurados.

Los diez contenedores detenidos permanecieron sin modificaciones.

### 3.1. Inventario de servicios

| Servicio | Puerto interno | Puerto en Windows | Interfaz de escucha |
|---|---:|---:|---|
| PostgreSQL nativo | 5432 | 5432 | 0.0.0.0 y :: |
| DAT11-N0 | 5432 | 5433 | 127.0.0.1 |
| DAT11-N1 | 5432 | 5434 | 127.0.0.1 |
| DAT11-N2 | 5432 | 5435 | 127.0.0.1 |
| DAT11-N3 | 5432 | 5436 | 127.0.0.1 |
| DAT12-N1R | 5432 | No publicado | Red interna Docker |
| MongoDB analítica | 27017 | 27018 | 127.0.0.1 |

### 3.2. Identificación de procesos

Se utilizaron los comandos Get-NetTCPConnection, Get-Process y Get-Service para identificar los procesos asociados a los puertos en escucha.

| PID | Proceso | Puertos asociados |
|---:|---|---|
| 7504 | postgres | 5432 |
| 20644 | com.docker.backend | 5433, 5434, 5435, 5436, 27018 |

Se identificó el servicio nativo `postgresql-x64-18` en ejecución.

Los identificadores de procesos corresponden exclusivamente al momento de realización de las pruebas.

### 3.3. Redes privadas Docker

| Red | Componentes |
|---|---|
| cafeterias-uaa-dat11_default | N0, N1, N2, N3 y N1-R |
| cafeterias-analitica_default | MongoDB analítica |

## 4. Preparación e implementación

### 4.1. Diagnóstico inicial

Se comprobó el estado de la infraestructura mediante:

```powershell
docker ps -a
docker network ls
wsl --list --verbose
```

Se verificó la disponibilidad de herramientas de red en Windows:

```powershell
Get-Command ssh, openssl, nmap, wireshark, tshark -ErrorAction SilentlyContinue |
Select-Object Name, Source
```

También se comprobó su disponibilidad dentro de Ubuntu WSL2.

| Herramienta | Windows | Ubuntu |
|---|---|---|
| OpenSSH | Localizado | Localizado |
| OpenSSL | No localizado | Localizado |
| Nmap | No localizado | No localizado |
| tcpdump | No comprobado | No localizado |
| TShark | No localizado | No localizado |
| Wireshark | No localizado | No comprobado |

La ausencia de una herramienta en el resultado de búsqueda no demuestra necesariamente que no esté instalada; indica que no fue localizada mediante los comandos ejecutados.

### 4.2. Instalación de Nmap

Se consultó la disponibilidad del paquete mediante Winget:

```powershell
winget --version
winget search nmap
```

Winget ofrecía Nmap 7.80 mediante el paquete `Insecure.Nmap`.

Se seleccionó Nmap 7.993 y se realizó la descarga desde su sitio oficial:

https://nmap.org/download.html

Ruta de instalación:

`C:\Program Files (x86)\Nmap`

Se identificó una incidencia relacionada con el PATH de Windows, documentada posteriormente en el apartado de incidencias.

Una vez corregida, se verificó la instalación mediante:

```powershell
nmap --version
Get-Command nmap | Select-Object Name, Source
```

Resultado observado:

- Nmap 7.993.
- Npcap 1.90 indicado en la información de compilación.
- OpenSSL 3.5.9 incluido en Nmap.
- Ejecutable localizado correctamente desde PowerShell.

## 5. Casos de prueba y resultados

| ID | Procedimiento | Resultado esperado | Resultado observado | Evidencias |
|---|---|---|---|---|
| P01 | Escanear diez puertos locales mediante Nmap | Identificar puertos abiertos y cerrados | 10/10 estados coincidentes | 16 |
| P02 | Detectar servicios mediante Nmap -sV | Identificar motores PostgreSQL y MongoDB | 6/6 servicios identificados por tipo | 17 |
| P03 | Comparar localhost e IP Wi-Fi propia | Distinguir la exposición de servicios nativos y Docker | Seis puertos abiertos en localhost y uno en IP Wi-Fi | 18–23 |
| P04 | Inspeccionar redes Docker y verificar conectividad PostgreSQL | Identificar nodos internos y disponibilidad | 4/4 comprobaciones satisfactorias | 24–25 |
| P05 | Verificar estado y puertos publicados al finalizar | Conservar la infraestructura inicial | 6/6 contenedores con estado y publicación esperados | 26–27 |

## 6. P01 — Descubrimiento de puertos locales

Se ejecutó un escaneo TCP exclusivamente sobre localhost.

```powershell
nmap -sT -Pn -p 5432,5433,5434,5435,5436,27017,27018,8000,8443,2222 127.0.0.1
```

### Resultados

| Puerto | Estado esperado | Estado observado |
|---|---|---|
| 2222 | Cerrado | Cerrado |
| 5432 | Abierto | Abierto |
| 5433 | Abierto | Abierto |
| 5434 | Abierto | Abierto |
| 5435 | Abierto | Abierto |
| 5436 | Abierto | Abierto |
| 8000 | Cerrado | Cerrado |
| 8443 | Cerrado | Cerrado |
| 27017 | Cerrado | Cerrado |
| 27018 | Abierto | Abierto |

| Indicador | Resultado |
|---|---:|
| Puertos evaluados | 10 |
| Puertos abiertos | 6 |
| Puertos cerrados | 4 |
| Estados coincidentes | 10/10 |
| Duración del escaneo | 0.06 segundos |

La identificación inicial de servicios se basó en el catálogo de puertos conocidos de Nmap.

**Resultado:** Satisfactorio.

## 7. P02 — Identificación de servicios

Se ejecutó detección de servicios sobre los seis puertos abiertos identificados en P01.

```powershell
nmap -sT -sV -Pn -p 5432,5433,5434,5435,5436,27018 127.0.0.1
```

### Resultados

| Puerto | Identificación inicial | Identificación mediante -sV |
|---|---|---|
| 5432 | postgresql | PostgreSQL |
| 5433 | pyrrho | PostgreSQL |
| 5434 | sgi-arrayd | PostgreSQL |
| 5435 | sceanics | PostgreSQL |
| 5436 | pmip6-cntl | PostgreSQL |
| 27018 | mongod | MongoDB |

Los seis servicios fueron identificados correctamente por tipo de motor.

Los nombres inicialmente asociados a los puertos 5433–5436 no correspondían a los servicios realmente ejecutados.

Nmap generó cuatro huellas de servicios PostgreSQL que no pudo identificar completamente. Estas incluyeron respuestas de PostgreSQL ante sondas de protocolos incompatibles.

La versión exacta de los motores no fue determinada mediante Nmap. Las versiones de referencia se obtuvieron del inventario de infraestructura.

No se enviaron las huellas obtenidas a servicios externos.

| Indicador | Resultado |
|---|---:|
| Servicios evaluados | 6 |
| Motores identificados | 6/6 |
| Huellas no reconocidas completamente | 4 |
| Duración del escaneo | 11.43 segundos |

**Resultado:** Satisfactorio.

## 8. P03 — Verificación de exposición

### 8.1. Política efectiva del firewall

Inicialmente se consultó la configuración de los perfiles del firewall de Windows.

La primera consulta mostró `NotConfigured` para las acciones predeterminadas.

Posteriormente se consultó la política efectiva mediante:

```powershell
Get-NetFirewallProfile -PolicyStore ActiveStore |
Format-Table Name, Enabled, DefaultInboundAction, DefaultOutboundAction -AutoSize
```

| Perfil | Habilitado | Entrada predeterminada | Salida predeterminada |
|---|---|---|---|
| Domain | True | Block | Allow |
| Private | True | Block | Allow |
| Public | True | Block | Allow |

Se confirmó que los tres perfiles estaban habilitados, con bloqueo predeterminado de conexiones entrantes y permiso predeterminado de conexiones salientes.

La consulta no constituye una auditoría exhaustiva de las reglas individuales del firewall.

### 8.2. Comparación entre interfaces

Se identificó la dirección IPv4 de la interfaz Wi-Fi del propio equipo.

```powershell
$ipLocal = (Get-NetIPAddress -InterfaceAlias "Wi-Fi" -AddressFamily IPv4 |
Where-Object { $_.AddressState -eq "Preferred" } |
Select-Object -First 1).IPAddress
```

Se ejecutó el escaneo únicamente sobre la dirección del equipo autorizado.

```powershell
nmap -sT -Pn -p 5432,5433,5434,5435,5436,27018 $ipLocal
```

### Resultados

| Puerto | Servicio | Localhost | IP Wi-Fi propia |
|---|---|---|---|
| 5432 | PostgreSQL nativo | Abierto | Abierto |
| 5433 | PostgreSQL N0 | Abierto | Cerrado |
| 5434 | PostgreSQL N1 | Abierto | Cerrado |
| 5435 | PostgreSQL N2 | Abierto | Cerrado |
| 5436 | PostgreSQL N3 | Abierto | Cerrado |
| 27018 | MongoDB | Abierto | Cerrado |

| Indicador | Resultado |
|---|---:|
| Puertos evaluados | 6 |
| Puertos abiertos mediante localhost | 6 |
| Puertos abiertos mediante IP Wi-Fi | 1 |
| Puertos Docker cerrados mediante IP Wi-Fi | 5 |
| Duración del escaneo | 0.56 segundos |

Se observó que los cinco puertos publicados por Docker respondían mediante localhost, pero no mediante la dirección Wi-Fi evaluada.

PostgreSQL nativo respondió mediante ambas direcciones.

Las pruebas se realizaron desde el mismo equipo, por lo que no demuestran accesibilidad desde otros dispositivos de la red.

**Resultado:** Satisfactorio.

## 9. P04 — Inventario y conectividad interna Docker

Se inspeccionaron las redes privadas:

```powershell
docker network inspect cafeterias-uaa-dat11_default --format '{{range .Containers}}{{println .Name .IPv4Address}}{{end}}'

docker network inspect cafeterias-analitica_default --format '{{range .Containers}}{{println .Name .IPv4Address}}{{end}}'
```

### 9.1. Distribución observada

| Nodo | Dirección interna | Puerto interno |
|---|---|---:|
| N0 | 172.18.0.3 | 5432 |
| N1 | 172.18.0.4 | 5432 |
| N2 | 172.18.0.5 | 5432 |
| N3 | 172.18.0.6 | 5432 |
| N1-R | 172.18.0.2 | 5432 |
| MongoDB | 172.22.0.2 | 27017 |

Las direcciones corresponden al estado observado durante las pruebas y pueden cambiar posteriormente.

### 9.2. Publicación de la réplica

```powershell
docker port cafeterias-dat12-n1r
```

El comando no devolvió puertos publicados.

### 9.3. Conectividad PostgreSQL

Se verificó la disponibilidad de los nodos PostgreSQL desde N0 utilizando pg_isready.

```powershell
docker exec cafeterias-dat11-n0 pg_isready -h cafeterias-dat11-n1 -p 5432
docker exec cafeterias-dat11-n0 pg_isready -h cafeterias-dat11-n2 -p 5432
docker exec cafeterias-dat11-n0 pg_isready -h cafeterias-dat11-n3 -p 5432
docker exec cafeterias-dat11-n0 pg_isready -h cafeterias-dat12-n1r -p 5432
```

| Origen | Destino | Puerto | Resultado |
|---|---|---:|---|
| N0 | N1 | 5432 | accepting connections |
| N0 | N2 | 5432 | accepting connections |
| N0 | N3 | 5432 | accepting connections |
| N0 | N1-R | 5432 | accepting connections |

Se obtuvieron cuatro comprobaciones satisfactorias.

La réplica N1-R respondió desde la red interna Docker sin requerir un puerto publicado en Windows.

Estas comprobaciones complementan el descubrimiento realizado mediante Nmap desde Windows.

No constituyen un escaneo Nmap dentro de Docker ni acreditan autenticación, autorización SQL o funcionamiento de ACL.

**Resultado:** Satisfactorio.

## 10. P05 — Conciliación y verificación final

Se comprobó el estado final de los contenedores:

```powershell
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
```

También se verificó individualmente la publicación de puertos:

```powershell
docker port cafeterias-dat11-n0
docker port cafeterias-dat11-n1
docker port cafeterias-dat11-n2
docker port cafeterias-dat11-n3
docker port cafeterias-dat12-n1r
docker port cafeterias-analitica-mongodb-1
```

### Resultados

| Contenedor | Estado final | Publicación |
|---|---|---|
| N0 | Healthy | 127.0.0.1:5433 |
| N1 | Healthy | 127.0.0.1:5434 |
| N2 | Healthy | 127.0.0.1:5435 |
| N3 | Healthy | 127.0.0.1:5436 |
| N1-R | Healthy | Sin puerto publicado |
| MongoDB | Activo | 127.0.0.1:27018 |

Los seis contenedores activos conservaron su estado operativo y configuración de publicación de puertos.

Se verificó adicionalmente la rama de trabajo:

```powershell
git branch --show-current
git status --short
```

La rama correspondía a `feature/seg26-descubrimiento-red`.

No se observaron cambios pendientes antes de incorporar las evidencias.

**Resultado:** Satisfactorio.

## 11. Hallazgos de seguridad

### H01 — Exposición de PostgreSQL nativo

PostgreSQL nativo escuchaba en todas las interfaces IPv4 e IPv6.

El puerto 5432 respondió mediante localhost y la dirección Wi-Fi del propio equipo.

Se recomienda revisar la necesidad de esta exposición y las reglas efectivas de firewall durante SEG-11.

No se ha demostrado accesibilidad desde otros equipos.

### H02 — Publicación restringida de servicios Docker

Los cinco puertos publicados por Docker estaban vinculados a localhost.

Los resultados de Nmap coincidieron con esta configuración en las dos direcciones evaluadas.

No debe interpretarse esta configuración como una política completa de firewall o ACL.

### H03 — Réplica sin publicación de puertos

La réplica DAT12-N1R no tenía puertos publicados en Windows.

Se comprobó su disponibilidad desde N0 mediante la red privada Docker.

### H04 — Firewall habilitado

Los perfiles Domain, Private y Public estaban habilitados.

La política efectiva predeterminada bloqueaba conexiones entrantes y permitía conexiones salientes.

No se modificaron las reglas existentes.

### H05 — Identificación de servicios por número de puerto

La identificación inicial de Nmap no siempre correspondió al servicio realmente ejecutado.

La detección mediante -sV permitió identificar correctamente los motores PostgreSQL publicados en puertos no estándar.

## 12. Incidencias

### INC-01 — Interpretación de comandos entre PowerShell y Bash

El primer intento de consultar herramientas de red en Ubuntu mediante un comando Bash invocado desde PowerShell produjo un error de sintaxis.

Se resolvió ingresando directamente a Ubuntu:

```powershell
wsl -d Ubuntu
```

Posteriormente se ejecutó:

```bash
for herramienta in nmap openssl tcpdump tshark ssh; do
    echo "===== $herramienta ====="
    command -v "$herramienta" || echo "No localizado"
done
```

La consulta se completó satisfactoriamente.

No fue necesario modificar la configuración de WSL2.

### INC-02 — Nmap no reconocido en PowerShell

Después de instalar Nmap, los comandos `nmap --version` y `Get-Command nmap` produjeron errores de comando no reconocido.

Se comprobó la existencia del ejecutable:

```powershell
Test-Path "C:\Program Files (x86)\Nmap\nmap.exe"
```

Resultado: True.

Se verificó su funcionamiento mediante la ruta absoluta:

```powershell
& "C:\Program Files (x86)\Nmap\nmap.exe" --version
```

El ejecutable respondió correctamente.

Se agregó el directorio de instalación al PATH del usuario:

```powershell
$nmapPath = "C:\Program Files (x86)\Nmap"
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")

if (($userPath -split ";") -notcontains $nmapPath) {
    [Environment]::SetEnvironmentVariable(
        "Path",
        "$userPath;$nmapPath",
        "User"
    )
}
```

Se actualizó la sesión actual:

```powershell
$env:Path += ";C:\Program Files (x86)\Nmap"
```

Finalmente:

```powershell
nmap --version
Get-Command nmap | Select-Object Name, Source
```

Ambos comandos finalizaron satisfactoriamente.

No fue necesario reinstalar Nmap.

## 13. Evidencias

Se conservan 27 capturas originales renombradas en:

[Carpeta de evidencias del Issue #139](evidencias/issue_139/)

| Evidencias | Contenido |
|---|---|
| 01–07 | Diagnóstico inicial de infraestructura |
| 08–15 | Descarga, instalación y configuración de Nmap |
| 16 | P01 — Descubrimiento de puertos |
| 17 | P02 — Identificación de servicios |
| 18–23 | P03 — Exposición y firewall |
| 24–25 | P04 — Redes y conectividad interna |
| 26–27 | P05 — Conciliación final |

Las imágenes fueron renombradas para facilitar su identificación, conservando su contenido original.

La verificación final de Git se realizó mediante las salidas de PowerShell compartidas durante la ejecución. No se identificó una captura independiente de dicha verificación.

Las capturas correspondientes a una misma ejecución no constituyen pruebas independientes.

## 14. Actividades relacionadas

| Actividad | Aplicación de los resultados |
|---|---|
| SEG-08 | Identificación de puertos previstos para HTTPS |
| SEG-09 | Identificación del puerto previsto para SSH |
| SEG-10 | Identificación de servicios relacionados con túneles |
| SEG-11 | Configuración y verificación de firewall |
| SEG-12 | NAT y publicación de puertos |
| SEG-13 | ACL y flujos entre componentes |
| SEG-18 | Registro de conexiones de red |
| SEG-25 | Captura y análisis de tráfico |
| SEG-30 | Auditoría de contenedores y puertos expuestos, Issue #55 |

Los resultados podrán reutilizarse como antecedentes de estas actividades, sin sustituir sus pruebas específicas.

## 15. Limitaciones

- Las pruebas se realizaron en una sola computadora autorizada.
- No se evaluó el acceso desde dispositivos externos.
- No se escanearon redes universitarias, públicas o ajenas.
- No se realizó un descubrimiento exhaustivo de todos los puertos del equipo.
- No se realizaron pruebas de explotación de vulnerabilidades.
- No se ejecutó Nmap dentro de los contenedores.
- La conectividad interna PostgreSQL se comprobó mediante pg_isready.
- No se verificó directamente la conectividad interna de MongoDB.
- No se comprobaron servicios FastAPI o SSH activos.
- Nmap no determinó las versiones exactas de todos los motores.
- No se realizó una auditoría exhaustiva de reglas individuales del firewall.
- No se modificaron las reglas del firewall.
- No se implementaron nuevas reglas NAT ni ACL.
- No se eliminaron contenedores, redes ni volúmenes.
- La conservación operativa de los contenedores no constituye una comprobación exhaustiva de integridad de todos sus datos.
- No se acredita seguridad de producción ni aislamiento completo entre nodos.

## 16. Conclusión

Se realizó satisfactoriamente el descubrimiento autorizado de puertos y servicios mediante Nmap sobre la infraestructura local del proyecto Cafeterías UAA.

Se obtuvieron los siguientes resultados:

| Indicador | Resultado |
|---|---|
| Grupos de pruebas satisfactorios | 5/5 |
| Estados de puertos coincidentes | 10/10 |
| Servicios identificados por tipo | 6/6 |
| Puertos Docker restringidos según las direcciones evaluadas | 5/5 |
| Comprobaciones de conectividad interna PostgreSQL | 4/4 |
| Contenedores activos con estado y publicación conservados | 6/6 |
| Evidencias originales | 27 |

Se identificaron diferencias entre la exposición de PostgreSQL nativo y los servicios publicados mediante Docker.

Los resultados permiten establecer una referencia técnica para las actividades posteriores de firewall, NAT, ACL, bitácoras de red, captura de tráfico y auditoría de contenedores.

El requisito técnico de SEG-26 se considera satisfecho dentro del alcance experimental documentado.

El cierre del Issue #139 requiere versionar la documentación y las evidencias, completar la trazabilidad, integrar el Pull Request en main y actualizar el seguimiento en Excel.
