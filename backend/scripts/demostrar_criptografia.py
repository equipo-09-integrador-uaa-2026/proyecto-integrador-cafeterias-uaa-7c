
"""Demostracion de criptografia aplicada: SEG-20 y SEG-21."""

import hashlib
import json
import secrets
import subprocess
import sys
from pathlib import Path

from cryptography.exceptions import InvalidSignature, InvalidTag
from cryptography.hazmat.primitives.asymmetric.ed25519 import (
    Ed25519PrivateKey,
    Ed25519PublicKey,
)
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.serialization import (
    Encoding,
    PublicFormat,
)

BACKEND = Path(__file__).resolve().parents[1]

DIRECTORIO = BACKEND / "generated" / "criptografia"

VERSION = b"CUAA1"

AAD = b"Cafeterias UAA - Reporte de auditoria SEG-20 v1"

LONGITUD_NONCE = 12

LONGITUD_TAG = 16


def generar_clave_simetrica() -> bytes:
    """Generar una clave AES de 256 bits."""

    return AESGCM.generate_key(bit_length=256)


def cifrar_dato(
    contenido: bytes,
    clave: bytes,
) -> bytes:
    """Cifrar y autenticar un contenido mediante AES-GCM."""

    if len(clave) != 32:
        raise ValueError("Se requiere una clave AES de 256 bits")

    nonce = secrets.token_bytes(LONGITUD_NONCE)

    cifrado = AESGCM(clave).encrypt(
        nonce,
        contenido,
        AAD,
    )

    return VERSION + nonce + cifrado


def descifrar_dato(
    paquete: bytes,
    clave: bytes,
) -> bytes:
    """Recuperar contenido solo si la autenticacion es valida."""

    if len(clave) != 32:
        raise ValueError("Se requiere una clave AES de 256 bits")

    inicio_nonce = len(VERSION)
    fin_nonce = inicio_nonce + LONGITUD_NONCE

    longitud_minima = fin_nonce + LONGITUD_TAG

    if len(paquete) < longitud_minima:
        raise ValueError("Paquete cifrado incompleto")

    if not paquete.startswith(VERSION):
        raise ValueError("Version de paquete no reconocida")

    nonce = paquete[inicio_nonce:fin_nonce]

    cifrado = paquete[fin_nonce:]

    return AESGCM(clave).decrypt(
        nonce,
        cifrado,
        AAD,
    )


def generar_par_llaves():
    """Generar un par de llaves Ed25519 independiente."""

    privada = Ed25519PrivateKey.generate()

    publica = privada.public_key()

    return privada, publica


def firmar_dato(
    contenido: bytes,
    privada: Ed25519PrivateKey,
) -> bytes:
    """Generar una firma digital del contenido."""

    return privada.sign(contenido)


def verificar_firma(
    contenido: bytes,
    firma: bytes,
    publica: Ed25519PublicKey,
) -> bool:
    """Comprobar la firma sin utilizar la llave privada."""

    try:
        publica.verify(
            firma,
            contenido,
        )

    except InvalidSignature:
        return False

    return True


def alterar_byte(
    contenido: bytes,
    posicion: int = -1,
) -> bytes:
    """Alterar una copia exclusivamente para pruebas."""

    copia = bytearray(contenido)

    copia[posicion] ^= 1

    return bytes(copia)


def generar_reporte_sintetico() -> bytes:
    """Reutilizar la demostracion de auditoria SEG-17."""

    resultado = subprocess.run(
        [
            sys.executable,
            str(
                BACKEND
                / "scripts"
                / "demostrar_auditoria_seg17.py"
            ),
        ],
        capture_output=True,
        check=True,
    )

    eventos = [
        json.loads(linea)
        for linea in resultado.stderr.splitlines()
        if linea.strip()
    ]

    if not eventos:
        raise RuntimeError("No se generaron eventos de auditoria")

    contenido = "\n".join(
        json.dumps(
            evento,
            ensure_ascii=False,
            sort_keys=True,
        )
        for evento in eventos
    )

    print("Eventos sinteticos:", len(eventos))

    return contenido.encode("utf-8")


def rechaza_cifrado(
    paquete: bytes,
    clave: bytes,
) -> bool:
    """Verificar rechazo de un paquete con autenticacion invalida."""

    try:
        descifrar_dato(
            paquete,
            clave,
        )

    except InvalidTag:
        return True

    return False


