
"""Endpoint publico de categorias."""

from typing import Annotated

from fastapi import APIRouter, Depends

from cafeterias_api.dependencies import crear_servicio_categorias
from cafeterias_api.schemas.categorias import CategoriaRespuesta
from cafeterias_api.services.categorias import ServicioCategorias

router = APIRouter(
    prefix="/api/v1/categorias",
    tags=["Categorias"],
)

ServicioDep = Annotated[
    ServicioCategorias,
    Depends(crear_servicio_categorias),
]


@router.get(
    "",
    response_model=list[CategoriaRespuesta],
)
def listar_categorias(
    servicio: ServicioDep,
) -> list[CategoriaRespuesta]:
    return [
        CategoriaRespuesta.model_validate(categoria)
        for categoria in servicio.listar()
    ]
