
"""Validacion HTTP no destructiva de SEG-29 en localhost."""

import hashlib
import json
from getpass import getpass
from pathlib import Path
from time import sleep

import httpx

BASE = "http://127.0.0.1:8000/api/v1"

CORREO = "registro.demo.116@example.invalid"

BACKEND = Path(__file__).resolve().parents[1]

DIRECTORIO = BACKEND / "generated" / "seg29"


def solicitar_login(cliente, datos):
    """Respetar el limitador temporal de SEG-14."""

    for intento in range(3):
        respuesta = cliente.post(
            f"{BASE}/auth/login",
            json=datos,
        )

        if respuesta.status_code != 429:
            return respuesta

        if intento < 2:
            espera = int(
                respuesta.headers.get("Retry-After", "60")
            ) + 1

            print(
                f"Limite SEG-14: esperando {espera} segundos."
            )

            sleep(espera)

    return respuesta


def obtener_catalogo(cliente):
    """Recuperar el catalogo sin realizar escrituras."""

    respuesta = cliente.get(
        f"{BASE}/productos"
    )

    if respuesta.status_code != 200:
        raise RuntimeError(
            f"Catalogo no disponible: HTTP {respuesta.status_code}"
        )

    productos = respuesta.json()

    if not isinstance(productos, list) or not productos:
        raise RuntimeError(
            "Se requiere un catalogo sintetico no vacio"
        )

    return productos


def huella_catalogo(productos):
    """Calcular una huella independiente del orden de las filas."""

    filas = sorted(
        json.dumps(
            producto,
            sort_keys=True,
            ensure_ascii=False,
        )
        for producto in productos
    )

    contenido = "\n".join(filas)

    return hashlib.sha256(
        contenido.encode("utf-8")
    ).hexdigest()


def main():
    DIRECTORIO.mkdir(
        parents=True,
        exist_ok=True,
    )

    resultados = []

    def registrar(caso, esperado, obtenido, correcto):
        resultados.append(
            {
                "caso": caso,
                "esperado": esperado,
                "obtenido": obtenido,
                "aprobado": correcto,
            }
        )

        estado = "PASS" if correcto else "FAIL"

        print(
            f"[{estado}] {caso}: "
            f"esperado={esperado} obtenido={obtenido}"
        )

    with httpx.Client(
        timeout=15,
        trust_env=False,
    ) as cliente:

        print("\n=== CATALOGO INICIAL ===")

        catalogo_inicial = obtener_catalogo(cliente)

        if not any(
            str(producto.get("id_producto", "")).count("-") == 4
            for producto in catalogo_inicial
        ):
            raise RuntimeError(
                "Verificar que el catalogo utilice PostgreSQL"
            )

        hash_inicial = huella_catalogo(catalogo_inicial)

        print("Productos iniciales:", len(catalogo_inicial))
        print("SHA-256 inicial:", hash_inicial)

        print("\n=== CONTROL POSITIVO DE AUTENTICACION ===")

        contrasena = getpass(
            f"Contrasena de {CORREO}: "
        )

        respuesta = solicitar_login(
            cliente,
            {
                "correo": CORREO,
                "contrasena": contrasena,
            },
        )

        correcto = (
            respuesta.status_code == 200
            and bool(respuesta.json().get("access_token"))
        )

        registrar(
            "login_valido",
            200,
            respuesta.status_code,
            correcto,
        )

        if not correcto:
            raise RuntimeError(
                "El control positivo de login no fue satisfactorio"
            )

        print("\n=== PRUEBAS NEGATIVAS SQL ===")

        casos_sql = [
            (
                "correo_con_expresion_sql",
                {
                    "correo": CORREO + "' OR '1'='1",
                    "contrasena": "ClaveSinteticaIncorrecta",
                },
            ),
            (
                "contrasena_con_expresion_sql",
                {
                    "correo": CORREO,
                    "contrasena": "' OR '1'='1",
                },
            ),
        ]

        for nombre, datos in casos_sql:
            respuesta = solicitar_login(
                cliente,
                datos,
            )

            correcto = (
                respuesta.status_code == 401
                and respuesta.json().get("detail")
                == "Credenciales incorrectas"
                and "access_token" not in respuesta.json()
            )

            registrar(
                nombre,
                401,
                respuesta.status_code,
                correcto,
            )

        print("\n=== VALIDACION DE ESTRUCTURAS NOSQL EN API ===")

        casos_nosql = [
            (
                "objeto_en_correo",
                {
                    "correo": {"$ne": None},
                    "contrasena": "ClaveSinteticaIncorrecta",
                },
            ),
            (
                "objeto_en_contrasena",
                {
                    "correo": CORREO,
                    "contrasena": {"$ne": None},
                },
            ),
            (
                "campo_adicional_no_permitido",
                {
                    "correo": CORREO,
                    "contrasena": "ClaveSinteticaIncorrecta",
                    "$where": "true",
                },
            ),
        ]

        for nombre, datos in casos_nosql:
            respuesta = solicitar_login(
                cliente,
                datos,
            )

            correcto = (
                respuesta.status_code == 422
                and "access_token" not in respuesta.json()
                and all(
                    "input" not in error
                    and "ctx" not in error
                    for error in respuesta.json().get(
                        "detail", []
                    )
                )
            )

            registrar(
                nombre,
                422,
                respuesta.status_code,
                correcto,
            )

        print("\n=== IDENTIFICADORES INVALIDOS ===")

        casos_catalogo = [
            (
                "expresion_sql_en_campus",
                {"id_campus": "1 OR 1=1"},
            ),
            (
                "establecimiento_invalido",
                {"id_establecimiento": "UUID-invalido'"},
            ),
            (
                "comilla_en_campus",
                {"id_campus": "1'"},
            ),
        ]

        for nombre, parametros in casos_catalogo:
            respuesta = cliente.get(
                f"{BASE}/productos",
                params=parametros,
            )

            registrar(
                nombre,
                422,
                respuesta.status_code,
                respuesta.status_code == 422,
            )

        print("\n=== INTEGRIDAD DEL CATALOGO ===")

        catalogo_final = obtener_catalogo(cliente)

        hash_final = huella_catalogo(catalogo_final)

        print("Productos finales:", len(catalogo_final))
        print("SHA-256 final:", hash_final)

        registrar(
            "catalogo_sin_modificaciones",
            "identico",
            "identico" if hash_final == hash_inicial else "diferente",
            hash_final == hash_inicial,
        )

    aprobadas = sum(
        registro["aprobado"]
        for registro in resultados
    )

    reporte = {
        "entorno": "FastAPI y PostgreSQL local",
        "productos_iniciales": len(catalogo_inicial),
        "productos_finales": len(catalogo_final),
        "sha256_inicial": hash_inicial,
        "sha256_final": hash_final,
        "total": len(resultados),
        "aprobadas": aprobadas,
        "fallidas": len(resultados) - aprobadas,
        "resultados": resultados,
    }

    destino = DIRECTORIO / "resultados_seg29.json"

    destino.write_text(
        json.dumps(
            reporte,
            indent=2,
            ensure_ascii=False,
        ),
        encoding="utf-8",
    )

    print("\n=== RESULTADOS SEG-29 ===")
    print("Total:", len(resultados))
    print("Aprobadas:", aprobadas)
    print("Fallidas:", len(resultados) - aprobadas)
    print("Reporte:", destino)

    return 0 if aprobadas == len(resultados) else 1


if __name__ == "__main__":
    raise SystemExit(main())
