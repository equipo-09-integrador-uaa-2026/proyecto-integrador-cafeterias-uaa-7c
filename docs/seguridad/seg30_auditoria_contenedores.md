
# SEG-30 — Auditoría de contenedores Docker y puertos expuestos

**Proyecto:** Sistema multiplataforma de Cafeterías UAA.  
**Materia:** Seguridad en Sistemas de Cómputo I.  
**Rúbrica:** SEG-30.  
**Entrega original:** Segunda entrega (18/11/2026).  
**Issue:** #55.  
**Rama:** `feature/seg30-auditoria-contenedores`.  
**Responsable:** Vanessa Carolina Torres Rojas (@carii-tr).  
**Apoyo técnico inicial:** @vabersal05.  
**Fecha de ejecución:** 01/12/2026.

## 1. Objetivo y alcance

Auditar de forma no destructiva la infraestructura Docker del proyecto Cafeterías UAA, contrastando la configuración versionada de los archivos Docker Compose con los contenedores existentes, los servicios activos y los puertos publicados.

Identificar posibles exposiciones innecesarias, revisar controles de seguridad y documentar recomendaciones de mejora sin modificar la infraestructura utilizada durante Ingeniería de Datos.

### Requisito de la rúbrica

Revisar contenedores Docker y puertos expuestos.

### Alcance

- Inventario de los contenedores existentes.
- Inventario de redes Docker.
- Revisión estática de seis archivos Docker Compose.
- Validación de configuración mediante Docker Compose.
- Inspección de los seis contenedores activos.
- Comparación de puertos configurados y publicados.
- Identificación de interfaces de escucha.
- Revisión de privilegios, usuarios efectivos y capacidades.
- Revisión de montajes y volúmenes.
- Revisión de políticas de reinicio.
- Revisión de configuración de registros.
- Conciliación del estado inicial y final.

No se iniciaron los contenedores correspondientes a laboratorios detenidos ni se realizaron modificaciones sobre los recursos auditados.

## 2. Antecedentes y reutilización

| Actividad | Referencia | Componente reutilizado |
|---|---|---|
| DAT-11 / DAT-32 | Issues #44 y #113 | Fragmentación PostgreSQL |
| DAT-12 / DAT-15 | Issue #51 | Replicación física PostgreSQL |
| DAT-16 | Issue #54 | Laboratorio de failover |
| DAT-17 | Issue #66 | Laboratorio de partición de red |
| DAT-18 | Issue #69 | Laboratorio de resincronización |
| DAT-19 | Issue #72 | Monitoreo de nodos |
| DAT-20 | Issue #79 | Usuarios y conexiones |
| DAT-25 | Issue #99 | Cifrado de conexiones |
| DAT-28 | Issue #118 | Infraestructura analítica MongoDB |
| DAT-31 | Issue #128 | Consultas distribuidas |
| SEG-26 | Issue #139, PR #141, DEC-037 | Descubrimiento autorizado de puertos y servicios |

Se reutilizaron los resultados y evidencias de SEG-26 como antecedentes de exposición y conectividad.

Ver [documentación SEG-26](seg26_descubrimiento_red.md).

No se repitieron los escaneos de Nmap ni se duplicaron las capturas correspondientes al Issue #139.

## 3. Infraestructura utilizada

| Componente | Configuración |
|---|---|
| Sistema operativo | Windows |
| Terminal | PowerShell |
| Docker | 28.1.1 |
| Docker Compose | v2.35.1-desktop.1 |
| Imagen PostgreSQL | postgres:18 |
| Imagen MongoDB | mongo:8.0.38-noble |
| Contenedores existentes | 16 |
| Contenedores activos | 6 |
| Contenedores detenidos | 10 |
| Contenedores PostgreSQL saludables | 5 |
| Contenedores MongoDB activos | 1 |
| Redes Docker | 8 |

La infraestructura corresponde a un entorno local experimental.

## 4. Casos de prueba y resultados

