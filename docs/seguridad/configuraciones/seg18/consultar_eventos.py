import argparse
import json

from collections import Counter
from datetime import datetime
from pathlib import Path


def consultar(eventos, filtros):
    resultados = []

    for evento in eventos:
        if any(
            evento.get(campo) != valor
            for campo, valor in filtros.items()
            if valor is not None
        ):
            continue

        resultados.append(evento)

    return resultados


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument("archivo", type=Path)
    parser.add_argument("--accion", choices=["ACCEPT", "DROP", "PRUEBA"])
    parser.add_argument("--origen")
    parser.add_argument("--destino")
    parser.add_argument("--puerto", type=int)
    parser.add_argument("--protocolo", choices=["TCP", "UDP", "ICMP"])
    parser.add_argument("--interfaz")
    parser.add_argument("--evento")
    parser.add_argument("--desde")
    parser.add_argument("--hasta")
    parser.add_argument("--solo-total", action="store_true")

    args = parser.parse_args()

    eventos = json.loads(
        args.archivo.read_text(encoding="utf-8")
    )

    filtros = {
        "accion": args.accion,
        "ip_origen": args.origen,
        "ip_destino": args.destino,
        "puerto_destino": args.puerto,
        "protocolo": args.protocolo,
        "interfaz_entrada": args.interfaz,
        "evento": args.evento,
    }

    resultados = consultar(eventos, filtros)

    if args.desde:
        desde = datetime.fromisoformat(args.desde)
        resultados = [
            e for e in resultados
            if datetime.fromisoformat(e["fecha_utc"]) >= desde
        ]

    if args.hasta:
        hasta = datetime.fromisoformat(args.hasta)
        resultados = [
            e for e in resultados
            if datetime.fromisoformat(e["fecha_utc"]) <= hasta
        ]

    if args.solo_total:
        print(len(resultados))
        return

    print("===== CONSULTA DE EVENTOS =====")

    for e in resultados:
        print(
            f'{e["fecha_utc"]} | '
            f'{e["accion"]} | '
            f'{e["ip_origen"]}:{e["puerto_origen"]} -> '
            f'{e["ip_destino"]}:{e["puerto_destino"]} | '
            f'{e["protocolo"]} | '
            f'{e["evento"]}'
        )

    print("===== RESUMEN =====")
    print(f"Coincidencias: {len(resultados)}")

    for accion, cantidad in sorted(
        Counter(e["accion"] for e in resultados).items()
    ):
        print(f"{accion}: {cantidad}")


if __name__ == "__main__":
    main()
