"""Liveness y readiness sin depender de una base externa."""

from unittest.mock import MagicMock

import psycopg
from fastapi.testclient import TestClient

from cafeterias_api.main import app
from cafeterias_api.routers import health

cliente = TestClient(app)


def test_health_demo(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "demo")
    respuesta = cliente.get("/health")
    assert respuesta.status_code == 200
    assert respuesta.json() == {
        "estado": "ok", "modo": "demostracion", "persistencia": "no_requerida"
    }
    assert respuesta.headers["cache-control"] == "no-store"


def test_health_postgres_configurado(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "postgres")
    monkeypatch.setenv("DATABASE_URL", "postgresql://usuario:secreto@localhost:5432/db")
    respuesta = cliente.get("/health")
    assert respuesta.status_code == 200
    assert respuesta.json() == {
        "estado": "ok", "modo": "postgresql", "persistencia": "configurada"
    }
    assert "secreto" not in respuesta.text


def test_health_postgres_sin_url(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "postgres")
    monkeypatch.delenv("DATABASE_URL", raising=False)
    respuesta = cliente.get("/health")
    assert respuesta.status_code == 200
    assert respuesta.json()["persistencia"] == "no_configurada"


def test_health_modo_desconocido(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "invalido")
    assert cliente.get("/health").json()["modo"] == "configuracion_invalida"


def test_ready_demo_no_conecta(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "demo")

    def no_conectar(*args, **kwargs):
        raise AssertionError("No se debe consultar PostgreSQL en modo demo")

    monkeypatch.setattr(health.psycopg, "connect", no_conectar)
    respuesta = cliente.get("/ready")
    assert respuesta.status_code == 200
    assert respuesta.json()["postgresql"] == "no_requerido"
    assert respuesta.headers["cache-control"] == "no-store"


def test_ready_postgres_sin_url(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "postgres")
    monkeypatch.delenv("DATABASE_URL", raising=False)
    respuesta = cliente.get("/ready")
    assert respuesta.status_code == 503
    assert respuesta.json()["postgresql"] == "no_configurado"


def test_ready_modo_invalido(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "invalido")
    respuesta = cliente.get("/ready")
    assert respuesta.status_code == 503


def test_ready_postgres_ok(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "postgres")
    monkeypatch.setenv("DATABASE_URL", "postgresql://usuario:secreto@localhost/db")
    conexion = MagicMock()
    conexion.__enter__.return_value = conexion
    conexion.execute.return_value.fetchone.return_value = (1,)
    conectar = MagicMock(return_value=conexion)
    monkeypatch.setattr(health.psycopg, "connect", conectar)
    respuesta = cliente.get("/ready")
    assert respuesta.status_code == 200
    assert respuesta.json() == {
        "estado": "listo", "modo": "postgresql", "postgresql": "disponible"
    }
    conectar.assert_called_once_with(
        "postgresql://usuario:secreto@localhost/db", connect_timeout=3
    )
    conexion.execute.assert_called_once_with("SELECT 1")
    assert "secreto" not in respuesta.text


def test_ready_postgres_error(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "postgres")
    monkeypatch.setenv("DATABASE_URL", "postgresql://usuario:secreto@localhost/db")

    def fallar(*args, **kwargs):
        raise psycopg.OperationalError("Error con clave privada")

    monkeypatch.setattr(health.psycopg, "connect", fallar)
    respuesta = cliente.get("/ready")
    assert respuesta.status_code == 503
    assert respuesta.json()["postgresql"] == "sin_conexion"
    assert "clave privada" not in respuesta.text


def test_ready_respuesta_incorrecta(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "postgres")
    monkeypatch.setenv("DATABASE_URL", "postgresql://usuario@localhost/db")
    conexion = MagicMock()
    conexion.__enter__.return_value = conexion
    conexion.execute.return_value.fetchone.return_value = (0,)
    monkeypatch.setattr(health.psycopg, "connect", lambda *a, **kw: conexion)
    respuesta = cliente.get("/ready")
    assert respuesta.status_code == 503
    assert respuesta.json()["postgresql"] == "sin_respuesta"
