"""DAT-29: P07. Verificacion de recuperacion sin detener servicios."""

import getpass
import json
import tempfile
from importlib import import_module
from pathlib import Path
from urllib.parse import quote_plus

from pymongo import MongoClient

from cafeterias_api.etl.analitica_mongodb import (
    importar_eventos_csv,
    leer_lotes_eventos,
)
from cafeterias_api.repositories.mongodb import RepositorioEventosMongo

prev = import_module("01_alimentacion")
ind = import_module("02_independencia_recuperacion")

BASE = prev.BASE


def main():
    clave = getpass.getpass("Contrasena de dat29_etl: ")

    uri = (
        f"mongodb://dat29_etl:{quote_plus(clave)}"
        f"@127.0.0.1:27018/{BASE}?authSource={BASE}"
    )

    filas = [
        dict(
            id_evento=i,
            fecha_hora_utc=f"2026-11-30T20:00:{i:02d}Z",
            id_campus=(i - 1) % 3 + 1,
            id_establecimiento=((i - 1) % 3 + 1) * 10,
            id_producto=(i - 1) % 2 + 1,
            tipo_evento=(
                "consulta_menu",
                "consulta_producto",
                "consulta_disponibilidad",
            )[(i - 1) % 3],
            duracion_ms=i * 10,
            resultado="error" if i % 5 == 0 else "ok",
        )
        for i in range(1, 21)
    ]

    pg_original = [
        {
            "id": 1,
            "creado_en": "2026-11-26T04:37:05.867916+00:00",
            "descripcion": "Registro inicial A",
        },
        {
            "id": 2,
            "creado_en": "2026-11-26T04:37:05.867916+00:00",
            "descripcion": "Registro inicial B",
        },
        {
            "id": 3,
            "creado_en": "2026-11-26T04:46:54.059897+00:00",
            "descripcion": "Registro creado despues del failover",
        },
        {
            "id": 4,
            "creado_en": "2026-11-26T05:05:16.25444+00:00",
            "descripcion": "Registro creado despues de la recuperacion",
        },
    ]

    antes_pg = json.loads(ind.pg_snapshot())

    prev.verificar(
        antes_pg == pg_original,
        "Cuatro registros PostgreSQL coinciden con referencia anterior al fallo",
    )

    prev.verificar(
        ind.pg("SELECT pg_is_in_recovery();") == "f",
        "N1-R sigue siendo primario",
    )

    with tempfile.TemporaryDirectory(prefix="dat29_p07_") as tmp:
        ruta = Path(tmp) / "eventos.csv"

        prev.escribir_csv(ruta, filas)

        esperado = [
            documento
            for lote in leer_lotes_eventos(ruta, 5)
            for documento in lote
        ]

        with MongoClient(
            uri,
            serverSelectionTimeoutMS=5000,
            tz_aware=True,
        ) as cliente:

            cliente.admin.command("ping")
            print("OK: Conexion MongoDB recuperada")

            col = cliente[BASE]["eventos_consulta"]

            def snapshot():
                return list(col.find({}).sort("id_evento", 1))

            antes = snapshot()

            documentos = [
                {k: v for k, v in d.items() if k != "_id"}
                for d in antes
            ]

            prev.verificar(
                documentos == esperado,
                "20 documentos recuperados coinciden con CSV reconstruido",
            )

            prev.verificar(
                any(
                    indice.get("unique")
                    and list(indice["key"].items()) == [("id_evento", 1)]
                    for indice in col.list_indexes()
                ),
                "Indice unico de eventos conservado",
            )

            repo = RepositorioEventosMongo(uri, nombre_base=BASE)

            try:
                resultado = importar_eventos_csv(repo, ruta, 5)

                print("P07 reintento:", resultado)

                prev.verificar(
                    resultado == (20, 0, 20),
                    "20 procesados, 0 nuevos, 20 existentes",
                )

                prev.verificar(
                    snapshot() == antes,
                    "Documentos completos sin cambios tras reintento",
                )

                prev.verificar(
                    repo.contar_eventos() == 20,
                    "Total final: 20 documentos",
                )

                print("Eventos por tipo:", repo.eventos_por_tipo())
                print("Resultados por campus:", repo.resultados_por_campus())

            finally:
                repo.cerrar()

    prev.verificar(
        json.loads(ind.pg_snapshot()) == antes_pg,
        "Registros PostgreSQL conservados al final",
    )

    print("P07: recuperacion y reimportacion satisfactorias")


if __name__ == "__main__":
    main()