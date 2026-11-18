
import ipaddress
import subprocess
import sys
from pathlib import Path

from cryptography import x509

SCRIPT = (
    Path(__file__).resolve().parents[1]
    / "scripts"
    / "generar_certificado_tls.py"
)


def test_generar_certificado_tls(tmp_path: Path) -> None:
    resultado = subprocess.run(
        [
            sys.executable,
            str(SCRIPT),
            "--directorio",
            str(tmp_path),
        ],
        capture_output=True,
        text=True,
        check=True,
    )

    certificado = tmp_path / "localhost-cert.pem"
    llave = tmp_path / "localhost-key.pem"

    assert certificado.is_file()
    assert llave.is_file()
    assert "Certificado:" in resultado.stdout

    objeto = x509.load_pem_x509_certificate(
        certificado.read_bytes()
    )

    nombres = objeto.extensions.get_extension_for_class(
        x509.SubjectAlternativeName
    ).value

    assert "localhost" in nombres.get_values_for_type(
        x509.DNSName
    )

    assert ipaddress.ip_address(
        "127.0.0.1"
    ) in nombres.get_values_for_type(
        x509.IPAddress
    )


def test_no_sobrescribir_certificado(tmp_path: Path) -> None:
    comando = [
        sys.executable,
        str(SCRIPT),
        "--directorio",
        str(tmp_path),
    ]

    subprocess.run(
        comando,
        capture_output=True,
        check=True,
    )

    segundo = subprocess.run(
        comando,
        capture_output=True,
        text=True,
        check=False,
    )

    assert segundo.returncode != 0
    assert "FileExistsError" in segundo.stderr
