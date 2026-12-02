
"""Validacion HTTP real de autorizacion cruzada SEG-15."""

import json
from getpass import getpass
from pathlib import Path
from time import sleep
from uuid import UUID

import httpx

BASE = "http://127.0.0.1:8000/api/v1"

ESTABLECIMIENTO_A = "20000000-0000-4000-8000-000000000101"
ESTABLECIMIENTO_B = "20000000-0000-4000-8000-000000000152"

PRODUCTO_A = "50000000-0000-4000-8000-000000000151"
PRODUCTO_B = "50000000-0000-4000-8000-000000000152"
COMPARTIDO = "50000000-0000-4000-8000-000000000153"

CUENTAS = {
    "A": "gestor.demo@example.invalid",
    "B": "otro.gestor.demo@example.invalid",
    "GENERAL": "registro.demo.116@example.invalid",
    "ADMIN": "val@example.invalid",
}

BACKEND = Path(__file__).resolve().parents[1]
CARPETA = BACKEND / "generated" / "seg15"


def iniciar_sesion(cliente, correo):
    """Autenticar respetando el limite temporal de SEG-14."""

    contrasena = getpass(
        f"Contrasena de {correo}: "
    )

    for intento in range(3):
        respuesta = cliente.post(
            f"{BASE}/auth/login",
            json={
                "correo": correo,
                "contrasena": contrasena,
            },
        )

        if respuesta.status_code == 200:
            return {
                "Authorization": (
                    "Bearer "
                    + respuesta.json()["access_token"]
                )
            }

        if respuesta.status_code == 429 and intento < 2:
            espera = int(
                respuesta.headers.get(
                    "Retry-After",
                    "60",
                )
            ) + 1

            print(
                f"Limite temporal SEG-14 alcanzado. "
                f"Esperando {espera} segundos..."
            )

            sleep(espera)

            print("Reanudando autenticacion...")

            continue

        if respuesta.status_code == 401:
            raise RuntimeError(
                f"Credenciales rechazadas para {correo}: "
                "HTTP 401"
            )

        raise RuntimeError(
            f"Login no satisfactorio para {correo}: "
            f"HTTP {respuesta.status_code}"
        )