| ID | Procedimiento | Resultado esperado | Resultado observado | Evidencias |
|---|---|---|---|---|
| P01 | Inventariar contenedores, redes y versiones | Identificar infraestructura existente | 16 contenedores y 8 redes | 01–02 |
| P02 | Revisar archivos Docker Compose | Identificar imágenes, redes y publicaciones | 6/6 archivos revisados | 03–08 |
| P03 | Validar configuración Compose | Código de salida 0 | 6/6 validaciones satisfactorias | 09 |
| P04 | Inspeccionar configuración efectiva | Coincidencia con publicaciones declaradas | 6/6 contenedores coincidentes | 10–12 |
| P05 | Comparar exposición y puertos en escucha | Cinco publicaciones locales y una réplica sin publicación | Sin discrepancias observadas | 13–14 |
| P06 | Auditar controles de seguridad | Identificar configuraciones y riesgos | Controles revisados y dos incidencias corregidas | 15–22 |
| P07 | Conciliar estado inicial y final | Conservar infraestructura existente | Estado operativo y redes conservados | 23–25 |

Resultado general: siete grupos de pruebas satisfactorios dentro del alcance documentado.

## 5. P01 — Diagnóstico inicial

Se localizaron los archivos Docker Compose versionados mediante:

```powershell
git ls-files |
Select-String -Pattern 'seg30|issue_55|compose\.ya?ml$'
```

Se identificaron seis archivos Compose y no se localizaron archivos previamente versionados específicos de SEG-30 o del Issue #55 mediante dicha búsqueda.

Se verificaron las versiones de Docker:

```powershell
docker --version
docker compose version
```

Se obtuvo el inventario inicial:

```powershell
docker ps -a --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"

docker network ls
```

### Distribución inicial

| Laboratorio | Activos | Detenidos |
|---|---:|---:|
| DAT-11 — Fragmentación | 4 | 0 |
| DAT-12 — Replicación | 1 | 0 |
| MongoDB — Analítica | 1 | 0 |
| DAT-16 — Failover | 0 | 2 |
| DAT-17 — Partición de red | 0 | 2 |
| DAT-18 — Resincronización | 0 | 2 |
| DAT-26 — Respaldo y recuperación | 0 | 4 |
| Total | 6 | 10 |

Los contenedores detenidos presentaron códigos de salida 0 y 255.

Estos estados existían antes de la auditoría. No se investigaron sus causas ni se iniciaron los laboratorios detenidos.

### Redes identificadas

| Red | Controlador |
|---|---|
| bridge | bridge |
| cafeterias-analitica_default | bridge |
| cafeterias-uaa-dat11_default | bridge |
| cafeterias-uaa-dat16_red_dat16 | bridge |
| cafeterias-uaa-dat17_red_dat17 | bridge |
| cafeterias-uaa-dat18_red_dat18 | bridge |
| host | host |
| none | null |

Resultado P01: satisfactorio.

## 6. P02 — Revisión estática de Docker Compose

Se revisaron los siguientes archivos:

| Archivo | Servicios definidos |
|---|---:|
| `database/postgresql/fragmentacion/compose.yaml` | 4 |
| `database/postgresql/replicacion/compose.yaml` | 1 |
| `backend/mongodb/compose.yaml` | 1 |
| `database/postgresql/failover_dat16/compose.yaml` | 2 |
| `database/postgresql/particion_red_dat17/compose.yaml` | 2 |
| `database/postgresql/resincronizacion_dat18/compose.yaml` | 2 |
| Total | 12 |

Para cada archivo se realizó una lectura selectiva de los campos relacionados con imágenes, nombres de contenedores, puertos, redes y privilegios.

Ejemplo de ejecución:

```powershell
Get-Content database/postgresql/fragmentacion/compose.yaml |
Select-String -Pattern 'image:|container_name:|ports:|127\.0\.0\.1|networks:|external:|privileged:|network_mode:' -Context 0,1
```

El procedimiento se repitió para los seis archivos identificados.

### Configuración observada

| Laboratorio | Publicación de puertos | Red |
|---|---|---|
| DAT-11 | 127.0.0.1:5433–5436 | Red predeterminada del proyecto |
| DAT-12 | Sin publicación al host | Red compartida DAT-11 |
| MongoDB | 127.0.0.1:27018 | Red predeterminada del proyecto |
| DAT-16 | Sin publicación declarada | red_dat16 |
| DAT-17 | Sin publicación declarada | red_dat17 |
| DAT-18 | Sin publicación declarada | red_dat18 |

