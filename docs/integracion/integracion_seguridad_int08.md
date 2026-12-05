# INT-08 — Integración transversal de Seguridad

**Proyecto:** Cafeterías Universitarias UAA · **Issue:** #242 · **Rama:** `feature/int08-integracion-seguridad` · **Responsable:** @carii-tr · **Fecha:** 05/12/2026.

**Estado:** validación técnica local P0–P7 con limitaciones; P8–P10 en curso. No constituye cierre del issue ni validación de producción.

## Objetivo y arquitectura

Integrar los controles de Seguridad con Flutter, FastAPI, PostgreSQL distribuido y MongoDB analítico, conservando los datos y servicios existentes. Se trabaja en una computadora Windows con Docker Desktop y Ubuntu WSL2 NAT. Los nodos son contenedores, no equipos físicos independientes. Véase [topología](diagramas/topologia_seguridad_int08.svg).

## P0 — Diagnóstico

N0–N3 disponibles en loopback 5433–5436; réplica N1-R interna y MongoDB en loopback 27018. Se comprobaron volúmenes, redes, estado SQL y streaming asíncrono. Ubuntu dispone de SSH original y configuración experimental SEG-09. Se conservaron servicios ajenos y configuraciones privadas.

## P1 — Complementos INT-06

PR #229/#234: permisos de cafeterias_indicadores en N1–N3 y N1-R permiten leer nombre, identificadores, total y comentarios; correo y password_hash no autorizados. No se requirió migración. Se validaron HTTP 200, 401 y 403 (usuario normal y otro establecimiento), nombre del cliente y comentarios nulos/no vacíos. Pizza al Paso: Calzone de queso, comentario «Bien dorado, por favor.». La primera comparación automatizada devolvió 2/3; la segunda localizó el comentario mediante HTTP 200. Se observó codificación incorrecta de la tilde en PowerShell, mientras Flutter presentó el texto correctamente. PR #232: Affogato mostró imagen, descripción, ingredientes y alérgenos. Los cinco PNG Docker pertenecen a INT-07.

## P2 — Topología y comunicaciones

WSL NAT; Windows virtual 192.168.0.1 y Ubuntu 192.168.4.154 durante la ejecución. IP sujetas a cambio. N1-R conectado a N1 en streaming async, TLS 1.3, TLS_AES_256_GCM_SHA384. Se verificó cifrado efectivo, no identidad de servidor en la conexión de replicación por esa consulta. FastAPI HTTP 8000 y HTTPS 8443 locales; Flutter 8082 local. MongoDB y PostgreSQL no publicados en todas las interfaces.

## P3 y P4 — SSH y túneles

SEG-09: huellas Ed25519 coincidentes, configuración válida; conexión positiva y negativa confirmadas por la responsable. Se preservó SSH original 22 y SEG-09 2222. Se creó instancia INT08 2223 y llave Ed25519 independiente por incidencia de frase de protección anterior. Se corrigió conversión de rutas WSL. El puente Windows 192.168.0.1:18001 redirige al loopback 8000; firewall restringe interfaz virtual y origen Ubuntu. El túnel temporal desde Windows 18000 permitió consultar /health; destino no autorizado rechazado administrativamente. La sesión temporal se cerró, servidor permanece activo. El tramo puente TCP no cifra por sí mismo.

## P5 — TLS

Se reutilizó certificado local SEG-08 (vigencia informada hasta 09/12/2026), validación de identidad, TLS 1.3, /health y /ready 200 en modo distribuido. CORS autorizado 8082 y rechazo 9090. Flutter servido por HTTP local consumió API HTTPS, catálogo, imágenes y pedidos; se observaron modificaciones exitosas de estados de pedidos sintéticos. Confianza temporal del certificado de usuario Windows; retirar al finalizar su uso. No acredita Android, escritorio ni HTTPS de publicación del frontend.

PostgreSQL conserva TLS verify-full de INT-04; replicación TLS comprobada en P2. MongoDB inicialmente aceptaba tráfico sin TLS; autorización activa. Respaldo lógico preventivo fuera de Git, SHA-256 y línea base de diez colecciones. Se corrigió fallo de inventario del script 05; transición preferTLS preservó clientes, volumen y conteos. Se migraron clientes principales Python y overlay requireTLS; rechazo sin TLS, autenticación y analítica de 100000 eventos comprobados, conteos e índices conservados. No se probó restauración. Laboratorios históricos permanecen sin migrar. El helper actual permite URI sin TLS si falta CA, por lo que el modo de arranque seguro deberá exigir CA explícita; el servidor requireTLS rechaza la conexión sin cifrado.

