# Encapsulamiento, SOLID y seguridad de consultas

**Proyecto:** Cafeterías Universitarias UAA
**Materia:** Programación en Python
**Entrega:** Tercera
**Criterios:** PY-13, PY-17 y PY-25

## 1. Encapsulamiento

La clase `Alimento`, ubicada en `domain/models.py`, contiene reglas que impiden utilizar precios negativos, no finitos o con más de dos decimales.

La validación se aplica durante la construcción y las asignaciones posteriores. Esto permite preservar la invariante monetaria del objeto.

La implementación utiliza `Decimal`, evitando los problemas de precisión asociados con `float`.

## 2. Principios SOLID

| Principio | Aplicación |
|---|---|
| S — Responsabilidad única | Routers HTTP, servicios de negocio, repositorios y modelos se organizan en módulos especializados. |
| O — Abierto/cerrado | Es posible incorporar otro repositorio que cumpla un contrato existente sin modificar la lógica principal de los servicios. |
| L — Sustitución de Liskov | Se prueba que distintas implementaciones de un repositorio producen el comportamiento esperado para las operaciones del servicio. |
| I — Segregación de interfaces | Se utilizan contratos específicos como `RepositorioAlimentos`, `PermisosAdministracion` y `EscrituraCatalogo`. |
| D — Inversión de dependencias | Servicios como `ServicioCatalogo` reciben repositorios mediante sus constructores y dependen de contratos, no directamente de Psycopg. |

La evidencia muestra aplicaciones concretas de estos principios; no constituye una demostración formal de que todas las clases cumplen SOLID en cualquier circunstancia.

## 3. Seguridad de PostgreSQL

Los repositorios utilizan consultas SQL parametrizadas mediante Psycopg.

Se realizan pruebas para comprobar que entradas con caracteres y expresiones especiales permanecen en los parámetros y no se incorporan al texto de las consultas.

La API valida los identificadores UUID y limita las operaciones administrativas a usuarios autenticados con permisos sobre el establecimiento correspondiente.

## 4. Seguridad de MongoDB

Los eventos se validan con Pydantic antes de construir operaciones de escritura.

Se rechazan campos desconocidos, operadores NoSQL introducidos como claves y valores con tipos incorrectos.

Los operadores de actualización, las agregaciones y los nombres de los campos utilizados por el repositorio están definidos en el código.

## 5. Evidencias y limitaciones

Las pruebas automatizadas verifican la validación del dominio, la sustitución de repositorios y la separación entre consultas y parámetros.

Se conserva la integración real comprobada anteriormente con PostgreSQL y MongoDB.

Estas pruebas no sustituyen una auditoría de seguridad integral, análisis de todas las dependencias, pruebas de concurrencia ni una evaluación de penetración.

Los datos utilizados para las demostraciones son sintéticos.