Se identificaron cinco servicios con puertos publicados exclusivamente en localhost y siete sin publicación declarada al host.

No se observaron declaraciones privileged ni network_mode en las salidas seleccionadas.

La revisión selectiva no constituye una auditoría exhaustiva de todos los atributos de los archivos YAML.

Los cuatro contenedores DAT-26 no forman parte de los seis archivos Compose revisados. Su alcance se limita al inventario inicial y final.

Resultado P02: satisfactorio.

## 7. P03 — Validación de configuración Docker Compose

Se utilizó `config --quiet` para validar los archivos sin imprimir la configuración completa ni sus variables de entorno.

```powershell
docker compose -f database/postgresql/fragmentacion/compose.yaml config --quiet
Write-Host "Codigo de salida DAT-11: $LASTEXITCODE"

docker compose -f database/postgresql/replicacion/compose.yaml config --quiet
Write-Host "Codigo de salida DAT-12: $LASTEXITCODE"

docker compose -f backend/mongodb/compose.yaml config --quiet
Write-Host "Codigo de salida MongoDB: $LASTEXITCODE"

docker compose -f database/postgresql/failover_dat16/compose.yaml config --quiet
Write-Host "Codigo de salida DAT-16: $LASTEXITCODE"

docker compose -f database/postgresql/particion_red_dat17/compose.yaml config --quiet
Write-Host "Codigo de salida DAT-17: $LASTEXITCODE"

docker compose -f database/postgresql/resincronizacion_dat18/compose.yaml config --quiet
Write-Host "Codigo de salida DAT-18: $LASTEXITCODE"
```

### Resultados

| Configuración | Código de salida | Resultado |
|---|---:|---|
| DAT-11 | 0 | Correcto |
| DAT-12 | 0 | Correcto |
| MongoDB | 0 | Correcto |
| DAT-16 | 0 | Correcto |
| DAT-17 | 0 | Correcto |
| DAT-18 | 0 | Correcto |

Los seis archivos fueron interpretados satisfactoriamente por Docker Compose en el entorno actual.

No se observaron errores ni advertencias en las salidas compartidas.

La validación no acredita disponibilidad de todos los servicios, seguridad integral de las configuraciones ni funcionamiento dinámico de los laboratorios detenidos.

Resultado P03: 6/6 validaciones satisfactorias.

## 8. P04 — Auditoría mediante Docker Inspect

Se identificaron los contenedores activos:

```powershell
$contenedores = @(docker ps --format '{{.Names}}')
$contenedores
Write-Host "Total de contenedores activos: $($contenedores.Count)"
```

Se inspeccionaron las publicaciones configuradas y efectivas:

```powershell
foreach ($c in $contenedores) {
    Write-Host "`n===== $c ====="
    docker inspect --format 'PortBindings: {{json .HostConfig.PortBindings}}' $c
    docker inspect --format 'Puertos efectivos: {{json .NetworkSettings.Ports}}' $c
}
```

### Matriz de puertos

| Contenedor | Puerto interno | Publicación esperada | Publicación observada | Coincidencia |
|---|---:|---|---|---|
| N0 | 5432/tcp | 127.0.0.1:5433 | 127.0.0.1:5433 | Sí |
| N1 | 5432/tcp | 127.0.0.1:5434 | 127.0.0.1:5434 | Sí |
| N2 | 5432/tcp | 127.0.0.1:5435 | 127.0.0.1:5435 | Sí |
| N3 | 5432/tcp | 127.0.0.1:5436 | 127.0.0.1:5436 | Sí |
| N1-R | 5432/tcp | Ninguna | Ninguna | Sí |
| MongoDB | 27017/tcp | 127.0.0.1:27018 | 127.0.0.1:27018 | Sí |

Los valores de HostConfig.PortBindings y NetworkSettings.Ports coincidieron respecto a las publicaciones esperadas.

Para N1-R se observó:

- PortBindings: objeto vacío.
- NetworkSettings.Ports: 5432/tcp con valor null.

Esto indica que no existe publicación de dicho puerto al host.

### Redes asociadas

```powershell
foreach ($c in $contenedores) {
    Write-Host "`n===== $c ====="
    docker inspect --format '{{range $name, $network := .NetworkSettings.Networks}}{{println $name $network.IPAddress}}{{end}}' $c
}
```

| Contenedor | Dirección interna | Red |
|---|---|---|
| N0 | 172.18.0.3 | cafeterias-uaa-dat11_default |
| N1 | 172.18.0.4 | cafeterias-uaa-dat11_default |
| N2 | 172.18.0.5 | cafeterias-uaa-dat11_default |
| N3 | 172.18.0.6 | cafeterias-uaa-dat11_default |
| N1-R | 172.18.0.2 | cafeterias-uaa-dat11_default |
| MongoDB | 172.22.0.2 | cafeterias-analitica_default |

Las direcciones internas corresponden al momento de ejecución y pueden cambiar posteriormente.

La pertenencia a redes diferentes no constituye por sí sola una demostración de aislamiento absoluto.

Resultado P04: seis contenedores inspeccionados, sin discrepancias de publicación observadas.

## 9. P05 — Comparación de exposición esperada y observada

Se revisaron los puertos en escucha del sistema operativo.

```powershell
$puertos = @(5432,5433,5434,5435,5436,27017,27018,8000,8443,2222)

