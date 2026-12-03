
"""Pruebas de cifrado autenticado y firmas digitales."""

import pytest
from cryptography.exceptions import InvalidTag

from scripts.demostrar_criptografia import (
    LONGITUD_NONCE,
    VERSION,
    alterar_byte,
    cifrar_dato,
    descifrar_dato,
    firmar_dato,
    generar_clave_simetrica,
    generar_par_llaves,
    verificar_firma,
)

CONTENIDO = (
    b'{"evento":"login_exitoso",'
    b'"usuario":"DEMO",'
    b'"codigo_http":200}'
)


@pytest.fixture
def clave():
    return generar_clave_simetrica()


@pytest.fixture
def llaves():
    return generar_par_llaves()


# =====================================================
# SEG-20: cifrado simetrico
# =====================================================


def test_clave_aes_256(clave):
    assert len(clave) == 32


def test_cifrar_y_descifrar(clave):
    cifrado = cifrar_dato(
        CONTENIDO,
        clave,
    )

    assert cifrado != CONTENIDO

    assert CONTENIDO not in cifrado

    assert descifrar_dato(
        cifrado,
        clave,
    ) == CONTENIDO


def test_nonces_independientes(clave):
    primero = cifrar_dato(
        CONTENIDO,
        clave,
    )

    segundo = cifrar_dato(
        CONTENIDO,
        clave,
    )

    inicio = len(VERSION)
    fin = inicio + LONGITUD_NONCE

    assert primero[inicio:fin] != segundo[inicio:fin]

    assert primero != segundo

    assert descifrar_dato(
        primero,
        clave,
    ) == CONTENIDO

    assert descifrar_dato(
        segundo,
        clave,
    ) == CONTENIDO


def test_rechazar_clave_incorrecta(clave):
    cifrado = cifrar_dato(
        CONTENIDO,
        clave,
    )

    otra_clave = generar_clave_simetrica()

    with pytest.raises(InvalidTag):
        descifrar_dato(
            cifrado,
            otra_clave,
        )


@pytest.mark.parametrize(
    "posicion",
    [
        len(VERSION),
        len(VERSION) + LONGITUD_NONCE,
        -1,
    ],
    ids=[
        "nonce-alterado",
        "contenido-alterado",
        "tag-alterado",
    ],
)
def test_rechazar_paquete_alterado(
    clave,
    posicion,
):
    cifrado = cifrar_dato(
        CONTENIDO,
        clave,
    )

    alterado = alterar_byte(
        cifrado,
        posicion,
    )

    with pytest.raises(InvalidTag):
        descifrar_dato(
            alterado,
            clave,
        )


def test_rechazar_paquete_truncado(clave):
    with pytest.raises(ValueError):
        descifrar_dato(
            VERSION,
            clave,
        )


def test_rechazar_version_invalida(clave):
    cifrado = cifrar_dato(
        CONTENIDO,
        clave,
    )

    alterado = alterar_byte(
        cifrado,
        0,
    )

    with pytest.raises(ValueError):
        descifrar_dato(
            alterado,
            clave,
        )


@pytest.mark.parametrize(
    "longitud",
    [0, 16, 24, 31, 33],
)
def test_rechazar_longitud_clave_incorrecta(longitud):
    clave_invalida = bytes(longitud)

    with pytest.raises(ValueError):
        cifrar_dato(
            CONTENIDO,
            clave_invalida,
        )


def test_descifrado_rechaza_clave_corta(clave):
    cifrado = cifrar_dato(
        CONTENIDO,
        clave,
    )

    with pytest.raises(ValueError):
        descifrar_dato(
            cifrado,
            bytes(16),
        )


# =====================================================
# SEG-21: firmas digitales
# =====================================================


def test_firma_valida(llaves):
    privada, publica = llaves

    firma = firmar_dato(
        CONTENIDO,
        privada,
    )

    assert len(firma) == 64

    assert verificar_firma(
        CONTENIDO,
        firma,
        publica,
    )


def test_rechazar_contenido_alterado(llaves):
    privada, publica = llaves

    firma = firmar_dato(
        CONTENIDO,
        privada,
    )

    assert not verificar_firma(
        alterar_byte(CONTENIDO),
        firma,
        publica,
    )


def test_rechazar_firma_alterada(llaves):
    privada, publica = llaves

    firma = firmar_dato(
        CONTENIDO,
        privada,
    )

    assert not verificar_firma(
        CONTENIDO,
        alterar_byte(firma),
        publica,
    )


def test_rechazar_llave_publica_incorrecta(llaves):
    privada, _ = llaves

    firma = firmar_dato(
        CONTENIDO,
        privada,
    )

    _, otra_publica = generar_par_llaves()

    assert not verificar_firma(
        CONTENIDO,
        firma,
        otra_publica,
    )


def test_rechazar_firma_truncada(llaves):
    privada, publica = llaves

    firma = firmar_dato(
        CONTENIDO,
        privada,
    )

    assert not verificar_firma(
        CONTENIDO,
        firma[:-1],
        publica,
    )


def test_cifrado_y_firma_integrados(
    clave,
    llaves,
):
    privada, publica = llaves

    firma = firmar_dato(
        CONTENIDO,
        privada,
    )

    cifrado = cifrar_dato(
        CONTENIDO,
        clave,
    )

    recuperado = descifrar_dato(
        cifrado,
        clave,
    )

    assert recuperado == CONTENIDO

    assert verificar_firma(
        recuperado,
        firma,
        publica,
    )
