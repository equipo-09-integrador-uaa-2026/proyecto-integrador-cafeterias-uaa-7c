
"""Validacion y almacenamiento local de imagenes de productos.

Integracion Flutter FL-24 y FL-25.
"""

import os
import re
import warnings
from io import BytesIO
from pathlib import Path
from uuid import uuid4

from PIL import Image, ImageOps, UnidentifiedImageError

MAX_BYTES = 2 * 1024 * 1024
MAX_LADO = 4096
MAX_PIXELES = 12_000_000

MIMES = {
    "JPEG": "image/jpeg",
    "PNG": "image/png",
    "WEBP": "image/webp",
}


class ImagenNoAdmitida(Exception):
    """Formato, MIME o contenido no admitido."""


class ImagenExcesiva(Exception):
    """Archivo que supera el limite de bytes."""


class ImagenDimensionesInvalidas(Exception):
    """Imagen demasiado grande o animada."""


def preparar_imagen(
    contenido: bytes,
    tipo_declarado: str | None,
) -> bytes:
    """Validar y convertir la imagen a WebP sin metadatos."""

    if len(contenido) > MAX_BYTES:
        raise ImagenExcesiva(
            "La imagen supera el limite de 2 MiB"
        )

    if not contenido:
        raise ImagenNoAdmitida("La imagen esta vacia")

    if tipo_declarado not in MIMES.values():
        raise ImagenNoAdmitida(
            "El tipo de archivo no esta permitido"
        )

    try:
        with warnings.catch_warnings():
            warnings.simplefilter(
                "error",
                Image.DecompressionBombWarning,
            )

            # Primera lectura: comprobar formato y estructura.
            with Image.open(BytesIO(contenido)) as imagen:
                if imagen.format not in MIMES:
                    raise ImagenNoAdmitida(
                        "Formato de imagen no permitido"
                    )

                if MIMES[imagen.format] != tipo_declarado:
                    raise ImagenNoAdmitida(
                        "El MIME no coincide con el contenido"
                    )

                ancho, alto = imagen.size

                if (
                    ancho < 1
                    or alto < 1
                    or ancho > MAX_LADO
                    or alto > MAX_LADO
                    or ancho * alto > MAX_PIXELES
                ):
                    raise ImagenDimensionesInvalidas(
                        "Dimensiones no permitidas"
                    )

                if getattr(imagen, "n_frames", 1) != 1:
                    raise ImagenDimensionesInvalidas(
                        "No se admiten imagenes animadas"
                    )

                imagen.verify()

            # Segunda lectura: decodificar los pixeles reales.
            with Image.open(BytesIO(contenido)) as imagen:
                imagen.load()

                orientada = ImageOps.exif_transpose(imagen)

                # Conservar transparencia cuando corresponda.
                modo = (
                    "RGBA"
                    if (
                        "A" in orientada.getbands()
                        or "transparency" in orientada.info
                    )
                    else "RGB"
                )

                convertida = orientada.convert(modo)

                # Crear una imagen nueva sin metadatos originales.
                limpia = Image.new(modo, convertida.size)
                limpia.paste(convertida)

                salida = BytesIO()

                limpia.save(
                    salida,
                    format="WEBP",
                    quality=85,
                    method=4,
                )

                return salida.getvalue()

    except (
        Image.DecompressionBombError,
        Image.DecompressionBombWarning,
    ) as error:
        raise ImagenDimensionesInvalidas(
            "Dimensiones peligrosas"
        ) from error

    except (
        UnidentifiedImageError,
        OSError,
        ValueError,
        SyntaxError,
    ) as error:
        raise ImagenNoAdmitida(
            "El contenido no es una imagen valida"
        ) from error


def directorio_imagenes() -> Path:
    """Obtener la carpeta configurada para las imagenes."""

    configurado = os.getenv("CAFETERIAS_UPLOAD_DIR")

    if configurado:
        return Path(configurado).expanduser().resolve()

    # services/ -> cafeterias_api/ -> src/ -> backend/
    backend = Path(__file__).resolve().parents[3]

    return backend / "uploads" / "productos"


def guardar_imagen(contenido_webp: bytes) -> str:
    """Guardar con un nombre generado por el servidor."""

    carpeta = directorio_imagenes()
    carpeta.mkdir(parents=True, exist_ok=True)

    nombre = f"{uuid4().hex}.webp"
    destino = carpeta / nombre

    try:
        with destino.open("xb") as archivo:
            archivo.write(contenido_webp)

    except OSError:
        destino.unlink(missing_ok=True)
        raise

    return f"/media/productos/{nombre}"


def eliminar_imagen(ruta_publica: str) -> None:
    """Eliminar solo archivos con nombres generados aqui."""

    patron = r"/media/productos/[0-9a-f]{32}\.webp"

    if not re.fullmatch(patron, ruta_publica):
        raise ValueError(
            "Ruta de imagen no autorizada"
        )

    nombre = ruta_publica.rsplit("/", 1)[-1]

    ruta = directorio_imagenes() / nombre
    ruta.unlink(missing_ok=True)