Get-NetTCPConnection -State Listen |
Where-Object { $_.LocalPort -in $puertos } |
Sort-Object LocalPort, LocalAddress |
Format-Table LocalAddress, LocalPort, State, OwningProcess -AutoSize
```

### Puertos en escucha

| Dirección | Puerto | PID | Servicio |
|---|---:|---:|---|
| :: | 5432 | 7504 | PostgreSQL nativo |
| 0.0.0.0 | 5432 | 7504 | PostgreSQL nativo |
| 127.0.0.1 | 5433 | 20644 | PostgreSQL N0 |
| 127.0.0.1 | 5434 | 20644 | PostgreSQL N1 |
| 127.0.0.1 | 5435 | 20644 | PostgreSQL N2 |
| 127.0.0.1 | 5436 | 20644 | PostgreSQL N3 |
| 127.0.0.1 | 27018 | 20644 | MongoDB |

La identificación de los procesos asociados se respalda con las pruebas de SEG-26.

Los identificadores PID corresponden al momento de ejecución.

### Clasificación de publicaciones Docker

Se procesó HostConfig.PortBindings mediante PowerShell y ConvertFrom-Json.

```powershell
foreach ($c in $contenedores) {
    $bindings = docker inspect --format '{{json .HostConfig.PortBindings}}' $c |
        ConvertFrom-Json

    if ($null -eq $bindings -or @($bindings.PSObject.Properties).Count -eq 0) {
        [PSCustomObject]@{
            Contenedor = $c
            PuertoInterno = "No publicado"
            PuertoHost = "-"
            Interfaz = "-"
            Clasificacion = "Interno Docker"
        }
    }
    else {
        foreach ($p in $bindings.PSObject.Properties) {
            foreach ($b in $p.Value) {
                $tipo = if ($b.HostIp -in @("127.0.0.1", "::1")) {
                    "Localhost"
                }
                elseif ($b.HostIp -in @("0.0.0.0", "::", "")) {
                    "Todas las interfaces"
                }
                else {
                    "Interfaz especifica"
                }

                [PSCustomObject]@{
                    Contenedor = $c
                    PuertoInterno = $p.Name
                    PuertoHost = $b.HostPort
                    Interfaz = $b.HostIp
                    Clasificacion = $tipo
                }
            }
        }
    }
}
```

| Clasificación | Esperado | Observado |
|---|---:|---:|
| Publicación en localhost | 5 | 5 |
| Sin publicación al host | 1 | 1 |
| Publicación en todas las interfaces | 0 | 0 |
| Discrepancias | 0 | 0 |

El puerto 5432 de PostgreSQL nativo se registra como hallazgo independiente y no se contabiliza como publicación Docker.

Los antecedentes de SEG-26 confirman que los cinco puertos publicados mediante Docker respondieron mediante localhost y no mediante la dirección Wi-Fi propia evaluada.

No se realizaron nuevos escaneos Nmap durante SEG-30.

Resultado P05: satisfactorio.

## 10. P06 — Revisión de controles de seguridad

### 10.1. Privilegios y aislamiento

```powershell
foreach ($c in $contenedores) {
    Write-Host "`n===== $c ====="
    docker inspect --format 'Privileged: {{.HostConfig.Privileged}}' $c
    docker inspect --format 'NetworkMode: {{.HostConfig.NetworkMode}}' $c
    docker inspect --format 'PidMode: {{.HostConfig.PidMode}}' $c
    docker inspect --format 'CapAdd: {{json .HostConfig.CapAdd}}' $c
    docker inspect --format 'CapDrop: {{json .HostConfig.CapDrop}}' $c
    docker inspect --format 'SecurityOpt: {{json .HostConfig.SecurityOpt}}' $c
}
```

| Control | Resultado observado |
|---|---|
| Privileged | false en 6/6 |
| NetworkMode | Redes Docker específicas |
| PidMode | Vacío en 6/6 |
| CapAdd | null en 6/6 |
| CapDrop | null en 6/6 |
| SecurityOpt | null en 6/6 |

No se observaron contenedores privilegiados, uso explícito de la red del host ni uso explícito de su espacio de procesos PID.

Los valores null en CapAdd, CapDrop y SecurityOpt indican que no se declararon configuraciones adicionales mediante dichos campos.

Esto no significa que Docker carezca de capacidades o mecanismos de seguridad predeterminados.

### 10.2. Usuario configurado, sistema de archivos y reinicio

```powershell
foreach ($c in $contenedores) {
    Write-Host "`n===== $c ====="
    docker inspect --format 'Usuario configurado: {{json .Config.User}}' $c
    docker inspect --format 'ReadonlyRootfs: {{.HostConfig.ReadonlyRootfs}}' $c
    docker inspect --format 'RestartPolicy: {{.HostConfig.RestartPolicy.Name}}' $c
}
```

| Contenedor | Config.User | ReadonlyRootfs | RestartPolicy |
|---|---|---|---|
| N0 | Vacío | false | no |
| N1 | Vacío | false | no |
| N2 | Vacío | false | no |
| N3 | Vacío | false | no |
| N1-R | Vacío | false | unless-stopped |
| MongoDB | Vacío | false | no |

Se identificó que los seis contenedores permiten escritura sobre su sistema de archivos raíz.

Únicamente N1-R tiene una política de reinicio unless-stopped.

Estas configuraciones se registran como oportunidades de revisión, no como incumplimientos automáticos de seguridad.

### 10.3. Usuarios efectivos

Debido a que Config.User aparecía vacío, se inspeccionaron los procesos activos.

```powershell
foreach ($c in $contenedores) {
    Write-Host "`n===== $c ====="
    docker top $c -eo user,pid,comm
}
```

| Contenedor | Proceso observado | Usuario |
|---|---|---:|
| N0 | postgres | 999 |
| N1 | postgres | 999 |
| N2 | postgres | 999 |
| N3 | postgres | 999 |
| N1-R | postgres | 999 |
| MongoDB | mongod | 999 |

Todos los procesos observados se ejecutaban con UID 999.

No se observaron procesos ejecutándose como root durante la consulta.

Esto no acredita que los procesos de inicialización nunca hayan utilizado privilegios de root.

### 10.4. Montajes y volúmenes

La primera consulta mediante una plantilla Docker presentó una incidencia de interpretación de comillas.

Se utilizó posteriormente:

```powershell
foreach ($c in $contenedores) {
    Write-Host "`n===== $c ====="

    $montajes = docker inspect --format '{{json .Mounts}}' $c |
        ConvertFrom-Json

    $montajes |
        Select-Object Type, Name, Destination, RW |
        Format-Table -AutoSize
}
```

| Contenedor | Tipo | Destino | Escritura |
|---|---|---|---|
| N0 | volume | /var/lib/postgresql | Sí |
| N1 | volume | /var/lib/postgresql | Sí |
| N2 | volume | /var/lib/postgresql | Sí |
| N3 | volume | /var/lib/postgresql | Sí |
| N1-R | volume | /var/lib/postgresql | Sí |
| MongoDB | volume | /data/db | Sí |
| MongoDB | volume | /data/configdb | Sí |
| MongoDB | bind | /docker-entrypoint-initdb.d/01-crear-usuario.js | No |

Se identificaron siete montajes de volumen y un montaje bind.

El script de inicialización MongoDB se encontraba montado en modo de solo lectura.

No se observaron destinos correspondientes al socket Docker.

No se inspeccionaron las rutas de origen de todos los montajes, sus contenidos ni todos sus permisos internos.

### 10.5. Controlador de registros

```powershell
foreach ($c in $contenedores) {
    Write-Host "`n===== $c ====="
    docker inspect --format 'LogDriver: {{.HostConfig.LogConfig.Type}}' $c
}
```

Los seis contenedores utilizan el controlador json-file.

### 10.6. Configuración de rotación de registros

La primera consulta de max-size y max-file presentó una incidencia de interpretación de plantilla.

Se corrigió mediante:

```powershell
foreach ($c in $contenedores) {
    Write-Host "`n===== $c ====="

    $logConfig = docker inspect --format '{{json .HostConfig.LogConfig}}' $c |
        ConvertFrom-Json

    $maxSize = $logConfig.Config.'max-size'
    $maxFile = $logConfig.Config.'max-file'

    if (-not $maxSize) {
        $maxSize = "No configurado explicitamente"
    }

    if (-not $maxFile) {
        $maxFile = "No configurado explicitamente"
    }

    [PSCustomObject]@{
        LogDriver = $logConfig.Type
        MaxSize = $maxSize
        MaxFile = $maxFile
    } | Format-List
}
```

| Contenedor | LogDriver | max-size explícito | max-file explícito |
|---|---|---|---|
| N0 | json-file | No | No |
| N1 | json-file | No | No |
| N2 | json-file | No | No |
| N3 | json-file | No | No |
| N1-R | json-file | No | No |
| MongoDB | json-file | No | No |

No se observaron límites explícitos de tamaño y cantidad de archivos en la configuración inspeccionada.

Se recomienda revisar la política de rotación para prevenir posibles problemas de consumo de almacenamiento.

No se midió el tamaño de los registros ni se verificó experimentalmente su rotación.

Resultado P06: controles identificados satisfactoriamente, con dos incidencias de consulta corregidas y oportunidades de mejora documentadas.

## 11. P07 — Conciliación y conservación final

Se obtuvo nuevamente el inventario:

```powershell
docker ps -a --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

