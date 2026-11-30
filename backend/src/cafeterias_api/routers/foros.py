
"""Endpoints de consulta de foros universitarios."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, status
from psycopg.errors import (
    CheckViolation,
    DeadlockDetected,
    ForeignKeyViolation,
    SerializationFailure,
)

from cafeterias_api.dependencies import (
    crear_servicio_foros,
    crear_servicio_publicaciones_foro,
)
from cafeterias_api.domain.excepciones import (
    ClasificacionCampusInvalida,
    ForoNoEncontrado,
    PermisoDenegado,
    PreguntaNoEncontrada,
    UsuarioForoNoEncontrado,
)
from cafeterias_api.schemas.foros import (
    ForoRespuesta,
    PreguntaCrearSolicitud,
    PreguntaRespuesta,
    RespuestaCrearSolicitud,
    RespuestaForoRespuesta,
)
from cafeterias_api.security.auditoria import (
    EventoSeguridad,
    OperacionSeguridad,
    ResultadoSeguridad,
    registrar_evento,
    registrar_operacion_fallida,
)
from cafeterias_api.security.tokens import (
    obtener_usuario_autenticado,
)
from cafeterias_api.services.foros import ServicioForos
from cafeterias_api.services.publicaciones_foro import (
    ServicioPublicacionesForo,
)

router = APIRouter(
    prefix="/api/v1",
    tags=["Foros"],
)

ServicioDep = Annotated[
    ServicioForos,
    Depends(crear_servicio_foros),
]

PublicacionesDep = Annotated[
    ServicioPublicacionesForo,
    Depends(crear_servicio_publicaciones_foro),
]

UsuarioDep = Annotated[
    UUID,
    Depends(obtener_usuario_autenticado),
]

@router.get(
    "/foros",
    response_model=list[ForoRespuesta],
)
def listar_foros(
    servicio: ServicioDep,
) -> list[ForoRespuesta]:
    foros = servicio.listar_foros()

    return [
        ForoRespuesta.model_validate(foro)
        for foro in foros
    ]


@router.get(
    "/foros/{id_foro}/preguntas",
    response_model=list[PreguntaRespuesta],
)
def listar_preguntas(
    id_foro: UUID,
    servicio: ServicioDep,
    id_campus: Annotated[
        int | None,
        Query(ge=1, le=32767),
    ] = None,
) -> list[PreguntaRespuesta]:
    try:
        preguntas = servicio.listar_preguntas(
            id_foro,
            id_campus,
        )

    except ForoNoEncontrado as error:
        raise HTTPException(
            status_code=404,
            detail="Foro no encontrado",
        ) from error

    except ClasificacionCampusInvalida as error:
        raise HTTPException(
            status_code=422,
            detail="El filtro de campus solo aplica al foro general",
        ) from error

    return [
        PreguntaRespuesta.model_validate(pregunta)
        for pregunta in preguntas
    ]


@router.get(
    "/preguntas/{id_pregunta}/respuestas",
    response_model=list[RespuestaForoRespuesta],
)
def listar_respuestas(
    id_pregunta: UUID,
    servicio: ServicioDep,
) -> list[RespuestaForoRespuesta]:
    try:
        respuestas = servicio.listar_respuestas(
            id_pregunta,
        )

    except PreguntaNoEncontrada as error:
        raise HTTPException(
            status_code=404,
            detail="Pregunta no encontrada",
        ) from error

    return [
        RespuestaForoRespuesta.model_validate(respuesta)
        for respuesta in respuestas
    ]


@router.post(
    "/foros/{id_foro}/preguntas",
    status_code=status.HTTP_201_CREATED,
    response_model=PreguntaRespuesta,
)
def publicar_pregunta(
    id_foro: UUID,
    solicitud: PreguntaCrearSolicitud,
    id_usuario: UsuarioDep,
    servicio: PublicacionesDep,
) -> PreguntaRespuesta:
    operacion = OperacionSeguridad.PUBLICAR_PREGUNTA

    try:
        pregunta = servicio.crear_pregunta(
            id_usuario=id_usuario,
            id_foro=id_foro,
            contenido=solicitud.contenido,
            id_campus=solicitud.id_campus,
        )

    except UsuarioForoNoEncontrado as error:
        registrar_operacion_fallida(
            operacion, None, 401
        )
        raise HTTPException(
            status_code=401,
            detail="Cuenta autenticada no disponible",
        ) from error

    except ForoNoEncontrado as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 404
        )
        raise HTTPException(
            status_code=404,
            detail="Foro no encontrado",
        ) from error

    except ClasificacionCampusInvalida as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 422
        )
        raise HTTPException(
            status_code=422,
            detail="Solo el foro general admite campus",
        ) from error

    except (ForeignKeyViolation, CheckViolation) as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 422
        )
        raise HTTPException(
            status_code=422,
            detail="Datos de la pregunta invalidos",
        ) from error

    except (SerializationFailure, DeadlockDetected) as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 503
        )
        raise HTTPException(
            status_code=503,
            detail="Conflicto transaccional temporal",
            headers={"Retry-After": "1"},
        ) from error

    respuesta = PreguntaRespuesta.model_validate(pregunta)

    registrar_evento(
        EventoSeguridad.PREGUNTA_PUBLICADA,
        ResultadoSeguridad.EXITOSO,
        operacion=operacion,
        id_usuario=id_usuario,
        codigo_http=201,
    )

    return respuesta


@router.post(
    "/preguntas/{id_pregunta}/respuestas",
    status_code=status.HTTP_201_CREATED,
    response_model=RespuestaForoRespuesta,
)
def publicar_respuesta(
    id_pregunta: UUID,
    solicitud: RespuestaCrearSolicitud,
    id_usuario: UsuarioDep,
    servicio: PublicacionesDep,
) -> RespuestaForoRespuesta:
    operacion = OperacionSeguridad.PUBLICAR_RESPUESTA

    try:
        respuesta = servicio.crear_respuesta(
            id_usuario=id_usuario,
            id_pregunta=id_pregunta,
            contenido=solicitud.contenido,
        )

    except UsuarioForoNoEncontrado as error:
        registrar_operacion_fallida(
            operacion, None, 401
        )
        raise HTTPException(
            status_code=401,
            detail="Cuenta autenticada no disponible",
        ) from error

    except PreguntaNoEncontrada as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 404
        )
        raise HTTPException(
            status_code=404,
            detail="Pregunta no encontrada",
        ) from error

    except PermisoDenegado as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 403
        )
        raise HTTPException(
            status_code=403,
            detail="No tiene permiso para responder",
        ) from error

    except (ForeignKeyViolation, CheckViolation) as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 422
        )
        raise HTTPException(
            status_code=422,
            detail="Datos de la respuesta invalidos",
        ) from error

    except (SerializationFailure, DeadlockDetected) as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 503
        )
        raise HTTPException(
            status_code=503,
            detail="Conflicto transaccional temporal",
            headers={"Retry-After": "1"},
        ) from error

    resultado = RespuestaForoRespuesta.model_validate(
        respuesta
    )

    registrar_evento(
        EventoSeguridad.RESPUESTA_PUBLICADA,
        ResultadoSeguridad.EXITOSO,
        operacion=operacion,
        id_usuario=id_usuario,
        codigo_http=201,
    )

    return resultado
