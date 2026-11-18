# Flujo de trabajo con Git y GitHub

Reglas que sigue el equipo para trabajar en el repositorio del proyecto Cafeterías UAA.

## Ramas

- `main` conserva únicamente versiones integradas y funcionales. No se trabaja directamente en ella.
- Cada tarea se desarrolla en su propia rama, creada a partir de `main` actualizado.
- Tipos de rama:

| Prefijo | Uso | Ejemplo |
|---|---|---|
| `feature/` | Funcionalidad nueva | `feature/flutter-carrito-foros-segunda-entrega` |
| `fix/` | Corrección de errores | `fix/flutter-precio-carrito` |
| `docs/` | Documentación y configuración | `docs/repositorio-secretos-segunda-entrega` |
| `test/` | Pruebas | `test/python-api-catalogo` |

- Formato del nombre a partir de la 2ª entrega: `tipo/area-descripcion-entrega`, en minúsculas y con guiones. Las ramas anteriores a esta política conservan su nombre original.
- Las ramas no se borran después de integrarlas, para conservar la evidencia del trabajo de cada integrante.

## Issues

- Cada tarea se registra como Issue antes de empezar a programar.
- El título indica el área, la entrega y la actividad. Ejemplo: `[Flutter][2ª entrega] Prototipar carrito por establecimiento con manejo de estado y foros`.
- La descripción incluye los ID de la rúbrica, la responsable, las tareas, los criterios de aceptación y la relación con Git (rama, commits, PR y evidencias).
- Un Issue puede agrupar varias actividades de la rúbrica cuando están relacionadas entre sí.

## Commits

- Formato: `tipo(area): descripción en minúsculas (refs #número) [IA: ...]`.
- Tipos: `feat` (funcionalidad), `fix` (corrección), `docs` (documentación), `test` (pruebas) y `chore` (configuración).
- `(refs #número)` liga el commit con su Issue. Varios commits pueden referirse al mismo Issue.
- Cuando hubo asistencia de IA se indica al final: `[IA: asistido]` si la integrante escribió el contenido con apoyo, o `[IA: generado y revisado]` si la IA lo generó y la integrante lo revisó y probó.
- Antes de cada commit de código se ejecutan las verificaciones del componente (por ejemplo, `flutter analyze` y `flutter test`, o `pytest` y `ruff`).

## Pull requests

1. Antes de abrir el PR, se integran los cambios recientes de `main` en la rama (`git fetch origin` y `git merge origin/main`) y se resuelven los conflictos.
2. Título con el mismo formato de los commits, incluyendo los ID de la rúbrica.
3. La descripción resume los cambios e incluye `Closes #número` para cerrar el Issue al integrar.
4. Antes del merge se agregan la fila de la bitácora de IA (`docs/bitacora_ia.md`) y las evidencias en `docs/<area>/evidencias_<area>/issue_<número>/`.
5. Se revisa la pestaña **Files changed** y se integra con **Create a merge commit**.
6. Después del merge se actualiza el Issue con los commits, el PR y la ruta de las evidencias.

## Revisión

- La regla general del proyecto es que los PR sean revisados por una integrante distinta de quien hizo los cambios.
- Para la 2ª entrega, el equipo acordó que cada integrante revise e integre sus propios PR para cumplir con la fecha de entrega.

## Secretos

No se suben contraseñas, tokens, llaves privadas, certificados ni archivos `.env`. Ver `docs/seguridad/seg22_secretos.md`.