## P6 — Firewall, NAT y ACL

Perfiles Windows activos, regla INT08 y portproxy restringidos; script 09 reportó cero observaciones. Verificación local de interfaces y acceso permitido. No equivale a comprobación negativa desde equipos físicos externos ni a aislamiento completo entre contenedores.

## P7 — Controles complementarios

Git ignora .env y material criptográfico consultado; no se encontraron extensiones criptográficas versionadas en la consulta. No es auditoría exhaustiva de secretos. Seis contenedores no privilegiados, procesos postgres/mongod UID 999; raíz escribible. BitLocker C: FullyEncrypted, protección On; discos virtuales identificados en C:. No acredita cifrado independiente por motor. Auditoría API real: estado_pedido_modificado HTTP 200 y autenticacion_rechazada HTTP 401; se observó WinError 10054 sin causa confirmada. tcpdump registró dos paquetes TCP del flujo real, sin pérdidas informadas. Suricata Docker 7.0.17 analizó tráfico real controlado offline, regla 1000081: una alerta positiva y cero negativas. Verificación checksum deshabilitada únicamente en análisis offline por posible offloading; no equivale a IDS continuo ni NFLOG integrado. Se corrigió permiso de lectura de configuración Suricata en revisión 2. Hardening del backend Docker definitivo pendiente de conciliación.

## P8 — Conciliación con INT-07

Issue #240 abierto según última consulta; rama remota con commits hasta 12eb595 según salida local. INT-07 proporciona arranque/detención; su verificador MongoDB no declara TLS y el arranque Uvicorn utiliza HTTP. Conciliar CA obligatoria en modo seguro, HTTPS, CORS/Flutter, overlay MongoDB, puente y SSH. No modificar rama ajena ni afirmar ciclo final antes de probarlo. Revisar PNG Docker y modalidad final con responsable INT-07.

## P9 — Validación conjunta

Pendiente de ciclo completo sobre arranque definitivo. Script 14 propuesto para verificar el estado local actual de PostgreSQL, réplica TLS, MongoDB requireTLS y analítica, HTTPS health/ready, disponibilidad Flutter, escucha SSH y puente. No sustituye pruebas de detención/arranque, autenticación SSH ni evidencia visual previa.

## P10 — Calidad y trazabilidad

13/13 scripts PowerShell sin errores de análisis sintáctico, Python py_compile código 0, Ruff aprobado, git diff --check sin salida. Se eliminó duplicado idéntico. Se verificaron exclusiones Git. Script 14 nuevo no ejecutado todavía. Evidencias deben organizarse en `docs/integracion/evidencias/int08/` sin tokens ni secretos. No se declara cantidad definitiva hasta verificar archivos. Pendientes: revisión independiente, decisión numerada tras consultar registro actualizado, PR, merge y cierre.

## Limitaciones y riesgos residuales

Entorno local de demostración; replicación asíncrona y sin garantía de pérdida cero/failover automático; certificado de duración limitada; IP WSL variables; puente HTTP local no cifrado fuera del tramo SSH; sin bloqueo externo probado, NFLOG integrado ni IDS continuo; restauración no probada; laboratorios históricos MongoDB requieren TLS; ciclo INT-07 pendiente. No se declara cumplimiento íntegro de rúbrica ni seguridad de producción.

## Referencias

INT-03 #204/PR212, INT-04 #215/PR223, INT-06 #226/PR236, INT-07 #240, INT-08 #242; SEG-08 #20, SEG-09 #24, SEG-10 #33, SEG-17 #108, SEG-18 #183, SEG-24 #171, SEG-31 #181; scripts `scripts/integracion/int08/`.

## Actualización de validación integral local — 05/12/2026

El script 14_validacion_integral_int08.ps1 obtuvo 12/12 controles satisfactorios.

Se confirmó la disponibilidad de los cuatro nodos PostgreSQL, la réplica y su streaming TLS, HTTPS health y ready, MongoDB requireTLS con 100 000 eventos analíticos, Flutter Web, escucha local SSH INT-08 y puente WSL hacia FastAPI.

Se incorporaron 42 evidencias PNG y 14 scripts PowerShell.

La decisión técnica asociada es DEC-062.

La conciliación definitiva con INT-07, el ciclo automatizado de arranque y detención y la revisión independiente permanecen pendientes.

