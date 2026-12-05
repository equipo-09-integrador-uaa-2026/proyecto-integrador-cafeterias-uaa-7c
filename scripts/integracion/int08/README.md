# INT-08 — Automatizaciones de Seguridad

Ejecutar desde la raíz del repositorio, en Windows PowerShell, con `.venv`, Docker Desktop y Ubuntu WSL2. Mantener `.env.int04`, `.env` MongoDB y material TLS local fuera de Git. Los scripts 01–13 ya fueron ejecutados durante el desarrollo; **no son una secuencia de arranque habitual**. Algunos modifican infraestructura y no son idempotentes.

| Script | Alcance | Tipo |
|---|---|---|
| 01 | Puente TCP y firewall restringido | Implementación, administrador |
| 02 | SSH INT08 y prueba de túnel | Implementación, llave local |
| 03 | HTTPS Uvicorn distribuido | Implementación, instancia adicional |
| 04 | Diagnóstico MongoDB inicial | Lectura |
| 05 | Inventario y respaldo MongoDB | Respaldo externo |
| 06 | Certificados y transición preferTLS | Recreación controlada MongoDB |
| 07 | Analítica Python TLS | Lectura |
| 08 | Migración de clientes y requireTLS | Recreación controlada MongoDB |
| 09 | Firewall, NAT, exposición | Lectura, administrador |
| 10 | Hardening y secretos | Lectura, administrador |
| 11 | Auditoría y almacenamiento | Diagnóstico; consulta de procesos corregida manualmente |
| 12 | Registro TCP controlado | Captura temporal |
| 13 | Suricata offline | Captura temporal y contenedor aislado |
| 14 | Validación integral del estado local | Lectura; validado localmente con 12/12 controles satisfactorios |

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/integracion/int08/14_validacion_integral_int08.ps1
```

El 14 no inicia ni detiene servicios, no escribe registros de negocio y no imprime credenciales. Verifica el entorno actual, no el ciclo de arranque INT-07. El certificado HTTPS debe estar vigente. Si falla, corregir únicamente el control indicado; no repetir 01–08 indiscriminadamente. El modo requireTLS debe conservarse en recreaciones de MongoDB mediante el overlay `backend/mongodb/compose.int08.tls.yaml`. Los clientes históricos sin TLS requieren adaptación antes de reutilizarse. No usar `down -v`, no restaurar automáticamente ni subir claves.

## Conciliación pendiente con INT-07

`Test-Int07Mongo` debe usar TLS explícito y CA local, fallar si falta la CA en modo seguro; el iniciador debe gestionar HTTPS 8443 y Flutter con origen autorizado y URL HTTPS. Validar modo Docker si se selecciona, preservar volumen de imágenes y registrar propiedad de procesos. Integrar mantenimiento de IP WSL, puente y SSH, y efectuar ciclo arranque/detención/arranque sin afectar recursos preexistentes. No se ha probado ese ciclo todavía.
