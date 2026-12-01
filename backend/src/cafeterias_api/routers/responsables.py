
"""Endpoints para responsables de establecimientos - Issue #124."""

from collections.abc import Callable
from typing import Annotated, TypeVar
from uuid import UUID

from fastapi import (
    APIRouter,
    Depends,
    HTTPException,
    Query,
    Response,
    status,
)
from psycopg import OperationalError
from psycopg.errors import (
    CheckViolation,
    DeadlockDetected,
    ForeignKeyViolation,
    InsufficientPrivilege,
    InvalidParameterValue,
    NoDataFound,
    SerializationFailure,
    UniqueViolation,
)

from cafeterias_api.dependencies import crear_servicio_responsables
from cafeterias_api.schemas.responsables import (
    AsignarResponsableSolicitud,
    ResponsableEstablecimientoRespuesta,
    UsuarioAdministrableRespuesta,
)
from cafeterias_api.security.auditoria import (
    EventoSeguridad,
    OperacionSeguridad,
    ResultadoSeguridad,
    registrar_evento,
    registrar_operacion_fallida,
)
from cafeterias_api.security.tokens import obtener_usuario_autenticado
from cafeterias_api.services.responsables import ServicioResponsables

router = APIRouter(
    prefix="/api/v1/admin",
    tags=["Administracion de responsables"],
    responses={
        401: {"description": "Autenticacion requerida"},
        403: {"description": "Se requiere ADMIN_GENERAL"},
        404: {"description": "Usuario o asignacion no encontrada"},
        409: {"description": "Asignacion duplicada o limite alcanzado"},
        422: {"description": "Datos o referencias invalidos"},
        503: {"description": "Servicio temporalmente no disponible"},
    },
)

UsuarioDep = Annotated[
    UUID,
    Depends(obtener_usuario_autenticado),
]

ServicioDep = Annotated[
    ServicioResponsables,
    Depends(crear_servicio_responsables),
]

T = TypeVar("T")


def ejecutar_operacion_responsables(
    operacion: Callable[[], T],
    *,
    tipo_operacion: OperacionSeguridad,
    id_actor: UUID,
) -> T:
    """Traducir errores PostgreSQL sin revelar datos internos."""

    try:
        return operacion()

    except InsufficientPrivilege as error:
        registrar_operacion_fallida(
            tipo_operacion, id_actor, 403
        )
        raise HTTPException(
            status_code=403,
            detail="Se requiere el rol ADMIN_GENERAL",
        ) from error

    except NoDataFound as error:
        registrar_operacion_fallida(
            tipo_operacion, id_actor, 404
        )
        raise HTTPException(
            status_code=404,
            detail="Usuario, establecimiento o asignacion no encontrada",
        ) from error

    except (UniqueViolation, CheckViolation) as error:
        registrar_operacion_fallida(
            tipo_operacion, id_actor, 409
        )
        raise HTTPException(
            status_code=409,
            detail="Asignacion duplicada o limite de responsables alcanzado",
        ) from error

    except (InvalidParameterValue, ForeignKeyViolation) as error:
        registrar_operacion_fallida(
            tipo_operacion, id_actor, 422
        )
        raise HTTPException(
            status_code=422,
            detail="Datos de asignacion invalidos",
        ) from error

    except (
        SerializationFailure,
        DeadlockDetected,
        OperationalError,
    ) as error:
        registrar_operacion_fallida(
            tipo_operacion, id_actor, 503
        )
        raise HTTPException(
            status_code=503,
            detail="Servicio temporalmente no disponible",
            headers={"Retry-After": "1"},
        ) from error


@router.get(
    "/usuarios",
    response_model=UsuarioAdministrableRespuesta,
)
def buscar_usuario_admin(
    id_actor: UsuarioDep,
    servicio: ServicioDep,
    correo: Annotated[
        str,
        Query(min_length=3, max_length=255),
    ],
) -> UsuarioAdministrableRespuesta:
    usuario = ejecutar_operacion_responsables(
        lambda: servicio.buscar_usuario(
            id_actor=id_actor,
            correo=correo,
        ),
        tipo_operacion=OperacionSeguridad.BUSCAR_USUARIO_ADMIN,
        id_actor=id_actor,
    )

    if usuario is None:
        registrar_operacion_fallida(
            OperacionSeguridad.BUSCAR_USUARIO_ADMIN,
            id_actor,
            404,
        )
        raise HTTPException(
            status_code=404,
            detail="Usuario no encontrado",
        )

    return UsuarioAdministrableRespuesta.model_validate(
        usuario
    )


@router.get(
    "/establecimientos/{id_establecimiento}/administradores",
    response_model=list[ResponsableEstablecimientoRespuesta],
)
def listar_responsables_admin(
    id_establecimiento: UUID,
    id_actor: UsuarioDep,
    servicio: ServicioDep,
) -> list[ResponsableEstablecimientoRespuesta]:
    responsables = ejecutar_operacion_responsables(
        lambda: servicio.listar_responsables(
            id_actor=id_actor,
            id_establecimiento=id_establecimiento,
        ),
        tipo_operacion=OperacionSeguridad.LISTAR_RESPONSABLES,
        id_actor=id_actor,
    )

    return [
        ResponsableEstablecimientoRespuesta.model_validate(fila)
        for fila in responsables
    ]


@router.post(
    "/establecimientos/{id_establecimiento}/administradores",
    status_code=status.HTTP_201_CREATED,
    response_model=ResponsableEstablecimientoRespuesta,
)
def asignar_responsable_admin(
    id_establecimiento: UUID,
    solicitud: AsignarResponsableSolicitud,
    id_actor: UsuarioDep,
    servicio: ServicioDep,
) -> ResponsableEstablecimientoRespuesta:
    responsable = ejecutar_operacion_responsables(
        lambda: servicio.asignar_responsable(
            id_actor=id_actor,
            id_usuario=solicitud.id_usuario,
            id_establecimiento=id_establecimiento,
        ),
        tipo_operacion=OperacionSeguridad.ASIGNAR_RESPONSABLE,
        id_actor=id_actor,
    )

    respuesta = ResponsableEstablecimientoRespuesta.model_validate(
        responsable
    )

    registrar_evento(
        EventoSeguridad.RESPONSABLE_ASIGNADO,
        ResultadoSeguridad.EXITOSO,
        operacion=OperacionSeguridad.ASIGNAR_RESPONSABLE,
        id_usuario=id_actor,
        codigo_http=201,
    )

    return respuesta


@router.delete(
    "/establecimientos/{id_establecimiento}/administradores/{id_usuario}",
    status_code=status.HTTP_204_NO_CONTENT,
)
def revocar_responsable_admin(
    id_establecimiento: UUID,
    id_usuario: UUID,
    id_actor: UsuarioDep,
    servicio: ServicioDep,
) -> Response:
    ejecutar_operacion_responsables(
        lambda: servicio.revocar_responsable(
            id_actor=id_actor,
            id_usuario=id_usuario,
            id_establecimiento=id_establecimiento,
        ),
        tipo_operacion=OperacionSeguridad.REVOCAR_RESPONSABLE,
        id_actor=id_actor,
    )

    registrar_evento(
        EventoSeguridad.RESPONSABLE_REVOCADO,
        ResultadoSeguridad.EXITOSO,
        operacion=OperacionSeguridad.REVOCAR_RESPONSABLE,
        id_usuario=id_actor,
        codigo_http=204,
    )

    return Response(status_code=204)
