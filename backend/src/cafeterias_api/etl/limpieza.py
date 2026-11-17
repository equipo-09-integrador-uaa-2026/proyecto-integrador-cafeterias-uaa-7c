
from decimal import Decimal, InvalidOperation

import pandas as pd

COLUMNAS = [
    "id_campus",
    "id_establecimiento",
    "id_producto",
    "nombre",
    "precio",
    "disponible",
]

CLAVE_PRODUCTO = [
    "id_campus",
    "id_establecimiento",
    "id_producto",
]

DISPONIBILIDAD = {
    "si": "true",
    "sí": "true",
    "true": "true",
    "1": "true",
    "yes": "true",
    "no": "false",
    "false": "false",
    "0": "false",
}


def normalizar_precio(texto: str) -> str | None:
    try:
        precio = Decimal(texto)

        if not precio.is_finite() or precio < 0:
            return None

        centavos = precio.quantize(Decimal("0.01"))

    except (InvalidOperation, ValueError):
        return None

    if precio != centavos:
        return None

    return f"{centavos:.2f}"


def limpiar_catalogo(
    tabla: pd.DataFrame,
) -> tuple[pd.DataFrame, dict[str, int]]:
    faltantes = sorted(set(COLUMNAS) - set(tabla.columns))

    if faltantes:
        raise ValueError(
            f"Faltan columnas obligatorias: {', '.join(faltantes)}"
        )

    datos = tabla.loc[:, COLUMNAS].copy().fillna("")

    for columna in COLUMNAS:
        datos[columna] = datos[columna].astype(str).str.strip()

    datos["nombre"] = datos["nombre"].str.replace(
        r"\s+", " ", regex=True
    )

    datos["_motivo"] = ""

    def descartar(condicion: pd.Series, motivo: str) -> None:
        pendientes = datos["_motivo"].eq("")
        datos.loc[pendientes & condicion, "_motivo"] = motivo

    # Campos vacíos
    descartar(
        datos[COLUMNAS].eq("").any(axis=1),
        "faltante",
    )

    # Identificadores enteros positivos
    ids_validos = pd.DataFrame({
        campo: datos[campo].str.fullmatch(r"[1-9][0-9]*")
        for campo in CLAVE_PRODUCTO
    }).all(axis=1)

    descartar(~ids_validos, "id_invalido")

    # Precios con precisión de centavos
    datos["_precio"] = datos["precio"].map(normalizar_precio)
    descartar(datos["_precio"].isna(), "precio_invalido")

    # Disponibilidad estandarizada
    datos["_disponible"] = (
        datos["disponible"].str.casefold().map(DISPONIBILIDAD)
    )
    descartar(
        datos["_disponible"].isna(),
        "disponibilidad_invalida",
    )

    # Duplicados entre los registros válidos
    candidatos = datos.loc[datos["_motivo"].eq("")]
    duplicados = candidatos.duplicated(
        subset=CLAVE_PRODUCTO,
        keep="first",
    )

    datos.loc[
        candidatos.index[duplicados], "_motivo"
    ] = "duplicado"

    # Construir el catálogo final
    validos = datos.loc[datos["_motivo"].eq("")].copy()
    validos["precio"] = validos["_precio"]
    validos["disponible"] = validos["_disponible"]

    limpio = validos.loc[:, COLUMNAS].reset_index(drop=True)

    motivos = [
        "faltante",
        "id_invalido",
        "precio_invalido",
        "disponibilidad_invalida",
        "duplicado",
    ]

    resumen = {
        "entrada": len(datos),
        "validos": len(limpio),
        "descartados": len(datos) - len(limpio),
        **{
            motivo: int(datos["_motivo"].eq(motivo).sum())
            for motivo in motivos
        },
    }

    return limpio, resumen
