
import pytest

from cafeterias_api.domain.usuarios import (
    AdministradorGeneral,
    Consumidor,
    GestorEstablecimiento,
    Usuario,
)


def test_consumidor_no_puede_gestionar() -> None:
    consumidor = Consumidor(
        id_usuario=1,
        nombre="Ana",
        correo="ana@example.com",
    )

    assert consumidor.puede_gestionar(10) is False


def test_gestor_solo_gestiona_su_establecimiento() -> None:
    gestor = GestorEstablecimiento(
        id_usuario=2,
        nombre="Luis",
        correo="luis@example.com",
        id_establecimiento_asignado=10,
    )

    assert gestor.puede_gestionar(10) is True
    assert gestor.puede_gestionar(20) is False


def test_administrador_tiene_permiso_global() -> None:
    administrador = AdministradorGeneral(
        id_usuario=3,
        nombre="Maria",
        correo="maria@example.com",
    )

    assert administrador.puede_gestionar(10) is True
    assert administrador.puede_gestionar(20) is True


def test_polimorfismo_de_usuarios() -> None:
    usuarios: list[Usuario] = [
        Consumidor(
            id_usuario=1,
            nombre="Ana",
            correo="ana@example.com",
        ),
        GestorEstablecimiento(
            id_usuario=2,
            nombre="Luis",
            correo="luis@example.com",
            id_establecimiento_asignado=10,
        ),
        AdministradorGeneral(
            id_usuario=3,
            nombre="Maria",
            correo="maria@example.com",
        ),
    ]

    resultados = [
        usuario.puede_gestionar(10)
        for usuario in usuarios
    ]

    assert resultados == [False, True, True]


def test_usuario_base_es_abstracta() -> None:
    with pytest.raises(TypeError):
        Usuario(
            id_usuario=4,
            nombre="Prueba",
            correo="prueba@example.com",
        )
