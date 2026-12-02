
"""Pruebas de subida, permisos y actualizacion SQL de imagenes."""

from io import BytesIO
from unittest.mock import MagicMock, Mock
from uuid import UUID

import pytest
from PIL import Image

from cafeterias_api.domain.excepciones import (
    PermisoDenegado,
    ProductoNoEncontrado,
)
from cafeterias_api.repositories.administracion import (
    RepositorioAdministracionPostgres,
)
from cafeterias_api.services.administracion import (
    ServicioAdministracionCatalogo,
)
from cafeterias_api.services.imagenes import ImagenNoAdmitida

ACTOR = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")


def imagen_png() -> bytes:
    salida = BytesIO()
    Image.new("RGB", (20, 20), "blue").save(
        salida, format="PNG"
    )
    return salida.getvalue()


@pytest.fixture
def entorno(monkeypatch, tmp_path):
    monkeypatch.setenv("CAFETERIAS_UPLOAD_DIR", str(tmp_path))

    repositorio = Mock()
    permisos = Mock()

    permisos.puede_administrar.return_value = True
    repositorio.actualizar_imagen_producto.return_value = True

    servicio = ServicioAdministracionCatalogo(
        repositorio,
        permisos,
    )

    return servicio, repositorio, permisos, tmp_path


def subir(servicio):
    return servicio.subir_imagen_producto(
        id_usuario=ACTOR,
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        contenido=imagen_png(),
        tipo_declarado="image/png",
    )


def test_guardar_y_actualizar_url(entorno):
    servicio, repositorio, permisos, carpeta = entorno

    url = subir(servicio)

    assert url.startswith("/media/productos/")
    assert url.endswith(".webp")

    archivo = carpeta / url.rsplit("/", 1)[-1]
    assert archivo.is_file()

    with Image.open(archivo) as imagen:
        assert imagen.format == "WEBP"

    permisos.puede_administrar.assert_called_once_with(
        ACTOR, ESTABLECIMIENTO
    )

    repositorio.actualizar_imagen_producto.assert_called_once_with(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        imagen_url=url,
    )


def test_rechazar_gestor_ajeno(entorno):
    servicio, repositorio, permisos, carpeta = entorno
    permisos.puede_administrar.return_value = False

    with pytest.raises(PermisoDenegado):
        subir(servicio)

    repositorio.actualizar_imagen_producto.assert_not_called()
    assert list(carpeta.iterdir()) == []


def test_eliminar_archivo_si_producto_no_editable(entorno):
    servicio, repositorio, _, carpeta = entorno
    repositorio.actualizar_imagen_producto.return_value = False

    with pytest.raises(ProductoNoEncontrado):
        subir(servicio)

    assert list(carpeta.iterdir()) == []


def test_eliminar_archivo_si_falla_postgresql(entorno):
    servicio, repositorio, _, carpeta = entorno
    repositorio.actualizar_imagen_producto.side_effect = (
        RuntimeError("Fallo SQL simulado")
    )

    with pytest.raises(RuntimeError, match="Fallo SQL"):
        subir(servicio)

    assert list(carpeta.iterdir()) == []


def test_imagen_invalida_no_genera_archivos(entorno):
    servicio, repositorio, _, carpeta = entorno

    with pytest.raises(ImagenNoAdmitida):
        servicio.subir_imagen_producto(
            id_usuario=ACTOR,
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
            contenido=b"archivo-invalido",
            tipo_declarado="image/png",
        )

    assert list(carpeta.iterdir()) == []
    repositorio.actualizar_imagen_producto.assert_not_called()


def test_no_eliminar_imagen_anterior_si_falla(entorno):
    servicio, repositorio, _, carpeta = entorno

    anterior = carpeta / ("a" * 32 + ".webp")
    anterior.write_bytes(b"imagen-anterior")

    repositorio.actualizar_imagen_producto.return_value = False

    with pytest.raises(ProductoNoEncontrado):
        subir(servicio)

    assert anterior.read_bytes() == b"imagen-anterior"
    assert list(carpeta.iterdir()) == [anterior]


@pytest.fixture
def repositorio_sql(monkeypatch):
    repositorio = RepositorioAdministracionPostgres(
        "postgresql://prueba.invalid/base",
        id_usuario=ACTOR,
    )

    conexion = MagicMock()
    cursor = MagicMock()

    conexion.__enter__.return_value = conexion
    conexion.cursor.return_value.__enter__.return_value = cursor

    monkeypatch.setattr(
        repositorio,
        "_conectar",
        lambda: conexion,
    )

    verificar = Mock()
    monkeypatch.setattr(
        repositorio,
        "_verificar_permiso",
        verificar,
    )

    return repositorio, cursor, verificar


def test_sql_actualiza_solo_imagen_y_respeta_menu(repositorio_sql):
    repositorio, cursor, verificar = repositorio_sql
    cursor.fetchone.return_value = {"id_producto": PRODUCTO}

    resultado = repositorio.actualizar_imagen_producto(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        imagen_url="/media/productos/" + "b" * 32 + ".webp",
    )

    assert resultado is True
    verificar.assert_called_once_with(
        cursor, ESTABLECIMIENTO
    )

    consulta, parametros = cursor.execute.call_args.args

    assert "SET imagen_url = %s" in consulta
    assert "EXISTS" in consulta
    assert "NOT EXISTS" in consulta
    assert "FROM menu" in consulta

    assert parametros[1:] == (
        PRODUCTO,
        ESTABLECIMIENTO,
        ESTABLECIMIENTO,
    )


def test_sql_producto_no_editable(repositorio_sql):
    repositorio, cursor, _ = repositorio_sql
    cursor.fetchone.return_value = None

    resultado = repositorio.actualizar_imagen_producto(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        imagen_url="/media/productos/" + "c" * 32 + ".webp",
    )

    assert resultado is False


def test_sql_verifica_permiso_antes_de_modificar(
    repositorio_sql,
):
    repositorio, cursor, verificar = repositorio_sql

    verificar.side_effect = PermisoDenegado(
        "No autorizado"
    )

    with pytest.raises(PermisoDenegado):
        repositorio.actualizar_imagen_producto(
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
            imagen_url="/media/productos/" + "d" * 32 + ".webp",
        )

    cursor.execute.assert_not_called()
