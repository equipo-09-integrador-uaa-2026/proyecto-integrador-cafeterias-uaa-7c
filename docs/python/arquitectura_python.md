# Arquitectura del backend Python

> **Actualización del 25/11/2026:** las secciones de estado
> y próximas integraciones describen la arquitectura inicial.
> Actualmente existen repositorios PostgreSQL, servicios
> de administración, autenticación JWT con Argon2 y endpoints
> administrativos protegidos, comprobados localmente.
>
> Consultar
> [administracion_catalogo_postgresql.md](administracion_catalogo_postgresql.md)
> para conocer la implementación y sus limitaciones.

## Propósito

Organizar los servicios Python del sistema de cafeterías
universitarias de la UAA mediante programación orientada
a objetos y separación de responsabilidades.

## Tecnología propuesta

Se utiliza FastAPI como framework del prototipo.

Alternativas consideradas:

1. Flask: flexible y sencillo, pero requiere configurar
   más componentes para validación y OpenAPI.
2. FastAPI: permite definir rutas, validar solicitudes
   y generar documentación OpenAPI automáticamente.

La elección corresponde a DEC-012 y está pendiente de ratificación por el equipo.

## Organización

- domain: entidades, clases y reglas propias del dominio.
- repositories: interfaces y acceso a los datos.
- services: operaciones sobre entidades del sistema.
- routers: rutas HTTP de la API.
- dependencies.py: ensamblaje de servicios y repositorios.
- main.py: inicialización de FastAPI.
- tests: pruebas automatizadas.

## Estado de implementación

El catálogo funciona con productos ficticios en memoria.

No se ha conectado PostgreSQL ni MongoDB. Tampoco se ha
implementado autenticación real, pagos ni registro de pedidos.

## Diagrama de clases

```mermaid
classDiagram
    Usuario <|-- Consumidor
    Usuario <|-- GestorEstablecimiento
    Usuario <|-- AdministradorGeneral

    class Usuario {
        <<abstract>>
        +int id_usuario
        +str nombre
        +str correo
        +bool correo_verificado
        +puede_gestionar(id_establecimiento) bool
    }

    class Consumidor
    class GestorEstablecimiento {
        +int id_establecimiento_asignado
    }
    class AdministradorGeneral

    Campus "1" --> "*" Cafeteria : agrupa
    Cafeteria "1" --> "*" Establecimiento : contiene
    Establecimiento "1" --> "*" Alimento : ofrece

    class Campus {
        +int id_campus
        +str nombre
    }
    class Cafeteria {
        +int id_cafeteria
        +int id_campus
    }
    class Establecimiento {
        +int id_establecimiento
        +int id_cafeteria
        +int id_campus
    }
    class Alimento {
        +int id_producto
        +int id_establecimiento
        +int id_campus
        +Decimal precio
        +bool disponible
        +calcular_subtotal(cantidad) Decimal
    }

    class RepositorioAlimentos {
        <<interface>>
        +listar()
        +obtener()
    }
    class RepositorioAlimentosEnMemoria
    class ServicioCatalogo {
        +listar_productos()
        +obtener_producto()
    }

    RepositorioAlimentos <|.. RepositorioAlimentosEnMemoria
    ServicioCatalogo --> RepositorioAlimentos : utiliza
    RepositorioAlimentosEnMemoria --> Alimento : almacena
```

El diagrama representa relaciones conceptuales. La
implementación actual conserva las asociaciones mediante
identificadores, no mediante listas de objetos relacionados.

## Próximas integraciones

- Endpoints REST del catálogo.
- Manejo de excepciones de dominio.
- Repositorios PostgreSQL.
- Autenticación, roles y permisos reales.
- Pruebas de integración y seguridad.
