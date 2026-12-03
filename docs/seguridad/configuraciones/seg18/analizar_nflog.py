import argparse
import csv
import ipaddress
import json
import struct

from collections import Counter
from datetime import datetime, timezone
from pathlib import Path


def leer_pcap(ruta):
    with open(ruta, "rb") as archivo:
        cabecera = archivo.read(24)

        if len(cabecera) != 24:
            raise ValueError("Cabecera PCAP incompleta")

        formatos = {
            b"\xd4\xc3\xb2\xa1": ("<", 1_000_000),
            b"\xa1\xb2\xc3\xd4": (">", 1_000_000),
            b"\x4d\x3c\xb2\xa1": ("<", 1_000_000_000),
            b"\xa1\xb2\x3c\x4d": (">", 1_000_000_000),
        }

        if cabecera[:4] not in formatos:
            raise ValueError("Formato PCAP no reconocido")

        endian, precision = formatos[cabecera[:4]]

        linktype = struct.unpack_from(
            endian + "I", cabecera, 20
        )[0] & 0xFFFF

        if linktype != 239:
            raise ValueError("El archivo no contiene NFLOG")

        while True:
            registro = archivo.read(16)

            if not registro:
                break

            if len(registro) != 16:
                raise ValueError("Registro PCAP incompleto")

            segundos, fraccion, longitud, original = struct.unpack(
                endian + "IIII", registro
            )

            if longitud > 262144 or longitud > original:
                raise ValueError("Longitud PCAP invalida")

            paquete = archivo.read(longitud)

            if len(paquete) != longitud:
                raise ValueError("Paquete truncado")

            fecha = datetime.fromtimestamp(
                segundos + fraccion / precision,
                tz=timezone.utc
            ).isoformat(timespec="microseconds")

            yield fecha, endian, paquete


def leer_nflog(paquete, endian):
    if len(paquete) < 4:
        raise ValueError("Cabecera NFLOG incompleta")

    familia, version, grupo = struct.unpack_from(
        "!BBH", paquete
    )

    if familia != 2 or version != 0:
        raise ValueError("Familia o version NFLOG no soportada")

    atributos = {}
    posicion = 4

    while posicion < len(paquete):
        if posicion + 4 > len(paquete):
            raise ValueError("Cabecera TLV incompleta")

        longitud, tipo = struct.unpack_from(
            endian + "HH", paquete, posicion
        )

        if longitud < 4 or posicion + longitud > len(paquete):
            raise ValueError("Longitud TLV invalida")

        tipo &= 0x3FFF

        atributos[tipo] = paquete[
            posicion + 4:posicion + longitud
        ]

        posicion += (longitud + 3) & ~3

    return grupo, atributos


def analizar_ip(datos):
    if len(datos) < 20 or datos[0] >> 4 != 4:
        raise ValueError("Paquete IPv4 invalido")

    ihl = (datos[0] & 15) * 4

    if ihl < 20 or len(datos) < ihl:
        raise ValueError("Cabecera IPv4 incompleta")

    longitud = struct.unpack_from("!H", datos, 2)[0]
    protocolo = datos[9]

    origen = str(ipaddress.IPv4Address(datos[12:16]))
    destino = str(ipaddress.IPv4Address(datos[16:20]))

    nombres = {1: "ICMP", 6: "TCP", 17: "UDP"}

    puerto_origen = None
    puerto_destino = None
    banderas = None

    fragmento = struct.unpack_from("!H", datos, 6)[0]

    if fragmento & 0x1FFF == 0:
        if protocolo in (6, 17) and len(datos) >= ihl + 4:
            puerto_origen, puerto_destino = struct.unpack_from(
                "!HH", datos, ihl
            )

        if protocolo == 6 and len(datos) >= ihl + 14:
            valor = datos[ihl + 13]

            banderas = ",".join(
                nombre
                for mascara, nombre in [
                    (1, "FIN"),
                    (2, "SYN"),
                    (4, "RST"),
                    (8, "PSH"),
                    (16, "ACK"),
                    (32, "URG"),
                    (64, "ECE"),
                    (128, "CWR"),
                ]
                if valor & mascara
            )

    return {
        "ip_origen": origen,
        "ip_destino": destino,
        "protocolo": nombres.get(protocolo, str(protocolo)),
        "puerto_origen": puerto_origen,
        "puerto_destino": puerto_destino,
        "banderas_tcp": banderas,
        "bytes_ip": longitud,
    }


def interfaz(atributos, tipo, interfaces):
    valor = atributos.get(tipo)

    if valor is None:
        return None, None

    indice = struct.unpack("!I", valor)[0]

    return indice, interfaces.get(indice)


def procesar(ruta, interfaces):
    eventos = []

    for numero, (fecha, endian, paquete) in enumerate(
        leer_pcap(ruta), start=1
    ):
        grupo, atributos = leer_nflog(paquete, endian)

        prefijo = atributos[10].split(b"\x00", 1)[0]
        prefijo = prefijo.decode("utf-8").strip()

        if prefijo.startswith("SEG18_ALLOW_"):
            accion = "ACCEPT"
        elif prefijo.startswith("SEG18_DROP_"):
            accion = "DROP"
        elif prefijo == "SEG18_PRUEBA":
            accion = "PRUEBA"
        else:
            accion = "DESCONOCIDA"

        indice_entrada, entrada = interfaz(
            atributos, 4, interfaces
        )

        indice_salida, salida = interfaz(
            atributos, 5, interfaces
        )

        evento = {
            "id": numero,
            "fecha_utc": fecha,
            "grupo_nflog": grupo,
            "evento": prefijo,
            "accion": accion,
            "indice_entrada": indice_entrada,
            "interfaz_entrada": entrada,
            "indice_salida": indice_salida,
            "interfaz_salida_prevista": salida,
        }

        evento.update(analizar_ip(atributos[9]))

        eventos.append(evento)

    return eventos


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("pcap", type=Path)
    parser.add_argument("interfaces", type=Path)
    parser.add_argument("salida", type=Path)
    args = parser.parse_args()

    interfaces = {
        item["ifindex"]: item["ifname"]
        for item in json.loads(
            args.interfaces.read_text(encoding="utf-8")
        )
    }

    eventos = procesar(args.pcap, interfaces)

    if not eventos:
        raise ValueError("No se encontraron eventos")

    args.salida.mkdir(parents=True, exist_ok=True)

    ruta_json = args.salida / "eventos.json"
    ruta_csv = args.salida / "eventos.csv"

    ruta_json.write_text(
        json.dumps(eventos, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8"
    )

    with ruta_csv.open(
        "w", newline="", encoding="utf-8"
    ) as archivo:
        escritor = csv.DictWriter(
            archivo, fieldnames=list(eventos[0])
        )
        escritor.writeheader()
        escritor.writerows(eventos)

    print("===== RESULTADOS DEL ANALIZADOR =====")
    print(f"Eventos procesados: {len(eventos)}")

    for accion, cantidad in sorted(
        Counter(e["accion"] for e in eventos).items()
    ):
        print(f"{accion}: {cantidad}")

    print("===== CATEGORIAS =====")

    for categoria, cantidad in sorted(
        Counter(e["evento"] for e in eventos).items()
    ):
        print(f"{categoria}: {cantidad}")

    print(f"JSON: {ruta_json}")
    print(f"CSV: {ruta_csv}")


if __name__ == "__main__":
    main()
