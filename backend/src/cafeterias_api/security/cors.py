
"""Politica CORS configurable para clientes web autorizados."""

import os

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware


def obtener_origenes_cors() -> list[str]:
    """Leer origenes permitidos desde una variable de entorno."""

    configuracion = os.getenv(
        "CAFETERIAS_CORS_ORIGINS",
        "",
    )

    origenes = [
        origen.strip()
        for origen in configuracion.split(",")
        if origen.strip()
    ]

    if "*" in origenes:
        raise ValueError(
            "CORS debe utilizar origenes explicitos"
        )

    return origenes


def configurar_cors(aplicacion: FastAPI) -> None:
    """Registrar middleware sin habilitar origenes arbitrarios."""

    aplicacion.add_middleware(
        CORSMiddleware,
        allow_origins=obtener_origenes_cors(),
        allow_credentials=False,
        allow_methods=[
            "GET",
            "POST",
            "PUT",
            "PATCH",
            "DELETE",
        ],
        allow_headers=[
            "Authorization",
            "Content-Type",
        ],
    )
