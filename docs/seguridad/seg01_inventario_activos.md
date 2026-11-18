# SEG-01 — Inventario y clasificación de activos

**Proyecto:** Sistema multiplataforma de cafeterías universitarias de la UAA
**Materia:** Seguridad en Sistemas de Cómputo I
**Entrega:** Segunda — 18 de noviembre de 2026
**Responsable de la actividad:** Vanessa Carolina Torres Rojas
**Apoyo técnico:** Valeria Bernal Salcedo
**Issue:** #56
**Estado:** Inventario preliminar, pendiente de validación conjunta.

## 1. Objetivo

Identificar y clasificar los principales activos del sistema Cafeterías UAA para establecer su importancia, los posibles riesgos asociados y las medidas de protección necesarias durante el desarrollo y posterior despliegue.

El inventario considera componentes implementados, prototipos funcionales, servicios en pruebas locales y tecnologías previstas para la integración definitiva.

## 2. Criterios de clasificación

Se utilizan tres criterios de seguridad:

- **Confidencialidad (C):** necesidad de impedir el acceso no autorizado a información.
- **Integridad (I):** necesidad de evitar modificaciones incorrectas o no autorizadas.
- **Disponibilidad (D):** necesidad de mantener los servicios e información accesibles cuando sean necesarios.

Cada criterio recibe una valoración inicial de **Alta (A), Media (M) o Baja (B)** según las consecuencias que tendría comprometer ese activo.

Las clasificaciones representan una evaluación preliminar que deberá revisar el equipo.

## 3. Inventario de activos

Se identificaron los principales activos tecnológicos, de información y de infraestructura del sistema Cafeterías UAA.

Las clasificaciones CIA representan la criticidad prevista para el funcionamiento del sistema completo. No significan que todos los componentes ya estén desplegados o que almacenen información real.

**Escala:** A = Alta, M = Media, B = Baja.

| ID | Activo | Responsable técnico | Estado actual | C | I | D |
|---|---|---|---|---|---|---|
| ACT-01 | Aplicación Flutter | Valeria Paola | Prototipo implementado | M | A | M |
| ACT-02 | API REST FastAPI | Valeria Bernal | Prototipo implementado | A | A | A |
| ACT-03 | Base de datos PostgreSQL y esquema relacional | Vanessa Torres | Esquema implementado y probado | A | A | A |
| ACT-04 | Nodos PostgreSQL N0–N3 | Vanessa Torres | Fragmentación local implementada | A | A | A |
| ACT-05 | Réplica PostgreSQL N1-R | Vanessa Torres | Replicación experimental implementada | A | A | A |
| ACT-06 | MongoDB | Vanessa Torres / equipo | Arquitectura prevista | M | A | M |
| ACT-07 | Repositorio GitHub | Equipo completo | En uso | M | A | M |
| ACT-08 | Credenciales, certificados y llaves | Equipo completo | Material privado de desarrollo | A | A | M |
| ACT-09 | Datos sintéticos | Valeria Bernal | Generador implementado | B | M | B |
| ACT-10 | GitHub Actions y controles CI | Valeria Bernal / equipo | Implementado para Python | B | A | M |
| ACT-11 | Infraestructura Docker y Compose | Vanessa Torres | Laboratorio PostgreSQL implementado | M | A | A |
| ACT-12 | Documentación técnica | Equipo completo | En desarrollo continuo | M | A | M |
| ACT-13 | Equipos de desarrollo | Cada integrante | Equipos personales en uso | A | A | M |
| ACT-14 | Información de usuarios y pedidos | Equipo completo / Vanessa Torres | Estructura definida; integración real pendiente | A | A | A |

### 3.1. Justificación de la clasificación

**Activos de criticidad alta**

La API FastAPI, PostgreSQL y los datos de usuarios y pedidos tendrán una función central en el funcionamiento del sistema. Una alteración de estos componentes podría afectar las operaciones, la información almacenada o los permisos de acceso.

