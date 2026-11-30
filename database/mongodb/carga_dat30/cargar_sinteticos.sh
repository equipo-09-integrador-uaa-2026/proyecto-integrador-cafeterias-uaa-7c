#!/bin/sh
# Ejecutar dentro del contenedor; coleccion previamente creada y vacia.
set -eu
: "${MONGO_INITDB_ROOT_USERNAME:?}" "${MONGO_INITDB_ROOT_PASSWORD:?}"
tail -n +2 /tmp/eventos_dat30.csv > /tmp/eventos_dat30_sin_encabezado.csv
[ "$(wc -l < /tmp/eventos_dat30_sin_encabezado.csv | tr -d ' ')" = 100000 ]
inicio=$(date +%s%N)
codigo=0
mongoimport --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --db cafeterias_dat30_lab --collection eventos_sinteticos --type csv --file /tmp/eventos_dat30_sin_encabezado.csv --fields 'id_evento.int64(),fecha_hora_utc.date(2006-01-02T15:04:05Z07:00),id_campus.int32(),id_establecimiento.int32(),id_producto.int32(),tipo_evento.string(),duracion_ms.int32(),resultado.string()' --columnsHaveTypes --parseGrace stop --stopOnError || codigo=$?
fin=$(date +%s%N)
echo "Tiempo en milisegundos: $(((fin-inicio)/1000000))"
echo "Codigo de salida: $codigo"
exit "$codigo"