def ejecutar_pruebas():
    categoria = str(
        UUID(input("UUID de categoria: ").strip())
    )

    CARPETA.mkdir(
        parents=True,
        exist_ok=True,
    )

    imagen = (
        CARPETA / "producto_demo.png"
    ).read_bytes()

    resultados = []
    creados = []

    with httpx.Client(timeout=15) as cliente:
        sesiones = {}
        perfiles = {}

        print("\n=== AUTENTICACION ===")

        for actor, correo in CUENTAS.items():
            sesiones[actor] = iniciar_sesion(
                cliente,
                correo,
            )

            respuesta = cliente.get(
                f"{BASE}/auth/me",
                headers=sesiones[actor],
            )

            if respuesta.status_code != 200:
                raise RuntimeError(
                    f"Perfil {actor}: HTTP {respuesta.status_code}"
                )

            perfiles[actor] = respuesta.json()

            print(
                actor,
                "HTTP 200",
                perfiles[actor]["roles"],
                perfiles[actor]["establecimientos"],
            )

        if (
            "ADMIN_ESTABLECIMIENTO"
            not in perfiles["A"]["roles"]
            or set(perfiles["A"]["establecimientos"])
            != {ESTABLECIMIENTO_A}
        ):
            raise RuntimeError(
                "Asignaciones incorrectas del responsable A"
            )

        if (
            "ADMIN_ESTABLECIMIENTO"
            not in perfiles["B"]["roles"]
            or set(perfiles["B"]["establecimientos"])
            != {ESTABLECIMIENTO_B}
        ):
            raise RuntimeError(
                "Asignaciones incorrectas del responsable B"
            )

        if set(perfiles["GENERAL"]["roles"]) != {
            "USUARIO_GENERAL"
        }:
            raise RuntimeError(
                "La cuenta general tiene roles inesperados"
            )

        if (
            "ADMIN_GENERAL"
            not in perfiles["ADMIN"]["roles"]
        ):
            raise RuntimeError(
                "La cuenta administrativa no es valida"
            )

        sesiones["SIN_JWT"] = {}

        sesiones["JWT_INVALIDO"] = {
            "Authorization": "Bearer token-invalido"
        }

        def probar(
            nombre,
            actor,
            operacion,
            establecimiento,
            producto,
            esperado,
            precio=5200,
        ):
            ruta = (
                f"{BASE}/admin/establecimientos/"
                f"{establecimiento}/productos/{producto}"
            )

            headers = sesiones[actor]

            datos_producto = {
                "id_categoria": categoria,
                "nombre": "SEG15 DEMO - Editado",
                "descripcion": "Validacion de autorizacion",
                "ingredientes": ["Pan", "Queso"],
                "alergenos": "Leche",
                "imagen_url": None,
            }

            if operacion == "crear":
                respuesta = cliente.post(
                    f"{BASE}/admin/productos",
                    headers=headers,
                    json={
                        **datos_producto,
                        "nombre": (
                            f"SEG15 DEMO - Creado {actor}"
                        ),
                        "id_establecimiento": establecimiento,
                        "precio_centavos": precio,
                        "disponible": True,
                    },
                )

                if respuesta.status_code == 201:
                    creados.append(
                        respuesta.json()["id_producto"]
                    )

            elif operacion == "editar":
                respuesta = cliente.put(
                    ruta,
                    headers=headers,
                    json=datos_producto,
                )

            elif operacion == "menu":
                respuesta = cliente.patch(
                    f"{ruta}/menu",
                    headers=headers,
                    json={
                        "precio_centavos": precio,
                        "disponible": False,
                    },
                )

            elif operacion == "imagen":
                respuesta = cliente.post(
                    f"{ruta}/imagen",
                    headers=headers,
                    files={
                        "imagen": (
                            "producto_demo.png",
                            imagen,
                            "image/png",
                        )
                    },
                )

            else:
                raise ValueError(
                    "Operacion desconocida"
                )

            correcto = (
                respuesta.status_code == esperado
            )

            registro = {
                "caso": nombre,
                "actor": actor,
                "operacion": operacion,
                "establecimiento": establecimiento,
                "producto": producto,
                "esperado": esperado,
                "obtenido": respuesta.status_code,
                "aprobado": correcto,
            }

            resultados.append(registro)

            estado = "PASS" if correcto else "FAIL"

            print(
                f"[{estado}] {nombre}: "
                f"esperado={esperado} "
                f"obtenido={respuesta.status_code}"
            )

        operaciones = {
            "crear": 201,
            "editar": 204,
            "menu": 204,
            "imagen": 200,
        }

        print("\n=== OPERACIONES PROPIAS ===")

        for actor, establecimiento, producto in [
            (
                "A",
                ESTABLECIMIENTO_A,
                PRODUCTO_A,
            ),
            (
                "B",
                ESTABLECIMIENTO_B,
                PRODUCTO_B,
            ),
        ]:
            for operacion, esperado in operaciones.items():
                probar(
                    f"{actor}-propio-{operacion}",
                    actor,
                    operacion,
                    establecimiento,
                    producto,
                    esperado,
                )

        print("\n=== AUTORIZACION CRUZADA ===")

        for actor, establecimiento, producto in [
            (
                "A",
                ESTABLECIMIENTO_B,
                PRODUCTO_B,
            ),
            (
                "B",
                ESTABLECIMIENTO_A,
                PRODUCTO_A,
            ),
            (
                "GENERAL",
                ESTABLECIMIENTO_A,
                PRODUCTO_A,
            ),
            (
                "GENERAL",
                ESTABLECIMIENTO_B,
                PRODUCTO_B,
            ),
        ]:
            for operacion in operaciones:
                probar(
                    f"{actor}-denegado-{operacion}-{establecimiento[-3:]}",
                    actor,
                    operacion,
                    establecimiento,
                    producto,
                    403,
                    precio=9900,
                )

        print("\n=== PRODUCTO AJENO CON ESTABLECIMIENTO PROPIO ===")

        for actor, establecimiento, producto in [
            (
                "A",
                ESTABLECIMIENTO_A,
                PRODUCTO_B,
            ),
            (
                "B",
                ESTABLECIMIENTO_B,
                PRODUCTO_A,
            ),
        ]:
            for operacion in [
                "editar",
                "menu",
                "imagen",
            ]:
                probar(
                    f"{actor}-producto-ajeno-{operacion}",
                    actor,
                    operacion,
                    establecimiento,
                    producto,
                    404,
                    precio=9900,
                )

        print("\n=== PROTECCION DE PRODUCTO COMPARTIDO ===")

        for actor, establecimiento in [
            ("A", ESTABLECIMIENTO_A),
            ("B", ESTABLECIMIENTO_B),
        ]:
            for operacion in ["editar", "imagen"]:
                probar(
                    f"{actor}-compartido-{operacion}",
                    actor,
                    operacion,
                    establecimiento,
                    COMPARTIDO,
                    404,
                )

        probar(
            "A-menu-compartido-propio",
            "A",
            "menu",
            ESTABLECIMIENTO_A,
            COMPARTIDO,
            204,
            precio=2700,
        )

        probar(
            "B-menu-compartido-propio",
            "B",
            "menu",
            ESTABLECIMIENTO_B,
            COMPARTIDO,
            204,
            precio=3200,
        )

        print("\n=== ADMINISTRADOR GENERAL ===")

        for establecimiento, producto in [
            (
                ESTABLECIMIENTO_A,
                PRODUCTO_A,
            ),
            (
                ESTABLECIMIENTO_B,
                PRODUCTO_B,
            ),
        ]:
            for operacion, esperado in operaciones.items():
                probar(
                    f"ADMIN-{establecimiento[-3:]}-{operacion}",
                    "ADMIN",
                    operacion,
                    establecimiento,
                    producto,
                    esperado,
                    precio=5500,
                )

        print("\n=== AUTENTICACION AUSENTE O INVALIDA ===")

        for actor in [
            "SIN_JWT",
            "JWT_INVALIDO",
        ]:
            for operacion in operaciones:
                probar(
                    f"{actor}-{operacion}",
                    actor,
                    operacion,
                    ESTABLECIMIENTO_A,
                    PRODUCTO_A,
                    401,
                )

        print("\n=== REVOCACION CON JWT VIGENTE ===")

        id_responsable = perfiles["B"]["id_usuario"]

        ruta_asignacion = (
            f"{BASE}/admin/establecimientos/"
            f"{ESTABLECIMIENTO_B}/administradores"
        )

        revocacion = cliente.delete(
            f"{ruta_asignacion}/{id_responsable}",
            headers=sesiones["ADMIN"],
        )

        print(
            "Revocacion:",
            revocacion.status_code,
        )

        if revocacion.status_code != 204:
            raise RuntimeError(
                "No se pudo revocar la asignacion"
            )

        try:
            # No se vuelve a iniciar sesion.
            # Se reutiliza exactamente el JWT anterior.
            perfil = cliente.get(
                f"{BASE}/auth/me",
                headers=sesiones["B"],
            )

            print(
                "Perfil con JWT anterior:",
                perfil.status_code,
            )

            assert perfil.status_code == 200

            assert (
                "ADMIN_ESTABLECIMIENTO"
                not in perfil.json()["roles"]
            )

            for operacion in operaciones:
                probar(
                    f"B-revocado-{operacion}",
                    "B",
                    operacion,
                    ESTABLECIMIENTO_B,
                    PRODUCTO_B,
                    403,
                    precio=9900,
                )

        finally:
            restauracion = cliente.post(
                ruta_asignacion,
                headers=sesiones["ADMIN"],
                json={
                    "id_usuario": id_responsable
                },
            )

            print(
                "Restauracion de asignacion:",
                restauracion.status_code,
            )

            if restauracion.status_code != 201:
                raise RuntimeError(
                    "Revisar restauracion de responsable B"
                )

        probar(
            "B-permiso-restaurado",
            "B",
            "menu",
            ESTABLECIMIENTO_B,
            PRODUCTO_B,
            204,
            precio=5600,
        )

    aprobadas = sum(
        registro["aprobado"]
        for registro in resultados
    )

    reporte = {
        "total": len(resultados),
        "aprobadas": aprobadas,
        "fallidas": len(resultados) - aprobadas,
        "productos_creados": creados,
        "resultados": resultados,
    }

    destino = CARPETA / "resultados_seg15.json"

    destino.write_text(
        json.dumps(
            reporte,
            indent=2,
            ensure_ascii=False,
        ),
        encoding="utf-8",
    )

    print("\n=== RESULTADO FINAL SEG-15 ===")

    print("Total:", len(resultados))
    print("Aprobadas:", aprobadas)
    print("Fallidas:", len(resultados) - aprobadas)
    print("Reporte:", destino)

    return 0 if aprobadas == len(resultados) else 1


if __name__ == "__main__":
    raise SystemExit(ejecutar_pruebas())
