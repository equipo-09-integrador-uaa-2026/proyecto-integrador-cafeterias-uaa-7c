from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Path, Query

from cafeterias_api.dependencies import crear_servicio_catalogo
from cafeterias_api.domain.excepciones import ProductoNoEncontrado
from cafeterias_api.domain.identificadores import IdentificadorEntidad
from cafeterias_api.schemas.productos import ProductoRespuesta, convertir_producto
from cafeterias_api.services.catalogo import ServicioCatalogo

router = APIRouter(prefix="/api/v1/productos", tags=["Productos"])

ServicioDep = Annotated[ServicioCatalogo, Depends(crear_servicio_catalogo)]


@router.get("", response_model=list[ProductoRespuesta])
def listar_productos(
    servicio: ServicioDep,
    id_campus: Annotated[int | None, Query(gt=0)] = None,
    id_establecimiento: Annotated[IdentificadorEntidad | None, Query()] = None,
) -> list[ProductoRespuesta]:
    alimentos = servicio.listar_productos(
        id_campus=id_campus, id_establecimiento=id_establecimiento
    )
    return [convertir_producto(alimento) for alimento in alimentos]


@router.get(
    "/{id_producto}",
    response_model=ProductoRespuesta,
    responses={404: {"description": "Producto no encontrado"}},
)
def obtener_producto(
    id_producto: Annotated[IdentificadorEntidad, Path()],
    id_campus: Annotated[int, Query(gt=0)],
    id_establecimiento: Annotated[IdentificadorEntidad, Query()],
    servicio: ServicioDep,
) -> ProductoRespuesta:
    try:
        alimento = servicio.obtener_producto(
            id_campus=id_campus,
            id_establecimiento=id_establecimiento,
            id_producto=id_producto,
        )
    except ProductoNoEncontrado as error:
        raise HTTPException(status_code=404, detail=str(error)) from error
    return convertir_producto(alimento)
