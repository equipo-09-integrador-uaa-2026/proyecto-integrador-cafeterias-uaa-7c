
import argparse
import json
import ssl
from pathlib import Path
from urllib.request import urlopen


def verificar_https(
    url: str,
    certificado: Path,
) -> dict[str, str]:
    if not url.startswith("https://"):
        raise ValueError("Se requiere una URL HTTPS")

    contexto = ssl.create_default_context(
        cafile=str(certificado)
    )

    with urlopen(
        url,
        context=contexto,
        timeout=10,
    ) as respuesta:
        if respuesta.status != 200:
            raise RuntimeError(
                f"Estado HTTP inesperado: {respuesta.status}"
            )

        datos = json.load(respuesta)

    if datos.get("estado") != "ok":
        raise RuntimeError(
            "La API no devolvio estado ok"
        )

    return datos


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Verificar HTTPS y certificado local"
    )

    parser.add_argument(
        "--url",
        default="https://localhost:8443/health",
    )

    parser.add_argument(
        "--certificado",
        type=Path,
        default=(
            Path(__file__).resolve().parents[1]
            / "generated"
            / "tls"
            / "localhost-cert.pem"
        ),
    )

    args = parser.parse_args()

    datos = verificar_https(
        args.url,
        args.certificado,
    )

    print(
        "Certificado e identidad TLS "
        "verificados correctamente"
    )
    print(json.dumps(datos, ensure_ascii=False))


if __name__ == "__main__":
    main()