docker network ls
```

Se consolidaron los conteos:

```powershell
Write-Host "Contenedores totales: $(@(docker ps -aq).Count)"
Write-Host "Contenedores activos: $(@(docker ps -q).Count)"
Write-Host "Contenedores detenidos: $(@(docker ps -aq --filter status=exited).Count)"
Write-Host "Redes Docker: $(@(docker network ls -q).Count)"
```

### Comparación inicial y final

| Indicador | Inicial | Final |
|---|---:|---:|
| Contenedores existentes | 16 | 16 |
| Contenedores activos | 6 | 6 |
| Contenedores detenidos | 10 | 10 |
| PostgreSQL saludables | 5 | 5 |
| MongoDB activos | 1 | 1 |
| Redes Docker | 8 | 8 |
| Puertos publicados por contenedores activos | 5 | 5 |

Se conservaron los nombres e identificadores de las ocho redes Docker.

Los diez contenedores detenidos permanecieron detenidos.

Los seis contenedores activos conservaron su estado operativo y publicaciones observadas.

Adicionalmente:

```powershell
git branch --show-current
git status --short
```

Se confirmó la rama feature/seg30-auditoria-contenedores y la ausencia de modificaciones pendientes antes de incorporar la documentación y evidencias.

Resultado P07: satisfactorio.

## 12. Incidencias y correcciones

### INC-01 — Error en plantilla de inspección de montajes

La primera consulta utilizó:

```powershell
foreach ($c in $contenedores) {
    Write-Host "`n===== $c ====="
    docker inspect --format '{{range .Mounts}}{{println "Tipo:" .Type "| Nombre:" .Name "| Destino:" .Destination "| Escritura:" .RW}}{{end}}' $c
}
```

Resultado:

```text
template parsing error: template: :1: function "Tipo" not defined
```

La causa probable fue la interpretación de las comillas internas al transferir la plantilla desde PowerShell a Docker.

Se sustituyó la plantilla por una consulta JSON de Mounts y procesamiento mediante ConvertFrom-Json.

La ejecución corregida permitió identificar los ocho montajes de los seis contenedores activos.

No se modificaron contenedores ni volúmenes.

Estado: resuelta.

### INC-02 — Error en plantilla de configuración de registros

La primera consulta utilizó:

```powershell
foreach ($c in $contenedores) {
    Write-Host "`n===== $c ====="
    docker inspect --format 'MaxSize: {{index .HostConfig.LogConfig.Config "max-size"}}' $c
    docker inspect --format 'MaxFile: {{index .HostConfig.LogConfig.Config "max-file"}}' $c
}
```

Resultado:

```text
template parsing error: template: :1: bad character U+002D '-'
```

La causa probable fue la pérdida de las comillas internas requeridas para interpretar las claves max-size y max-file.

Se sustituyó la consulta por una lectura JSON de HostConfig.LogConfig y procesamiento mediante PowerShell.

La ejecución corregida permitió revisar la configuración de los seis contenedores activos.

No se modificó el controlador de registros ni su configuración.

Estado: resuelta.

## 13. Hallazgos de seguridad y recomendaciones

| ID | Hallazgo | Evaluación | Recomendación |
|---|---|---|---|
| H01 | Cinco publicaciones restringidas a localhost | Favorable | Conservar la restricción mientras no exista una necesidad de acceso externo |
| H02 | Réplica sin publicación al host | Favorable | Mantener el acceso mediante la red Docker requerida |
| H03 | PostgreSQL nativo escucha en todas las interfaces | Requiere revisión | Evaluar necesidad de exposición durante SEG-11 |
| H04 | Seis contenedores no privilegiados | Favorable | Evitar habilitar privileged sin justificación |
| H05 | Procesos observados con UID 999 | Favorable | Mantener ejecución de servicios con usuarios no root |
| H06 | Sin capacidades adicionales explícitas | Favorable | Revisar las capacidades predeterminadas y aplicar mínimo privilegio cuando sea compatible |
| H07 | Sin destinos de montaje del socket Docker observados | Favorable | Evitar montajes innecesarios del socket |
| H08 | Script de inicialización MongoDB de solo lectura | Favorable | Conservar el montaje restringido |
| H09 | Sistemas de archivos raíz modificables | Mejorable | Evaluar rootfs de solo lectura y rutas de escritura necesarias |
| H10 | Sin límites explícitos de registros | Mejorable | Evaluar max-size y max-file |
| H11 | Cinco contenedores sin reinicio automático | Revisable | Definir políticas de reinicio según necesidades de disponibilidad |
| H12 | Redes Docker diferenciadas | Favorable | Complementar con pruebas específicas de comunicación y ACL |

Las recomendaciones no representan controles implementados durante esta actividad.

Cualquier modificación futura deberá evaluarse por separado, considerando compatibilidad, disponibilidad y conservación de datos.

## 14. Evidencias

Se incorporan 25 capturas PNG originales renombradas según la convención del proyecto.

[Carpeta de evidencias del Issue #55](evidencias/issue_55/)

| Evidencias | Contenido |
|---|---|
| 01–02 | P01 — Localización de archivos e inventario inicial |
| 03–08 | P02 — Revisión estática de los seis Compose |
| 09 | P03 — Validación de configuración |
| 10–12 | P04 — Inspección de publicaciones y redes |
| 13–14 | P05 — Puertos en escucha y clasificación |
| 15–22 | P06 — Controles de seguridad, montajes, usuarios, registros e incidencias |
| 23–25 | P07 — Conciliación final |

Las capturas de una misma ejecución no constituyen pruebas independientes.

No se identificó una captura independiente de la verificación final de Git. Dicha comprobación se respalda con las salidas de terminal compartidas.

### Evidencias reutilizadas

Se conservan las evidencias de SEG-26 en su ubicación original:

[Carpeta de evidencias del Issue #139](evidencias/issue_139/)

| Evidencia SEG-26 | Aplicación en SEG-30 |
|---|---|
| 04 | Antecedente de puertos en escucha |
| 06–07 | Identificación de procesos y PostgreSQL nativo |
| 16–17 | Descubrimiento de puertos e identificación de servicios |
| 21–23 | Política efectiva de firewall y exposición |
| 24–25 | Redes y conectividad PostgreSQL interna |
| 26–27 | Estado y publicación de puertos |

Estas capturas no se duplican ni se contabilizan como evidencias nuevas de SEG-30.

## 15. Seguridad y conservación

- Se utilizó exclusivamente infraestructura experimental propia y autorizada.
- Se realizaron consultas de configuración e inventario de solo lectura.
- No se iniciaron los laboratorios detenidos.
- No se detuvieron los contenedores activos.
- No se recrearon contenedores.
- No se eliminaron redes ni volúmenes.
- No se modificaron archivos Docker Compose.
- No se modificaron variables de entorno.
- No se modificaron reglas de firewall, NAT o ACL.
- No se realizaron escrituras de negocio en las bases evaluadas.
- No se realizaron escaneos sobre equipos ajenos.
- No se repitieron los escaneos Nmap.
- Se evitó imprimir configuraciones completas y variables de entorno sensibles.
- Se conservaron las evidencias anteriores de Ingeniería de Datos y SEG-26.

## 16. Limitaciones

- La auditoría corresponde a una sola computadora de laboratorio.
- La inspección dinámica comprende exclusivamente los seis contenedores activos.
- Los diez contenedores detenidos se incluyeron en el inventario, no en la auditoría dinámica.
- Los cuatro contenedores DAT-26 no se asociaron a los seis Compose revisados.
- La revisión estática fue selectiva.
- La validación Compose no garantiza funcionamiento dinámico ni seguridad integral.
- No se realizaron nuevos escaneos de puertos mediante Nmap.
- No se comprobó accesibilidad desde otros dispositivos.
- No se acredita una política completa de firewall, NAT o ACL.
- No se acredita aislamiento absoluto entre redes.
- No se inspeccionaron todos los permisos internos de los volúmenes.
- No se verificó la ejecución de procesos durante la inicialización.
- No se realizó una auditoría de vulnerabilidades de las imágenes.
- No se midió el tamaño de los registros ni se comprobó experimentalmente su rotación.
- No se verificó la configuración completa del daemon Docker.
- No se modificaron los controles identificados como mejorables.
- La conservación operativa de los contenedores no constituye una comprobación exhaustiva de integridad de los datos.
- No se acredita seguridad de producción.
- La validación experimental fue realizada por la responsable de la actividad sobre su infraestructura local. No se realizó una validación independiente por otra integrante.

## 17. Actividades relacionadas

| Actividad | Aplicación |
|---|---|
| SEG-11 | Revisión de firewall y exposición de PostgreSQL nativo |
| SEG-12 | Publicación y traducción de puertos |
| SEG-13 | Restricciones de comunicación entre componentes |
| SEG-18 | Configuración y conservación de registros |
| SEG-25 | Análisis de tráfico de red |
| SEG-26 | Descubrimiento autorizado de servicios |

Los resultados de SEG-30 sirven como antecedentes para estas actividades, sin sustituir sus pruebas específicas.

## 18. Conclusión

Se realizó satisfactoriamente la auditoría de contenedores Docker y puertos expuestos correspondiente a SEG-30.

| Indicador | Resultado |
|---|---:|
| Grupos de pruebas satisfactorios | 7/7 |
| Archivos Compose revisados | 6/6 |
| Configuraciones Compose validadas | 6/6 |
| Contenedores activos auditados | 6/6 |
| Discrepancias de publicación | 0 |
| Publicaciones en localhost | 5 |
| Contenedores activos sin publicación | 1 |
| Contenedores privilegiados | 0 |
| Procesos observados como root | 0 |
| Montajes identificados | 8 |
| Incidencias de consulta resueltas | 2/2 |
| Contenedores existentes conservados | 16/16 |
| Redes conservadas | 8/8 |
| Evidencias nuevas | 25 |
| Operaciones destructivas | 0 |

Se confirmó la correspondencia entre la configuración Compose y la publicación efectiva de puertos de los seis contenedores activos.

Se identificaron controles favorables y oportunidades de mejora relacionadas con exposición, capacidades, sistemas de archivos, políticas de reinicio y rotación de registros.

No se modificó la infraestructura durante las pruebas.

El requisito técnico de SEG-30 se considera satisfecho dentro del alcance experimental documentado.

El cierre del Issue #55 requiere completar la trazabilidad, integrar el Pull Request en main y actualizar el seguimiento en Excel. La revisión independiente por otra integrante no forma parte de las pruebas ejecutadas.
