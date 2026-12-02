
"""Pruebas del limite de intentos de autenticacion SEG-14."""

import json
import logging
from concurrent.futures import ThreadPoolExecutor
from unittest.mock import Mock
from uuid import UUID

import pytest
from fastapi.testclient import TestClient

from cafeterias_api.dependencies import (
    crear_servicio_autenticacion,
)
from cafeterias_api.main import app
from cafeterias_api.security import limite_autenticacion
from cafeterias_api.security.limite_autenticacion import (
    LimitadorAutenticacion,
)
from cafeterias_api.services.autenticacion import (
    ServicioAutenticacion,
    hash_contrasenas,
)

CORREO = "limite.seg14@example.invalid"
CONTRASENA = "ContrasenaSinteticaSEG14!"
CLAVE = "clave-sintetica-limite-autenticacion-seg14-2026"

USUARIO = UUID(
    "30000000-0000-4000-8000-000000000145"
)

HASH_DEMO = hash_contrasenas.hash(CONTRASENA)

RUTA_LOGIN = "/api/v1/auth/login"


class RelojPrueba:
    """Simular el transcurso del tiempo sin utilizar sleep."""

    def __init__(self) -> None:
        self.instante = 1000.0

    def __call__(self) -> float:
        return self.instante

    def avanzar(self, segundos: float) -> None:
        self.instante += segundos


@pytest.fixture
def reloj():
    return RelojPrueba()


@pytest.fixture
def limitador(reloj):
    return LimitadorAutenticacion(
        max_intentos=5,
        ventana_segundos=60,
        reloj=reloj,
    )


@pytest.fixture
def entorno(monkeypatch, limitador):
    monkeypatch.setenv(
        "CAFETERIAS_JWT_SECRET",
        CLAVE,
    )

    monkeypatch.setattr(
        limite_autenticacion,
        "limitador_login",
        limitador,
    )

    repositorio = Mock()

    repositorio.buscar_por_correo.return_value = (
        USUARIO,
        HASH_DEMO,
    )

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_autenticacion,
        lambda: ServicioAutenticacion(repositorio),
    )

    with TestClient(app) as cliente:
        yield cliente, repositorio


def datos_login(
    contrasena=CONTRASENA,
    correo=CORREO,
):
    return {
        "correo": correo,
        "contrasena": contrasena,
    }


def test_permitir_cinco_intentos(limitador):
    for _ in range(5):
        assert limitador.registrar_intento(
            "192.0.2.10"
        ) == 0


def test_rechazar_sexto_intento(limitador):
    for _ in range(5):
        limitador.registrar_intento("192.0.2.10")

    assert limitador.registrar_intento(
        "192.0.2.10"
    ) == 60


def test_recuperar_acceso_al_expirar_ventana(
    limitador,
    reloj,
):
    for _ in range(5):
        limitador.registrar_intento("192.0.2.10")

    reloj.avanzar(60)

    assert limitador.registrar_intento(
        "192.0.2.10"
    ) == 0


def test_calcular_tiempo_restante(
    limitador,
    reloj,
):
    for _ in range(5):
        limitador.registrar_intento("192.0.2.10")

    reloj.avanzar(20)

    assert limitador.registrar_intento(
        "192.0.2.10"
    ) == 40


def test_clientes_independientes(limitador):
    for _ in range(5):
        limitador.registrar_intento("192.0.2.10")

    assert limitador.registrar_intento(
        "192.0.2.10"
    ) == 60

    assert limitador.registrar_intento(
        "192.0.2.11"
    ) == 0


def test_intentos_denegados_no_extienden_ventana(
    limitador,
    reloj,
):
    for _ in range(5):
        limitador.registrar_intento("192.0.2.10")

    reloj.avanzar(30)

    assert limitador.registrar_intento(
        "192.0.2.10"
    ) == 30

    reloj.avanzar(30)

    assert limitador.registrar_intento(
        "192.0.2.10"
    ) == 0


def test_limite_de_clientes_en_memoria(reloj):
    limitador = LimitadorAutenticacion(
        max_clientes=2,
        reloj=reloj,
    )

    assert limitador.registrar_intento(
        "192.0.2.10"
    ) == 0

    assert limitador.registrar_intento(
        "192.0.2.11"
    ) == 0

    assert limitador.registrar_intento(
        "192.0.2.12"
    ) == 60

    reloj.avanzar(60)

    assert limitador.registrar_intento(
        "192.0.2.12"
    ) == 0


def test_concurrencia_respeta_limite(limitador):
    def intentar(_):
        return limitador.registrar_intento(
            "192.0.2.10"
        )

    with ThreadPoolExecutor(max_workers=10) as executor:
        resultados = list(
            executor.map(intentar, range(20))
        )

    assert resultados.count(0) == 5
    assert resultados.count(60) == 15


@pytest.mark.parametrize(
    "configuracion",
    [
        {"max_intentos": 0},
        {"ventana_segundos": 0},
        {"max_clientes": 0},
    ],
)
def test_rechazar_configuracion_invalida(
    configuracion,
):
    with pytest.raises(ValueError):
        LimitadorAutenticacion(**configuracion)


