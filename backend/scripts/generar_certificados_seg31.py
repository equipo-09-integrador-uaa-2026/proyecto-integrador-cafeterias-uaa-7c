
"""Generar certificados TLS locales para PostgreSQL (SEG-31)."""

import ipaddress
import sys
from datetime import UTC, datetime, timedelta
from pathlib import Path

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.x509.oid import ExtendedKeyUsageOID, NameOID


def generar_certificados(destino: Path) -> None:
    """Crear una CA local y un certificado de servidor."""

    archivos = [
        destino / "ca.crt",
        destino / "server.crt",
        destino / "server.key",
    ]

    if any(archivo.exists() for archivo in archivos):
        raise FileExistsError(
            "Ya existen certificados. No se sobrescribiran."
        )

    ahora = datetime.now(UTC)

    # Autoridad certificadora local.
    clave_ca = rsa.generate_private_key(
        public_exponent=65537,
        key_size=3072,
    )

    nombre_ca = x509.Name([
        x509.NameAttribute(
            NameOID.COMMON_NAME,
            "Cafeterias UAA SEG31 CA Local",
        ),
    ])

    certificado_ca = (
        x509.CertificateBuilder()
        .subject_name(nombre_ca)
        .issuer_name(nombre_ca)
        .public_key(clave_ca.public_key())
        .serial_number(x509.random_serial_number())
        .not_valid_before(ahora - timedelta(minutes=5))
        .not_valid_after(ahora + timedelta(days=365))
        .add_extension(
            x509.BasicConstraints(
                ca=True,
                path_length=0,
            ),
            critical=True,
        )
        .add_extension(
            x509.KeyUsage(
                digital_signature=False,
                content_commitment=False,
                key_encipherment=False,
                data_encipherment=False,
                key_agreement=False,
                key_cert_sign=True,
                crl_sign=True,
                encipher_only=False,
                decipher_only=False,
            ),
            critical=True,
        )
        .add_extension(
            x509.SubjectKeyIdentifier.from_public_key(
                clave_ca.public_key()
            ),
            critical=False,
        )
        .sign(clave_ca, hashes.SHA256())
    )

    # Identidad TLS del servidor PostgreSQL.
    clave_servidor = rsa.generate_private_key(
        public_exponent=65537,
        key_size=3072,
    )

    nombre_servidor = x509.Name([
        x509.NameAttribute(
            NameOID.COMMON_NAME,
            "host.docker.internal",
        ),
    ])

    certificado_servidor = (
        x509.CertificateBuilder()
        .subject_name(nombre_servidor)
        .issuer_name(nombre_ca)
        .public_key(clave_servidor.public_key())
        .serial_number(x509.random_serial_number())
        .not_valid_before(ahora - timedelta(minutes=5))
        .not_valid_after(ahora + timedelta(days=90))
        .add_extension(
            x509.BasicConstraints(
                ca=False,
                path_length=None,
            ),
            critical=True,
        )
        .add_extension(
            x509.SubjectAlternativeName([
                x509.DNSName("host.docker.internal"),
                x509.DNSName("localhost"),
                x509.IPAddress(
                    ipaddress.ip_address("127.0.0.1")
                ),
                x509.IPAddress(
                    ipaddress.ip_address("::1")
                ),
            ]),
            critical=False,
        )
        .add_extension(
            x509.ExtendedKeyUsage([
                ExtendedKeyUsageOID.SERVER_AUTH,
            ]),
            critical=False,
        )
        .add_extension(
            x509.KeyUsage(
                digital_signature=True,
                content_commitment=False,
                key_encipherment=True,
                data_encipherment=False,
                key_agreement=False,
                key_cert_sign=False,
                crl_sign=False,
                encipher_only=False,
                decipher_only=False,
            ),
            critical=True,
        )
        .add_extension(
            x509.AuthorityKeyIdentifier.from_issuer_public_key(
                clave_ca.public_key()
            ),
            critical=False,
        )
        .sign(clave_ca, hashes.SHA256())
    )

    certificado_servidor.verify_directly_issued_by(
        certificado_ca
    )

    with (destino / "ca.crt").open("xb") as archivo:
        archivo.write(
            certificado_ca.public_bytes(
                serialization.Encoding.PEM
            )
        )

    with (destino / "server.crt").open("xb") as archivo:
        archivo.write(
            certificado_servidor.public_bytes(
                serialization.Encoding.PEM
            )
        )

    with (destino / "server.key").open("xb") as archivo:
        archivo.write(
            clave_servidor.private_bytes(
                encoding=serialization.Encoding.PEM,
                format=serialization.PrivateFormat.PKCS8,
                encryption_algorithm=(
                    serialization.NoEncryption()
                ),
            )
        )

    print("CA local generada correctamente.")
    print("Certificado PostgreSQL generado correctamente.")
    print("Firma del certificado verificada.")
    print("RSA: 3072 bits.")
    print("Firma: SHA-256.")
    print("Identidades autorizadas:")
    print("  DNS: host.docker.internal")
    print("  DNS: localhost")
    print("  IP: 127.0.0.1")
    print("  IP: ::1")
    print(
        "Validez hasta:",
        certificado_servidor.not_valid_after_utc,
    )
    print(
        "Huella SHA-256 del certificado:",
        certificado_servidor.fingerprint(
            hashes.SHA256()
        ).hex(),
    )
    print("La llave privada de la CA no se almacena.")


if __name__ == "__main__":
    generar_certificados(Path(sys.argv[1]))