def main() -> int:
    """Ejecutar pruebas criptograficas reproducibles."""

    DIRECTORIO.mkdir(
        parents=True,
        exist_ok=True,
    )

    print("\n=== PREPARACION ===")

    original = generar_reporte_sintetico()

    clave = generar_clave_simetrica()

    privada, publica = generar_par_llaves()

    print("Algoritmo simetrico: AES-256-GCM")
    print("Longitud de clave:", len(clave) * 8, "bits")
    print("Longitud de nonce:", LONGITUD_NONCE * 8, "bits")
    print("Algoritmo de firma: Ed25519")
    print("Claves secretas: temporales en memoria")

    print("\n=== SEG-20: CIFRADO SIMETRICO ===")

    cifrado = cifrar_dato(
        original,
        clave,
    )

    archivo_cifrado = DIRECTORIO / "reporte_auditoria.enc"

    archivo_cifrado.write_bytes(cifrado)

    paquete = archivo_cifrado.read_bytes()

    recuperado = descifrar_dato(
        paquete,
        clave,
    )

    hash_original = hashlib.sha256(original).hexdigest()

    hash_recuperado = hashlib.sha256(recuperado).hexdigest()

    print("Bytes originales:", len(original))
    print("Bytes cifrados:", len(paquete))
    print("SHA-256 original:", hash_original)
    print("SHA-256 recuperado:", hash_recuperado)

    resultados = {
        "cifrado_distinto": (
            paquete != original
        ),
        "descifrado_correcto": (
            recuperado == original
        ),
        "sha256_coincidente": (
            hash_original == hash_recuperado
        ),
        "clave_incorrecta_rechazada": rechaza_cifrado(
            paquete,
            generar_clave_simetrica(),
        ),
        "cifrado_alterado_rechazado": rechaza_cifrado(
            alterar_byte(paquete),
            clave,
        ),
    }

    segundo_cifrado = cifrar_dato(
        original,
        clave,
    )

    inicio = len(VERSION)
    fin = inicio + LONGITUD_NONCE

    resultados["nonces_independientes"] = (
        paquete[inicio:fin]
        != segundo_cifrado[inicio:fin]
    )

    print("\n=== SEG-21: FIRMA DIGITAL ===")

    firma = firmar_dato(
        original,
        privada,
    )

    archivo_firma = DIRECTORIO / "reporte_auditoria.sig"

    archivo_publica = DIRECTORIO / "publica_ed25519.bin"

    archivo_firma.write_bytes(firma)

    archivo_publica.write_bytes(
        publica.public_bytes(
            encoding=Encoding.Raw,
            format=PublicFormat.Raw,
        )
    )

    publica_recuperada = Ed25519PublicKey.from_public_bytes(
        archivo_publica.read_bytes()
    )

    firma_recuperada = archivo_firma.read_bytes()

    print("Longitud de firma:", len(firma_recuperada), "bytes")
    print("Llave publica:", len(archivo_publica.read_bytes()), "bytes")

    resultados["firma_valida"] = verificar_firma(
        recuperado,
        firma_recuperada,
        publica_recuperada,
    )

    resultados["contenido_alterado_rechazado"] = (
        not verificar_firma(
            alterar_byte(recuperado),
            firma_recuperada,
            publica_recuperada,
        )
    )

    resultados["firma_alterada_rechazada"] = (
        not verificar_firma(
            recuperado,
            alterar_byte(firma_recuperada),
            publica_recuperada,
        )
    )

    _, otra_publica = generar_par_llaves()

    resultados["llave_publica_incorrecta_rechazada"] = (
        not verificar_firma(
            recuperado,
            firma_recuperada,
            otra_publica,
        )
    )

    print("\n=== RESULTADOS ===")

    for nombre, correcto in resultados.items():
        estado = "PASS" if correcto else "FAIL"

        print(f"[{estado}] {nombre}")

    aprobadas = sum(resultados.values())

    reporte = {
        "algoritmo_simetrico": "AES-256-GCM",
        "algoritmo_firma": "Ed25519",
        "datos": "Bitacora sintetica SEG-17",
        "sha256_original": hash_original,
        "sha256_recuperado": hash_recuperado,
        "total": len(resultados),
        "aprobadas": aprobadas,
        "fallidas": len(resultados) - aprobadas,
        "resultados": resultados,
    }

    destino = DIRECTORIO / "resultados_criptografia.json"

    destino.write_text(
        json.dumps(
            reporte,
            indent=2,
            ensure_ascii=False,
        ),
        encoding="utf-8",
    )

    print("\nTotal:", len(resultados))
    print("Aprobadas:", aprobadas)
    print("Fallidas:", len(resultados) - aprobadas)
    print("Reporte:", destino)

    print("No se guardaron claves privadas ni simetricas.")

    return 0 if all(resultados.values()) else 1


if __name__ == "__main__":
    raise SystemExit(main())