def test_http_429_tras_intentos_fallidos(entorno):
    cliente, repositorio = entorno

    for _ in range(5):
        respuesta = cliente.post(
            RUTA_LOGIN,
            json=datos_login("IncorrectaDEMO"),
        )

        assert respuesta.status_code == 401

    respuesta = cliente.post(
        RUTA_LOGIN,
        json=datos_login(),
    )

    assert respuesta.status_code == 429
    assert respuesta.headers["retry-after"] == "60"
    assert respuesta.headers["cache-control"] == "no-store"

    assert "access_token" not in respuesta.json()

    # El sexto intento no consulta las credenciales.
    assert repositorio.buscar_por_correo.call_count == 5


def test_http_recuperacion_despues_de_ventana(
    entorno,
    reloj,
):
    cliente, repositorio = entorno

    for _ in range(5):
        respuesta = cliente.post(
            RUTA_LOGIN,
            json=datos_login("IncorrectaDEMO"),
        )

        assert respuesta.status_code == 401

    rechazada = cliente.post(
        RUTA_LOGIN,
        json=datos_login(),
    )

    assert rechazada.status_code == 429

    reloj.avanzar(60)

    permitida = cliente.post(
        RUTA_LOGIN,
        json=datos_login(),
    )

    assert permitida.status_code == 200
    assert "access_token" in permitida.json()

    assert repositorio.buscar_por_correo.call_count == 6


def test_cuenta_intentos_exitosos(entorno):
    cliente, repositorio = entorno

    for _ in range(5):
        respuesta = cliente.post(
            RUTA_LOGIN,
            json=datos_login(),
        )

        assert respuesta.status_code == 200

    respuesta = cliente.post(
        RUTA_LOGIN,
        json=datos_login(),
    )

    assert respuesta.status_code == 429
    assert repositorio.buscar_por_correo.call_count == 5


def test_cambiar_correo_no_reinicia_limite(entorno):
    cliente, repositorio = entorno

    repositorio.buscar_por_correo.return_value = None

    for numero in range(5):
        respuesta = cliente.post(
            RUTA_LOGIN,
            json=datos_login(
                correo=f"usuario{numero}@example.invalid"
            ),
        )

        assert respuesta.status_code == 401

    respuesta = cliente.post(
        RUTA_LOGIN,
        json=datos_login(
            correo="otra.cuenta@example.invalid"
        ),
    )

    assert respuesta.status_code == 429
    assert repositorio.buscar_por_correo.call_count == 5


def test_cabecera_arbitraria_no_reinicia_limite(
    entorno,
):
    cliente, repositorio = entorno

    for numero in range(5):
        respuesta = cliente.post(
            RUTA_LOGIN,
            json=datos_login("IncorrectaDEMO"),
            headers={
                "X-Forwarded-For": f"192.0.2.{numero + 10}"
            },
        )

        assert respuesta.status_code == 401

    respuesta = cliente.post(
        RUTA_LOGIN,
        json=datos_login(),
        headers={
            "X-Forwarded-For": "192.0.2.99"
        },
    )

    assert respuesta.status_code == 429
    assert repositorio.buscar_por_correo.call_count == 5


def test_auditar_limite_sin_datos_sensibles(
    entorno,
    monkeypatch,
    caplog,
):
    cliente, _ = entorno

    logger = logging.getLogger(
        "cafeterias_api.seguridad"
    )

    # Capturar directamente los eventos del logger,
    # evitando la propagacion y captura duplicada.
    monkeypatch.setattr(
        logger,
        "propagate",
        False,
    )

    monkeypatch.setattr(
        logger,
        "handlers",
        [caplog.handler],
    )

    caplog.set_level(
        logging.INFO,
        logger=logger.name,
    )

    for _ in range(5):
        respuesta = cliente.post(
            RUTA_LOGIN,
            json=datos_login("IncorrectaDEMO"),
        )

        assert respuesta.status_code == 401

    caplog.clear()

    respuesta = cliente.post(
        RUTA_LOGIN,
        json=datos_login(),
    )

    assert respuesta.status_code == 429

    registros = [
        json.loads(registro.getMessage())
        for registro in caplog.records
        if registro.name == logger.name
    ]

    assert len(registros) == 1

    evento = registros[0]

    assert evento["evento"] == "limite_login_excedido"
    assert evento["resultado"] == "denegado"
    assert evento["operacion"] == "login"
    assert evento["codigo_http"] == 429

    assert set(evento) == {
        "fecha_utc",
        "evento",
        "resultado",
        "operacion",
        "codigo_http",
    }

    mensaje = json.dumps(evento)

    assert CORREO not in mensaje
    assert CONTRASENA not in mensaje
    assert CLAVE not in mensaje
    assert HASH_DEMO not in mensaje
    assert "testclient" not in mensaje


def test_expiracion_parcial_de_ventana(
    limitador,
    reloj,
):
    cliente = "192.0.2.10"

    # Primer intento en el segundo inicial.
    assert limitador.registrar_intento(
        cliente
    ) == 0

    reloj.avanzar(30)

    # Cuatro intentos 30 segundos despues.
    for _ in range(4):
        assert limitador.registrar_intento(
            cliente
        ) == 0

    # Ya se alcanzaron cinco intentos.
    assert limitador.registrar_intento(
        cliente
    ) == 30

    reloj.avanzar(30)

    # Expira el primer intento, pero los
    # cuatro restantes siguen vigentes.
    assert limitador.registrar_intento(
        cliente
    ) == 0

    # La ventana vuelve a tener cinco intentos.
    assert limitador.registrar_intento(
        cliente
    ) == 30
