
"""Pruebas de validacion y almacenamiento de imagenes."""

from io import BytesIO

import pytest
from PIL import Image

from cafeterias_api.services import imagenes


def crear_imagen(
    formato: str,
    dimensiones: tuple[int, int] = (20, 20),
) -> bytes:
    """Generar una imagen sintetica en memoria."""

    salida = BytesIO()

    Image.new(
        "RGB",
        dimensiones,
        "red",
    ).save(
        salida,
        format=formato,
    )

    return salida.getvalue()


@pytest.mark.parametrize(
    ("formato", "mime"),
    [
        ("JPEG", "image/jpeg"),
        ("PNG", "image/png"),
        ("WEBP", "image/webp"),
    ],
)
def test_aceptar_formatos_permitidos(
    formato: str,
    mime: str,
) -> None:
    original = crear_imagen(formato)

    resultado = imagenes.preparar_imagen(
        original,
        mime,
    )

    with Image.open(BytesIO(resultado)) as imagen:
        assert imagen.format == "WEBP"
        assert imagen.size == (20, 20)


@pytest.mark.parametrize(
    ("contenido", "mime", "excepcion"),
    [
        (
            b"",
            "image/png",
            imagenes.ImagenNoAdmitida,
        ),
        (
            b"no es una imagen",
            "image/jpeg",
            imagenes.ImagenNoAdmitida,
        ),
        (
            crear_imagen("PNG"),
            "image/jpeg",
            imagenes.ImagenNoAdmitida,
        ),
        (
            crear_imagen("JPEG"),
            "application/pdf",
            imagenes.ImagenNoAdmitida,
        ),
        (
            b"x" * (imagenes.MAX_BYTES + 1),
            "image/jpeg",
            imagenes.ImagenExcesiva,
        ),
        (
            crear_imagen("PNG", (4097, 1)),
            "image/png",
            imagenes.ImagenDimensionesInvalidas,
        ),
        (
            crear_imagen("JPEG")[:20],
            "image/jpeg",
            imagenes.ImagenNoAdmitida,
        ),
    ],
)
def test_rechazar_imagen_invalida(
    contenido: bytes,
    mime: str,
    excepcion: type[Exception],
) -> None:
    with pytest.raises(excepcion):
        imagenes.preparar_imagen(
            contenido,
            mime,
        )


def test_guardar_y_eliminar_archivo(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path,
) -> None:
    """No utilizar la carpeta real de imagenes."""

    monkeypatch.setenv(
        "CAFETERIAS_UPLOAD_DIR",
        str(tmp_path),
    )

    original = crear_imagen("PNG")

    contenido = imagenes.preparar_imagen(
        original,
        "image/png",
    )

    url = imagenes.guardar_imagen(contenido)

    assert url.startswith("/media/productos/")
    assert url.endswith(".webp")

    nombre = url.rsplit("/", 1)[-1]
    archivo = tmp_path / nombre

    assert archivo.exists()
    assert archivo.read_bytes() == contenido

    imagenes.eliminar_imagen(url)

    assert not archivo.exists()


def test_impedir_borrado_fuera_de_carpeta(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path,
) -> None:
    monkeypatch.setenv(
        "CAFETERIAS_UPLOAD_DIR",
        str(tmp_path),
    )

    with pytest.raises(ValueError):
        imagenes.eliminar_imagen(
            "/media/productos/../../.env"
        )
