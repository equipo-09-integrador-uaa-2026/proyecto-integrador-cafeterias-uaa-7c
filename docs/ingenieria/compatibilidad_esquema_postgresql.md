# Compatibilidad del esquema PostgreSQL con Python y Flutter — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Actualización:** 2026-11-27  
**Issues relacionados:** #16 (antecedente), #80 (tercera entrega)  
**Rúbrica:** Consolidación Issue #80  
**Motor:** PostgreSQL 18

## 1. Objetivo y alcance
Identificar contratos y puntos de integración del esquema consolidado. La evidencia local de PostgreSQL no equivale a una prueba extremo a extremo. Esta revisión se basa en el esquema, los scripts y los antecedentes de revisión del catálogo y carrito; no certifica la versión actual de todos los clientes.

## 2. Contratos de datos
| Aspecto | PostgreSQL | Contrato esperado para Python / Flutter |
|---|---|---|
| Identificadores | UUID; SMALLINT para campus y rol | UUID como cadena JSON; campus y rol enteros |
| Precios | NUMERIC(10,2) | Decimal en Python; centavos enteros en JSON y Flutter |
| Ingredientes/alérgenos | TEXT opcional | Adaptar representación a contrato de catálogo, sin cambiar columnas |
| Comentario | detalle_pedido.comentario TEXT nullable | Campo opcional por línea, no por unidad; acordar límite y normalización de vacío |
| Disponibilidad | menu.disponible | Booleano; revalidar al confirmar pedido |
| Usuario | correo, password_hash, roles | No exponer hash; autorización en API |
| Foro | foro, pregunta, respuesta | UUID, ámbito general/particular, campus opcional solo general |
| Pago | EFECTIVO / TARJETA_SIMULADA | Operaciones ficticias, sin cobros reales |

## 3. Responsabilidades
PostgreSQL valida pertenencia al menú, campus, propietario de cargo, máximo de asignaciones, origen del pedido, ubicación y reglas de foro. DAT-07/06/08 calculan y actualizan el total de detalle. FastAPI debe autenticar, autorizar al administrador general para asignaciones, verificar ámbito de administración y respuestas, revalidar disponibilidad y precios, gestionar transacciones y errores (incluido 40001), y aplicar las transiciones y reglas de cargos que acuerde el equipo. El trigger de asignaciones requiere permisos de UPDATE sobre establecimiento; revisar privilegios mínimos. Flutter consume JSON, no conecta directamente a PostgreSQL ni decide permisos o importes finales.

## 4. Compatibilidad y pendientes
- Catálogo: conservar tipos existentes y contrastar con `backend/src/cafeterias_api/repositories/postgresql.py` y modelos Flutter.
- Carrito: contrastar `app_flutter/lib/estado/carrito.dart` y `app_flutter/lib/pantallas/pantalla_carrito.dart`; persistencia real del comentario a través de API no comprobada.
- Pedidos y foros: probar endpoints reales, autorización, manejo de errores y operaciones transaccionales; no se acredita integración efectiva.
- MongoDB/ETL: revisar contratos de identificadores de producto y establecimiento para UUID reales; no se cambia el esquema MongoDB en este issue.
- Distribución: revisar scripts de fragmentación, replicación, permisos y enrutamiento antes de desplegar estos cambios en nodos. Las pruebas locales no demuestran consistencia distribuida.
- DEC-002: `usuario.id_campus_origen` permanece opcional aunque la decisión original indica no almacenarlo; resolver con el equipo. No condicionar identidad global a dicho campo.
- DEC-003/004: confirmar pagos presenciales/simulados, reglas de recogida y autorizaciones del foro; no habilitar cobros reales.

## 5. Instalación y resultados
Consultar `reconstruccion_postgresql.md` para la migración o instalación nueva, seguida por DAT-07, DAT-06, DAT-08 y pruebas. Resultado observado: 10/10 grupos en ambas bases. No sustituye pruebas de API, Flutter, concurrencia, seguridad o nodos distribuidos.

## 6. Criterios de aceptación pendientes de integración
Realizar petición de catálogo contra la base actualizada; registrar pedido con comentario y total correcto; rechazar un producto de otro establecimiento; verificar acceso y permisos de roles; crear pregunta y respuesta en ámbitos permitidos; verificar contratos UUID y centavos, y probar manejo de errores sin revelar detalles sensibles. Documentar resultados y capturas reales antes de declarar integración.

## 7. Referencias
`modelo_relacional.md`, `integridad_postgresql.md`, `reconstruccion_postgresql.md`, `docs/python/administracion_catalogo_postgresql.md`, `docs/python/integracion_flutter_local.md`, DEC-002/003/004/005/006, Issue #80.
