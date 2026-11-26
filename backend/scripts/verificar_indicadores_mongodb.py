
"""Comparar agregaciones MongoDB con calculos independientes en pandas."""

from math import isclose
from pathlib import Path

import pandas as pd
from ejecutar_analitica_mongodb import obtener_uri_local

from cafeterias_api.repositories.mongodb import RepositorioEventosMongo


def main() -> None:
    ruta = (
        Path(__file__).resolve().parents[1]
        / "generated"
        / "analitica_mongodb"
        / "eventos_consulta.csv"
    )

    datos = pd.read_csv(ruta)

    if datos.empty:
        raise ValueError("El CSV no contiene eventos")

    repositorio = RepositorioEventosMongo(obtener_uri_local())

    try:
        repositorio.verificar_conexion()

        total_mongo = repositorio.contar_eventos()
        assert total_mongo == len(datos)

        # 1. Consultas por tipo.
        esperado_tipos = (
            datos.groupby("tipo_evento").size().to_dict()
        )

        obtenido_tipos = {
            fila["_id"]: fila["total"]
            for fila in repositorio.eventos_por_tipo()
        }

        assert esperado_tipos == obtenido_tipos
        print("OK: consultas por tipo coinciden")

        # 2. Totales y exitos por campus.
        datos["es_exitoso"] = (
            datos["resultado"] == "ok"
        ).astype(int)

        resumen = datos.groupby("id_campus").agg(
            total=("id_evento", "size"),
            exitos=("es_exitoso", "sum"),
        )

        obtenido_campus = {
            fila["_id"]: (
                fila["total"],
                fila["exitos"],
            )
            for fila in repositorio.resultados_por_campus()
        }

        for campus, fila in resumen.iterrows():
            assert obtenido_campus[int(campus)] == (
                int(fila["total"]),
                int(fila["exitos"]),
            )

        assert len(obtenido_campus) == len(resumen)
        print("OK: resultados por campus coinciden")

        # 3. Duraciones promedio.
        esperado_promedios = (
            datos.groupby("tipo_evento")["duracion_ms"]
            .mean()
            .to_dict()
        )

        obtenido_promedios = {
            fila["_id"]: fila["promedio_ms"]
            for fila in repositorio.duracion_promedio_por_tipo()
        }

        assert esperado_promedios.keys() == obtenido_promedios.keys()

        for tipo, promedio in esperado_promedios.items():
            assert isclose(
                promedio,
                obtenido_promedios[tipo],
                rel_tol=1e-9,
                abs_tol=1e-8,
            )

        print("OK: duraciones promedio coinciden")
        print(f"OK: {total_mongo} eventos verificados")
        print("VERIFICACION DE INDICADORES APROBADA")

    finally:
        repositorio.cerrar()


if __name__ == "__main__":
    main()
