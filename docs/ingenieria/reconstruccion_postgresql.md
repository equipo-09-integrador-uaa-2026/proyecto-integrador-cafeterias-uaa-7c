# Reconstrucción del esquema PostgreSQL — Cafeterías UAA

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA  
**Materia:** Ingeniería de Datos I  
**Responsable:** Vanessa Carolina Torres Rojas  
**Fecha:** 2026-11-17  
**Issue relacionado:** #16  
**Rúbrica:** DAT-02, DAT-04, DAT-05  
**Motor:** PostgreSQL 18

## 1. Objetivo

Comprobar que el script `database/postgresql/crear_bd.sql` permite reconstruir el esquema relacional inicial desde una base de datos nueva y vacía, sin depender de los objetos creados anteriormente en la base de desarrollo.

## 2. Entorno de prueba

- **Herramienta:** pgAdmin.
- **Motor:** PostgreSQL 18.
- **Base de desarrollo:** `cafeterias_uaa_dev`.
- **Base utilizada para reconstrucción:** `cafeterias_uaa_prueba`.
- **Script ejecutado:** `database/postgresql/crear_bd.sql`.

La prueba se realizó en una base independiente para evitar modificar los datos de desarrollo.

## 3. Procedimiento

1. Crear la base de datos `cafeterias_uaa_prueba`.
2. Abrir Query Tool conectado a la nueva base.
3. Ejecutar el script `crear_bd.sql`.
4. Comprobar que termina correctamente.
5. Ejecutar consultas de verificación sobre tablas, índices y registros iniciales.
6. Guardar las capturas de los resultados.

## 4. Resultados obtenidos

| Verificación | Resultado |
|---|---|
| Tablas del esquema `public` | 18 |
| Índices personalizados | 8 |
| Campus registrados | 3 |
| Roles registrados | 3 |
| Última instrucción `ALTER TABLE` | Ejecución satisfactoria |

Los resultados coinciden con los elementos definidos en el script.

## 5. Evidencias

Las capturas se encuentran en:

`docs/ingenieria/evidencias_ingenieria/issue_16/`

- `issue16_reconstruccion_bd.png`: resultado de la consulta que verifica tablas, índices, campus y roles.
- `issue16_ejecucion_script.png`: ejecución satisfactoria de la instrucción final del script.

## 6. Limitaciones

Esta prueba confirma la reconstrucción inicial y los conteos esperados, pero no demuestra por sí sola el funcionamiento de todas las restricciones y reglas de negocio.

Las pruebas de integridad se documentan por separado en `integridad_postgresql.md`.

## 7. Conclusión

La ejecución del script en una base independiente permitió reconstruir el esquema relacional inicial de PostgreSQL con las 18 tablas, los ocho índices personalizados y los datos iniciales de campus y roles.

Los resultados constituyen evidencia de reproducibilidad del esquema para la segunda entrega del proyecto.

## 8. Referencias

- `database/postgresql/crear_bd.sql`.
- `docs/ingenieria/modelo_relacional.md`.
- `docs/ingenieria/integridad_postgresql.md`.
- GitHub Issue #16.