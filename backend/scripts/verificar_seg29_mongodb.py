
"""Validar lotes MongoDB en un laboratorio aislado SEG-29."""

import json
from pathlib import Path
from urllib.parse import quote

from pydantic import ValidationError
from pymongo import MongoClient

from cafeterias_api.repositories.mongodb import RepositorioEventosMongo
from scripts.probar_conexion_mongodb import cargar_variables_locales

BACKEND = Path(__file__).resolve().parents[1]

BASE = "cafeterias_uaa_analitica"

DIRECTORIO = BACKEND / "generated" / "seg29"


def evento_valido(id_evento):
    return {
        "id_evento": id_evento,
        "fecha_hora_utc": "2026-11-01T00:00:00Z",
        "id_campus": 1,
        "id_establecimiento": 10,
        "id_producto": 1,
        "tipo_evento": "consulta_menu",
        "duracion_ms": 150,
        "resultado": "ok",
    }


def main():
    confirmacion = input(
        "Confirma que MongoDB pertenece al laboratorio aislado "
        "cafeterias-seg29 (SEG29): "
    ).strip()

    if confirmacion != "SEG29":
        raise RuntimeError(
            "Laboratorio no confirmado"
        )

    variables = cargar_variables_locales(
        BACKEND / "mongodb" / ".env"
    )

    usuario = quote(
        variables["MONGO_APP_USER"],
        safe="",
    )

    contrasena = quote(
        variables["MONGO_APP_PASSWORD"],
        safe="",
    )

    uri = (
        f"mongodb://{usuario}:{contrasena}"
        f"@127.0.0.1:27018/{BASE}"
        f"?authSource={BASE}"
    )

    repositorio = RepositorioEventosMongo(uri)

    resultados = []

    try:
        repositorio.verificar_conexion()

        if repositorio.contar_eventos() != 0:
            raise RuntimeError(
                "La coleccion no esta vacia. "
                "No se realizaran escrituras."
            )

        repositorio.crear_indices()

        print("\n=== CONTROL POSITIVO ===")

        insertados, encontrados = repositorio.guardar_lote(
            [evento_valido(1)]
        )

        print("Insertados:", insertados)
        print("Encontrados:", encontrados)

        if (
            insertados != 1
            or repositorio.contar_eventos() != 1
        ):
            raise RuntimeError(
                "Control positivo no satisfactorio"
            )

        with MongoClient(
            uri,
            serverSelectionTimeoutMS=5000,
        ) as cliente:

            coleccion = cliente[BASE]["eventos_consulta"]

            inicial = list(
                coleccion.find({}).sort("id_evento", 1)
            )

            casos = [
                (
                    "campo_where",
                    {"$where": "true"},
                ),
                (
                    "operador_en_identificador",
                    {"id_evento": {"$gt": 0}},
                ),
                (
                    "operador_en_resultado",
                    {"resultado": {"$ne": "error"}},
                ),
                (
                    "campo_adicional_set",
                    {"$set": {"resultado": "ok"}},
                ),
                (
                    "operador_en_campus",
                    {"id_campus": {"$ne": None}},
                ),
            ]

            print("\n=== PRUEBAS NEGATIVAS MONGODB ===")

            for nombre, cambios in casos:
                invalido = {
                    **evento_valido(3),
                    **cambios,
                }

                rechazado = False

                try:
                    repositorio.guardar_lote(
                        [
                            evento_valido(2),
                            invalido,
                        ]
                    )

                except ValidationError:
                    rechazado = True

                actual = list(
                    coleccion.find({}).sort("id_evento", 1)
                )

                conservado = actual == inicial

                correcto = rechazado and conservado

                resultados.append(
                    {
                        "caso": nombre,
                        "documento_rechazado": rechazado,
                        "coleccion_sin_cambios": conservado,
                        "aprobado": correcto,
                    }
                )

                estado = "PASS" if correcto else "FAIL"

                print(
                    f"[{estado}] {nombre}: "
                    f"rechazado={rechazado}, "
                    f"sin cambios={conservado}"
                )

            total_final = repositorio.contar_eventos()

            print("\nDocumentos iniciales: 1")
            print("Documentos finales:", total_final)

        aprobadas = sum(
            caso["aprobado"]
            for caso in resultados
        )

        reporte = {
            "entorno": "MongoDB local aislado SEG-29",
            "control_positivo": True,
            "documentos_iniciales": 1,
            "documentos_finales": total_final,
            "total": len(resultados),
            "aprobadas": aprobadas,
            "fallidas": len(resultados) - aprobadas,
            "resultados": resultados,
        }

        DIRECTORIO.mkdir(
            parents=True,
            exist_ok=True,
        )

        destino = DIRECTORIO / "resultados_seg29_mongodb.json"

        destino.write_text(
            json.dumps(
                reporte,
                indent=2,
                ensure_ascii=False,
            ),
            encoding="utf-8",
        )

        print("\n=== RESULTADO MONGODB ===")
        print("Total:", len(resultados))
        print("Aprobadas:", aprobadas)
        print("Fallidas:", len(resultados) - aprobadas)
        print("Reporte:", destino)

        return 0 if aprobadas == len(resultados) else 1

    finally:
        repositorio.cerrar()


if __name__ == "__main__":
    raise SystemExit(main())
