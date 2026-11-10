# Sistema de Cafeterías Universitarias UAA

Proyecto Integrador · 7° semestre · Ingeniería en Sistemas Computacionales
Universidad Autónoma de Aguascalientes · Agosto–Diciembre 2026

## Descripción
Plataforma multiplataforma que integra el menú, precios, ingredientes y
disponibilidad de las cafeterías de los campus de la UAA, y permite
realizar pedidos. Los datos están distribuidos por campus.

## Tecnologías
| Componente | Tecnología |
|---|---|
| Aplicación multiplataforma | Flutter / Dart (Android, Windows/Linux, Web) |
| API y análisis | Python, [FastAPI/Flask], pandas, Matplotlib |
| Base relacional distribuida | PostgreSQL |
| Base de analítica | MongoDB |
| Infraestructura | Docker / Docker Compose, Git, GitHub Actions |

## Arquitectura general
[Diagrama o descripción: nodos N0 (central) y N1–N3 (campus),
API Gateway, fragmentación por campus, replicación, comunicación cifrada.]

## Requisitos de instalación
- Git
- Docker y Docker Compose
- Python 3.14.7 y entorno virtual
- Flutter SDK 3.44.9

## Instrucciones de ejecución
1. Clonar el repositorio:
   `git clone https://github.com/equipo-09-integrador-uaa-2026/proyecto-integrador-cafeterias-uaa-7c.git`
2. Copiar variables de entorno:
   `cp .env.example .env` y completar los valores (no subir `.env`).
3. Levantar servicios:
   `docker compose up -d`
4. Ejecutar la app:
   `cd app_flutter && flutter run`

## Flujo de trabajo en GitHub
- `main` solo recibe cambios mediante Pull Request revisado por otro integrante.
- Ramas: `feature/`, `fix/`, `docs/`, `test/`.
- Tareas y errores se registran como Issues con responsable y criterios de terminado.
- Commits con código asistido por IA indican al final: `IA: asistido` o `IA: generado y revisado`.

## Integrantes y responsabilidades
| Integrante | GitHub | Componente principal |
|---|---|---|
| Valeria Bernal Salcedo | @vabersal05 | Servicios Python |
| Valeria Paola Chávez FLores | @Valerroska | Aplicación Flutter |
| Vanessa Carolina Torres Rojas | @carii-tr | Ingeniería de Datos |
| Todas | @vabersal05 @Valerroska @carii-tr | Seguridad |

## Documentación
- [Bitácora de uso de IA](docs/bitacora_ia.md)
- [Registro de decisiones](docs/registro_decisiones.md)
