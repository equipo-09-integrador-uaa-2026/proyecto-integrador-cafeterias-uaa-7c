// DAT-21: Hash canonico para conciliacion entre motores.

const crypto = require("crypto");

const lab = db.getSiblingDB("cafeterias_dat21_lab");
const c = lab.eventos_sinteticos;

const hash = crypto.createHash("sha256");

let registros = 0;

const cursor = c.find(
    {},
    { _id: 0 }
).sort({ id_evento: 1 });

for (const evento of cursor) {

    const normalizado = [
        evento.id_evento,
        evento.fecha_hora_utc.toISOString(),
        evento.id_campus,
        evento.id_establecimiento,
        evento.id_producto,
        evento.tipo_evento,
        evento.duracion_ms,
        evento.resultado
    ].join("|");

    if (registros > 0) {
        hash.update("\n", "utf8");
    }

    hash.update(normalizado, "utf8");

    registros++;
}

if (registros !== 100000) {
    throw Error("Cantidad incorrecta de eventos.");
}

print("===== DAT-21: HASH INTERMOTOR =====");
print("Registros: " + registros);
print("SHA-256: " + hash.digest("hex"));
print("RESULTADO: APROBADO");