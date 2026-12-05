# Textos propuestos para trazabilidad INT-08

No sustituir los archivos históricos; incorporar tras verificar último DEC y estado de INT-07.

## Bitácora IA

| Fecha | Integrante | Herramienta | Solicitud | Aportación | Resultado y limitaciones | Trazabilidad |
|---|---|---|---|---|---|---|
| 05/12/2026 | Vanessa Carolina Torres Rojas | ChatGPT | Integrar Seguridad con el entorno distribuido real y automatizar verificaciones | Diseño, comandos, scripts PowerShell, diagnóstico de errores, propuestas TLS, SSH, firewall, respaldo MongoDB, IDS y documentación | La responsable ejecutó las pruebas locales. SSH con llave independiente, túnel autorizado y rechazo de destino, HTTPS API/Flutter, MongoDB requireTLS y 100000 eventos conservados, BitLocker, auditoría y Suricata offline. 13 scripts sin errores de sintaxis; py_compile y Ruff aprobados. Pendientes ciclo INT-07, revisión, evidencias definitivas y limitaciones descritas en informe. | Issue #242, rama feature/int08-integracion-seguridad; PR y DEC por asignar |

## Decisión técnica propuesta (numeración pendiente)

Adoptar exposición local restringida, TLS verificado en conexiones aplicables y reutilización no destructiva de servicios. Mantener instancia SSH independiente, puente restringido a WSL y MongoDB requireTLS con volumen existente; preservar scripts históricos y documentar incompatibilidades. No desactivar validación de identidad ni abrir puertos indiscriminadamente. Alternativas descartadas: FastAPI escuchando en todas las interfaces, repetir cargas sintéticas, desactivar TLS para compatibilidad. Consecuencias: gestión de certificados, adaptación del arranque INT-07, IP WSL dinámicas y mantenimiento explícito de recursos. Estado: validado por tramos localmente, pendiente conciliación y revisión independiente.
