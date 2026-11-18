# Guía visual de la aplicación Flutter

Tema basado en Material Design 3, definido en `app_flutter/lib/tema/tema_app.dart` y aplicado en `app_flutter/lib/main.dart`.

## Colores

| Uso | Color | Código | En el código |
|---|---|---|---|
| Principal (barra superior, íconos, etiqueta "Disponible") | Azul | `#4A78A8` | `TemaApp.azul` / `colorScheme.primary` |
| Secundario (botones del selector de cantidad) | Naranja | `#F2A65A` | `TemaApp.naranja` / `colorScheme.secondary` |
| Terciario (precios) | Café | `#8D6E63` | `TemaApp.cafe` / `colorScheme.tertiary` |
| Error (etiqueta "No disponible") | Rojo suave (generado automáticamente por Material Design) | — | `colorScheme.errorContainer` |

Los demás tonos (fondos, bordes y textos) se generan automáticamente con `ColorScheme.fromSeed` a partir del azul.

## Tipografía

Tipografía por defecto de Material Design (Roboto), mediante `Theme.of(context).textTheme`:
- `titleMedium`: nombres de productos y precios.
- `bodyMedium`: descripciones.

## Componentes reutilizables

Ubicados en `app_flutter/lib/widgets/`.

| Componente | Archivo | Uso |
|---|---|---|
| `EtiquetaDisponibilidad` | `etiqueta_disponibilidad.dart` | Indica si un producto está disponible, con texto, ícono y color. |
| `TarjetaProducto` | `tarjeta_producto.dart` | Muestra nombre, descripción, precio y disponibilidad de un producto. |
| `TarjetaOpcion` | `tarjeta_opcion.dart` | Opción navegable para campus, cafeterías y establecimientos (ícono, título y subtítulo). |
| `SelectorCantidad` | `selector_cantidad.dart` | Botones − y + para elegir la cantidad de un producto (mínimo 1, máximo 20 por defecto). |

## Reglas de uso

- No escribir colores a mano en las pantallas; usar siempre `Theme.of(context).colorScheme`.
- La disponibilidad siempre se muestra con `EtiquetaDisponibilidad`, combinando texto, ícono y color para no depender solo del color.
- Las pruebas de los componentes están en `app_flutter/test/componentes_test.dart`.