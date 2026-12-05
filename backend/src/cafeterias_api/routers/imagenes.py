
"""Subida y consulta publica de imagenes de productos."""

import re
from pathlib import Path
from typing import Annotated
from uuid import UUID

from fastapi import (
    APIRouter,
    Depends,
    File,
    HTTPException,
    UploadFile,
)
from fastapi.responses import FileResponse
from psycopg import OperationalError

from cafeterias_api.dependencies import crear_servicio_administracion
from cafeterias_api.routers.administracion import ejecutar_operacion
from cafeterias_api.schemas.imagenes import ImagenProductoRespuesta
from cafeterias_api.security.auditoria import (
    EventoSeguridad,
    OperacionSeguridad,
    ResultadoSeguridad,
    registrar_evento,
    registrar_operacion_fallida,
)
from cafeterias_api.security.tokens import obtener_usuario_autenticado
from cafeterias_api.services.administracion import (
    ServicioAdministracionCatalogo,
)
from cafeterias_api.services.imagenes import (
    MAX_BYTES,
    ImagenDimensionesInvalidas,
    ImagenExcesiva,
    ImagenNoAdmitida,
    directorio_imagenes,
)

router = APIRouter(tags=["Imagenes de productos"])

ServicioDep = Annotated[
    ServicioAdministracionCatalogo,
    Depends(crear_servicio_administracion),
]

UsuarioDep = Annotated[
    UUID,
    Depends(obtener_usuario_autenticado),
]

NombreArchivo = re.compile(r"[0-9a-f]{32}\.webp")
IMAGENES_BASE = frozenset({
    "cafe.png", "postre.png", "refresco.png", "comida.png", "combo.png",
})
DIRECTORIO_IMAGENES_BASE = (
    Path(__file__).resolve().parents[1] / "static" / "productos_base"
)


@router.post(
    "/api/v1/admin/establecimientos/{id_establecimiento}"
    "/productos/{id_producto}/imagen",
    response_model=ImagenProductoRespuesta,
    responses={
        401: {"description": "JWT ausente o invalido"},
        403: {"description": "Gestor sin permiso"},
        404: {"description": "Producto inexistente o compartido"},
        413: {"description": "Archivo mayor de 2 MiB"},
        415: {"description": "Formato de imagen no admitido"},
        422: {"description": "Archivo o dimensiones invalidas"},
        503: {"description": "Base de datos temporalmente no disponible"},
    },
)
def subir_imagen_producto(
    id_establecimiento: UUID,
    id_producto: UUID,
    imagen: Annotated[
        UploadFile,
        File(description="Imagen JPG, PNG o WebP, maximo 2 MiB"),
    ],
    servicio: ServicioDep,
    id_usuario: UsuarioDep,
) -> ImagenProductoRespuesta:
    """Recibir una imagen y actualizar su URL en PostgreSQL."""

    operacion = OperacionSeguridad.SUBIR_IMAGEN_PRODUCTO

    # Lectura limitada: nunca cargar el archivo completo
    # cuando supera el limite permitido.
    contenido = imagen.file.read(MAX_BYTES + 1)

    if len(contenido) > MAX_BYTES:
        registrar_operacion_fallida(
            operacion, id_usuario, 413
        )
        raise HTTPException(
            status_code=413,
            detail="La imagen supera el limite de 2 MiB",
        )

    try:
        url = ejecutar_operacion(
            lambda: servicio.subir_imagen_producto(
                id_usuario=id_usuario,
                id_establecimiento=id_establecimiento,
                id_producto=id_producto,
                contenido=contenido,
                tipo_declarado=imagen.content_type,
            ),
            tipo_operacion=operacion,
            id_usuario=id_usuario,
        )

    except ImagenExcesiva as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 413
        )
        raise HTTPException(
            status_code=413,
            detail="La imagen supera el limite permitido",
        ) from error

    except ImagenNoAdmitida as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 415
        )
        raise HTTPException(
            status_code=415,
            detail="La imagen debe ser JPG, PNG o WebP valido",
        ) from error

    except ImagenDimensionesInvalidas as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 422
        )
        raise HTTPException(
            status_code=422,
            detail="Dimensiones o animacion no permitidas",
        ) from error

    except OperationalError as error:
        registrar_operacion_fallida(
            operacion, id_usuario, 503
        )
        raise HTTPException(
            status_code=503,
            detail="Base de datos temporalmente no disponible",
            headers={"Retry-After": "1"},
        ) from error

    registrar_evento(
        EventoSeguridad.IMAGEN_PRODUCTO_ACTUALIZADA,
        ResultadoSeguridad.EXITOSO,
        operacion=operacion,
        id_usuario=id_usuario,
        codigo_http=200,
    )

    return ImagenProductoRespuesta(imagen_url=url)


@router.get(
    "/media/productos/{nombre}",
    response_class=FileResponse,
    responses={404: {"description": "Imagen no encontrada"}},
)
def obtener_imagen_producto(nombre: str) -> FileResponse:
    """Servir las cinco imagenes base PNG y las cargas WebP autorizadas."""

    if nombre in IMAGENES_BASE:
        archivo = DIRECTORIO_IMAGENES_BASE / nombre
        tipo = "image/png"
    elif NombreArchivo.fullmatch(nombre):
        archivo = directorio_imagenes() / nombre
        tipo = "image/webp"
    else:
        raise HTTPException(
            status_code=404,
            detail="Imagen no encontrada",
        )

    if archivo.is_symlink() or not archivo.is_file():
        raise HTTPException(
            status_code=404,
            detail="Imagen no encontrada",
        )

    return FileResponse(
        archivo,
        media_type=tipo,
        headers={
            "Cache-Control": "public, max-age=86400",
            "X-Content-Type-Options": "nosniff",
        },
    )
