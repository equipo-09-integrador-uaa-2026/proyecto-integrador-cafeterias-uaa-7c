
import argparse
import ipaddress
from datetime import UTC, datetime, timedelta
from pathlib import Path

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.x509.oid import ExtendedKeyUsageOID, NameOID


def generar_certificado(directorio: Path) -> tuple[Path, Path]:
    certificado = directorio / "localhost-cert.pem"
    llave = directorio / "localhost-key.pem"

    if certificado.exists() or llave.exists():
        raise FileExistsError(
            "Ya existe un certificado o una llave; "
            "no se sobrescriben"
        )

    directorio.mkdir(parents=True, exist_ok=True)

    clave_privada = rsa.generate_private_key(
        public_exponent=65537,
        key_size=3072,
    )

    nombre = x509.Name([
        x509.NameAttribute(NameOID.COMMON_NAME, "localhost")
    ])

    ahora = datetime.now(UTC)

    objeto_certificado = (
        x509.CertificateBuilder()
        .subject_name(nombre)
        .issuer_name(nombre)
        .public_key(clave_privada.public_key())
        .serial_number(x509.random_serial_number())
        .not_valid_before(ahora - timedelta(minutes=5))
        .not_valid_after(ahora + timedelta(days=7))
        .add_extension(
            x509.SubjectAlternativeName([
                x509.DNSName("localhost"),
                x509.IPAddress(
                    ipaddress.ip_address("127.0.0.1")
                ),
            ]),
            critical=False,
        )
        .add_extension(
            x509.BasicConstraints(
                ca=False,
                path_length=None,
            ),
            critical=True,
        )
        .add_extension(
            x509.ExtendedKeyUsage([
                ExtendedKeyUsageOID.SERVER_AUTH
            ]),
            critical=False,
        )
        .sign(clave_privada, hashes.SHA256())
    )

    llave.write_bytes(
        clave_privada.private_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PrivateFormat.PKCS8,
            encryption_algorithm=serialization.NoEncryption(),
        )
    )

    certificado.write_bytes(
        objeto_certificado.public_bytes(
            serialization.Encoding.PEM
        )
    )

    return certificado, llave


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Crear certificado TLS local de demostracion"
    )

    parser.add_argument(
        "--directorio",
        type=Path,
        default=(
            Path(__file__).resolve().parents[1]
            / "generated"
            / "tls"
        ),
    )

    argumentos = parser.parse_args()

    certificado, llave = generar_certificado(
        argumentos.directorio
    )

    print(f"Certificado: {certificado}")
    print(f"Llave PRIVADA (no compartir): {llave}")
    print(
        "Solo para localhost/127.0.0.1, "
        "no para produccion"
    )


if __name__ == "__main__":
    main()
