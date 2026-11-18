# Arquitectura por capas de la aplicación Flutter

La aplicación separa la interfaz, los datos y los modelos para que las pantallas no consulten la base de datos ni la API directamente (FL-19).

## Esquema

```mermaid
flowchart TD
    P[Pantallas y widgets<br>lib/pantallas, lib/widgets, lib/tema] --> R[CatalogoRepositorio<br>contrato abstracto]
    R --> RP[CatalogoRepositorioPrueba<br>datos sintéticos, 2ª entrega]
    R -.-> RA[Repositorio de API<br>3ª entrega]
    RA -.-> API[API REST Python]
    M[Modelos<br>lib/modelos] --- P
    M --- R
```

## Capas

| Capa | Carpeta | Responsabilidad |
|---|---|---|
| Interfaz | `lib/pantallas`, `lib/widgets`, `lib/tema` | Mostrar la información y responder al usuario. No sabe de dónde vienen los datos. |
| Datos | `lib/repositorios` | `CatalogoRepositorio` define qué datos se pueden consultar. `CatalogoRepositorioPrueba` los entrega con datos sintéticos. |
| Modelos | `lib/modelos` | `Campus`, `Cafeteria`, `Establecimiento` y `Producto`, con los mismos campos que el contrato de la API (`docs/python/contrato_api.md`). |

El repositorio que usa la app se elige únicamente en `lib/main.dart`. Para conectar la API en la 3ª entrega se creará otro repositorio que cumpla el mismo contrato, sin modificar las pantallas.

La lógica de negocio por ahora es mínima: filtros por campus, cafetería y establecimiento en el repositorio, y conversión de centavos a pesos en `Producto`. Las reglas del carrito se agregarán en su propio issue.

## Flujo de navegación

Inicio (campus) → Cafeterías → Establecimientos → Menú → Detalle de producto. Cada pantalla recibe lo que se eligió en la anterior y lo muestra como ruta de contexto (por ejemplo, *Campus Central › Edificio 47 › Antojitos*).

## Datos

- Los nombres de las cafeterías del Campus Central son reales.
- Las cafeterías de Campus Sur y Posta son inventadas; falta investigar las reales.
- Falta enlistar los nombres reales de los establecimientos de todas las cafeterías. Los establecimientos, productos y precios actuales son sintéticos.

## Pruebas

- `test/catalogo_repositorio_test.dart`: capa de datos.
- `test/navegacion_test.dart`: navegación y datos de las pantallas.