
from typing import Annotated

from fastapi import APIRouter, Depends, Query

from cafeterias_api.dependencies import crear_servicio_organizacion
from cafeterias_api.schemas.organizacion import (
    CafeteriaRespuesta,
    CampusRespuesta,
    EstablecimientoRespuesta,
)
from cafeterias_api.services.organizacion import ServicioOrganizacion

router = APIRouter(
    prefix="/api/v1",
    tags=["Organizacion"],
)

ServicioDep = Annotated[
    ServicioOrganizacion,
    Depends(crear_servicio_organizacion),
]


@router.get("/campus", response_model=list[CampusRespuesta])
def listar_campus(
    servicio: ServicioDep,
) -> list[CampusRespuesta]:
    return [
        CampusRespuesta.model_validate(campus)
        for campus in servicio.listar_campus()
    ]


@router.get("/cafeterias", response_model=list[CafeteriaRespuesta])
def listar_cafeterias(
    servicio: ServicioDep,
    id_campus: Annotated[int | None, Query(gt=0)] = None,
) -> list[CafeteriaRespuesta]:
    cafeterias = servicio.listar_cafeterias(id_campus=id_campus)

    return [
        CafeteriaRespuesta.model_validate(cafeteria)
        for cafeteria in cafeterias
    ]


@router.get(
    "/establecimientos",
    response_model=list[EstablecimientoRespuesta],
)
def listar_establecimientos(
    servicio: ServicioDep,
    id_campus: Annotated[int | None, Query(gt=0)] = None,
    id_cafeteria: Annotated[int | None, Query(gt=0)] = None,
) -> list[EstablecimientoRespuesta]:
    establecimientos = servicio.listar_establecimientos(
        id_campus=id_campus,
        id_cafeteria=id_cafeteria,
    )

    return [
        EstablecimientoRespuesta.model_validate(establecimiento)
        for establecimiento in establecimientos
    ]
