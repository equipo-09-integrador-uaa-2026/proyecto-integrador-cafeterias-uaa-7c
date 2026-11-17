
from pathlib import Path

from cafeterias_api.etl.archivos import (
    cargar_registros_csv,
    guardar_registros_csv,
    guardar_registros_json,
)
from cafeterias_api.etl.lectura_json import cargar_registros_json


def main() -> None:
    salida = Path(__file__).resolve().parents[1] / "generated"

    columnas = [
        "id_campus",
        "id_establecimiento",
        "id_producto",
        "nombre",
        "precio",
        "disponible",
    ]

    registros: list[dict[str, str]] = [
        {
            "id_campus": "1",
            "id_establecimiento": "10",
            "id_producto": "1",
            "nombre": "Sandwich de prueba",
            "precio": "45.00",
            "disponible": "true",
        },
        {
            "id_campus": "1",
            "id_establecimiento": "10",
            "id_producto": "2",
            "nombre": "Agua de prueba",
            "precio": "18.00",
            "disponible": "true",
        },
        {
            "id_campus": "2",
            "id_establecimiento": "20",
            "id_producto": "1",
            "nombre": "Ensalada de prueba",
            "precio": "55.00",
            "disponible": "false",
        },
    ]

    ruta_json = salida / "catalogo_demo.json"
    ruta_csv = salida / "catalogo_demo.csv"

    guardar_registros_json(ruta_json, registros)
    guardar_registros_csv(ruta_csv, registros, columnas)

    datos_json = cargar_registros_json(ruta_json)
    datos_csv = cargar_registros_csv(ruta_csv)

    assert datos_json == registros
    assert datos_csv == registros

    print("Archivos generados correctamente.")
    print(f"Registros JSON: {len(datos_json)}")
    print(f"Registros CSV: {len(datos_csv)}")
    print(f"Carpeta de salida: {salida}")


if __name__ == "__main__":
    main()
