# Arranque seguro integrado — INT-06, INT-07 e INT-08

Estado: propuesta de conciliación preparada sobre el código de INT-07. Debe validarse en Windows antes de declarar cerrado INT-07/INT-08. Referencias: #240, #242, PR #244. Se conservan las modalidades históricas Uvicorn HTTP y Docker; la modalidad predeterminada de demostración es `Seguro`.

## Requisitos

- Windows PowerShell, Docker Desktop iniciado, Ubuntu WSL2, Python `.venv`, Flutter y Chrome.
- Contenedores y volúmenes de INT-03/06 existentes (N0–N3, N1-R y MongoDB). No se crean ni recrean.
- `backend/.env.int04`, `backend/mongodb/.env`, CA PostgreSQL de INT-04, certificado y llave HTTPS de INT-08, CA MongoDB de INT-08. No publicar estos archivos ni regenerarlos durante el arranque.
- MongoDB ya migrado a `requireTLS` y certificado HTTPS vigente y confiado por Windows; CORS permite `http://localhost:8082`.
- Configuración persistente SSH INT-08, puerto 2223, portproxy y firewall limitado a la interfaz y dirección actual de WSL. No se alteran direcciones, reglas ni certificados. Si cambia la IP WSL, el diagnóstico se cancela y requiere reconciliación explícita. Las consultas de firewall pueden requerir PowerShell elevado; no elevar indiscriminadamente las aplicaciones.
- No iniciar la modalidad Docker distribuida en paralelo con Uvicorn. La modalidad Docker sigue pendiente de una validación positiva de integración segura.

## Uso habitual

Desde la raíz del repositorio, después de incorporar el parche:

```powershell
& .\scripts\arranque\iniciar_proyecto.ps1 -ModoApi Seguro -SoloDiagnostico
& .\scripts\arranque\iniciar_proyecto.ps1 -ModoApi Seguro
& .\scripts\arranque\verificar_proyecto.ps1 -ModoSeguro
```

FastAPI HTTPS: https://localhost:8443 ; Flutter Web: http://localhost:8082 ; API HTTP auxiliar 127.0.0.1:8000 únicamente para el puente WSL ya restringido. El frontend no se sirve por HTTPS. Se conservan las dos instancias FastAPI del entorno probado; no se garantiza limitación distribuida de intentos ni coherencia entre estados en memoria de ambos procesos. Para la demostración, usar Flutter por HTTPS y no efectuar operaciones de negocio simultáneamente por la API HTTP auxiliar.

Si Flutter ya está activo pero fue iniciado manualmente antes de INT-07, cerrar únicamente esa consola propia con Ctrl+C y volver a ejecutar el iniciador. No se adopta un proceso Flutter de identidad desconocida. Las API preexistentes válidas se reutilizan y no se consideran propias. Los contenedores activos preexistentes se conservan; los detenidos autorizados se inician por ID, registrando su identidad. Si falla un control, no se deshabilita TLS ni se ejecutan cargas sintéticas. Los servicios iniciados antes de un fallo se conservan para conciliación.

## Detención controlada

Cerrar primero las consolas Flutter y luego las dos consolas Uvicorn propias (si existen) con Ctrl+C. No cerrar procesos ajenos. En la terminal de gestión:

```powershell
& .\scripts\arranque\detener_proyecto.ps1 -SoloDiagnostico
& .\scripts\arranque\detener_proyecto.ps1
```

El mecanismo original conserva su registro local de propiedad y evita matar procesos de forma forzada. Solo detiene contenedores que inició y cuya identidad sigue coincidiendo. Los contenedores preexistentes, los volúmenes, SSH persistente, firewall y portproxy permanecen; no se abre un túnel de sesión permanente, no se elimina ninguna base. Si hay aplicaciones aún activas, el script se niega a detener sus bases. No usar `down -v`, `prune`, ni detener Docker Desktop mientras se utilicen las bases. Para una prueba de arranque desde bases detenidas, coordinar mantenimiento separado.

## Verificación y evidencia

El diagnóstico previo no acredita el funcionamiento de todos los servicios. Tras iniciar, el verificador base de INT-07 comprueba inventario, volúmenes, rol PostgreSQL, réplica, MongoDB y catálogo; el complemento comprueba streaming TLS, HTTPS/ready, analítica, CORS, SSH/puente y disponibilidad Flutter. Se requieren las configuraciones y puertos conocidos de la máquina de demostración. Confirmar visualmente en el navegador que Flutter utiliza HTTPS y muestra datos/imágenes INT-06. No acredita IDS continuo, NFLOG, restauración, conexión desde equipos externos, la modalidad Docker segura ni el ciclo completo hasta ejecutarlo.

## Trazabilidad

Se reutiliza INT-07 de @vabersal05. La ampliación de conciliación fue preparada con asistencia de ChatGPT para revisión y ejecución por las integrantes del equipo. No es una prueba ejecutada en Windows ni un merge realizado. No modifica cargas INT-06, migraciones INT-08 ni archivos privados.