Las credenciales y llaves tienen alta confidencialidad porque su divulgación podría permitir accesos no autorizados.

**Activos de criticidad media**

La aplicación Flutter, la documentación y el repositorio requieren especialmente protección de integridad para evitar cambios incorrectos. La indisponibilidad temporal del repositorio no implica necesariamente la caída de una aplicación ya desplegada.

MongoDB se clasifica provisionalmente con confidencialidad media, ya que todavía debe definirse qué información analítica almacenará. Si utiliza información personal identificable, será necesario reevaluar esta clasificación.

**Activos de criticidad baja en confidencialidad**

Los datos sintéticos están diseñados para no contener información personal real. Por ello se consideran de baja confidencialidad, aunque es importante preservar su integridad para que las pruebas sean reproducibles.

Los procesos de integración continua tampoco deberían almacenar secretos directamente; sus resultados y configuraciones requieren protección de integridad.

### 3.2. Responsabilidad sobre los activos

Cada integrante mantiene la responsabilidad técnica principal sobre el componente que desarrolla.

La identificación, evaluación y tratamiento de riesgos de Seguridad corresponde al equipo completo.

La asignación de activos compartidos y su criticidad deberán ratificarse durante la revisión conjunta del documento.

## 4. Justificación de activos críticos

**API FastAPI:** centralizará las solicitudes de los clientes y aplicará validaciones y reglas de negocio. Una modificación no autorizada podría afectar la confiabilidad de las respuestas y operaciones.

**PostgreSQL:** contendrá información estructurada relacionada con usuarios, productos, establecimientos, pedidos y roles. Su integridad y disponibilidad serán especialmente importantes cuando el sistema esté integrado.

**Credenciales y llaves:** permitirían acceder a servicios y recursos protegidos. Su exposición puede comprometer otros activos, por lo que deben mantenerse fuera del repositorio y de las evidencias públicas.

**Repositorio GitHub:** contiene código fuente y documentación del sistema. Requiere trazabilidad de cambios, permisos adecuados y protección de la rama principal.

## 5. Dependencias entre activos

La arquitectura prevista establece el siguiente flujo:

**Flutter → API FastAPI → PostgreSQL**

Flutter consumirá la API REST mediante intercambio de JSON. FastAPI se encargará de las validaciones y de consultar las bases de datos correspondientes.

MongoDB se contempla como componente de almacenamiento analítico y continúa pendiente de integración.

Los nodos PostgreSQL actualmente están organizados en contenedores Docker para las pruebas de fragmentación y replicación. Estos contenedores no representan servidores físicos independientes.

## 6. Medidas de protección identificadas

| Control | Activos relacionados | Estado |
|---|---|---|
| HTTPS/TLS | Flutter, API | Prueba local realizada; integración pendiente |
| SSH con llaves | Servidores Linux | Laboratorio WSL2 probado |
| Túnel SSH | Comunicación entre servicios | Laboratorio local probado |
| Protección de secretos | Credenciales, código | Política documentada |
| Revisión de dependencias | Backend Python | pip-audit incorporado al CI |
| Firewall y ACL | Servidores, contenedores | Implementación y verificación pendientes |
| Replicación | PostgreSQL | Laboratorio experimental N1 → N1-R |
| Copias de seguridad y recuperación | Bases de datos | Requieren procedimiento y pruebas específicas |

## 7. Limitaciones

El inventario documenta principalmente los activos identificados en GitHub y en los laboratorios de desarrollo.

No se ha verificado directamente la configuración física de todas las computadoras del equipo.

La existencia de un componente en el repositorio no significa que esté disponible en producción ni que tenga todos sus controles de seguridad configurados.


## 8. Conclusión

El proyecto ya dispone de componentes relevantes de aplicación, base de datos, infraestructura de pruebas y desarrollo colaborativo.

El inventario permite identificar los activos que deben protegerse y organizar las futuras actividades de Seguridad en función de su importancia.

Este análisis constituye una base preliminar para la gestión de riesgos del sistema y deberá actualizarse durante la integración final.