#!/usr/bin/env bash

set -o pipefail

BASE="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
SCRIPT="$BASE/consultar_eventos.py"
EVENTOS="$BASE/registros/definitivo/eventos.json"

aprobadas=0
fallidas=0

verificar() {
    local id="$1"
    local esperado="$2"
    shift 2

    if obtenido=$(python3 "$SCRIPT" "$EVENTOS" --solo-total "$@"); then
        if [ "$obtenido" = "$esperado" ]; then
            echo "$id | Esperado: $esperado | Obtenido: $obtenido | PASS"
            aprobadas=$((aprobadas + 1))
            return
        fi
    fi

    echo "$id | Esperado: $esperado | Obtenido: ${obtenido:-ERROR} | FAIL"
    fallidas=$((fallidas + 1))
}

verificar CON-01 13
verificar CON-02 4 --accion ACCEPT
verificar CON-03 9 --accion DROP
verificar CON-04 11 --origen 10.218.1.2
verificar CON-05 2 --origen 10.218.2.2
verificar CON-06 4 --destino 10.218.3.2
verificar CON-07 4 --destino 10.218.4.2
verificar CON-08 5 --destino 10.218.2.2
verificar CON-09 1 --puerto 80
verificar CON-10 1 --puerto 443
verificar CON-11 4 --puerto 5432
verificar CON-12 4 --puerto 27017
verificar CON-13 3 --puerto 8080
verificar CON-14 13 --protocolo TCP
verificar CON-15 0 --protocolo UDP
verificar CON-16 0 --protocolo ICMP
verificar CON-17 3 --accion DROP --puerto 5432
verificar CON-18 3 --accion DROP --puerto 27017
verificar CON-19 0 --accion ACCEPT --puerto 8080
verificar CON-20 11 --interfaz s18-r-cli
verificar CON-21 2 --interfaz s18-r-api
verificar CON-22 3 --evento SEG18_DROP_DEFAULT

verificar CON-23 3 \
    --desde "2026-12-03T19:50:29+00:00" \
    --hasta "2026-12-03T19:50:32+00:00"

verificar CON-24 0 --origen 10.218.99.99

echo "===== RESULTADOS ====="
echo "Aprobadas: $aprobadas"
echo "Fallidas: $fallidas"

test "$aprobadas" -eq 24 && test "$fallidas" -eq 0
