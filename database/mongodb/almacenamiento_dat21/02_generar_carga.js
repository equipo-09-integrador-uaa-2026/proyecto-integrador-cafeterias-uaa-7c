const lab = db.getSiblingDB("cafeterias_dat21_lab");
const c = lab.eventos_sinteticos;

const etapas = {
    M01: [1, 10000],
    M02: [10001, 25000],
    M03: [25001, 50000],
    M04: [50001, 75000],
    M05: [75001, 100000]
};

if (typeof medicion === "undefined" || !etapas[medicion]) {
    throw Error("Medicion no valida.");
}

const [inicio, fin] = etapas[medicion];
const previo = c.countDocuments();

if (previo !== inicio - 1) {
    throw Error("Conteo inicial incorrecto: " + previo);
}

const fechaBase = Date.parse("2026-11-01T00:00:00Z");

const tipos = [
    "consulta_menu",
    "consulta_producto",
    "consulta_disponibilidad"
];

const loteMaximo = 1000;
let lote = [];
let insertados = 0;

const tiempoInicio = Date.now();

for (let i = inicio; i <= fin; i++) {
    const campus = 1 + ((i - 1) % 3);

    lote.push({
        id_evento: i,
        fecha_hora_utc: new Date(fechaBase + i * 1000),
        id_campus: campus,
        id_establecimiento: campus * 10,
        id_producto: 1 + (i % 2),
        tipo_evento: tipos[i % 3],
        duracion_ms: 20 + ((i * 37) % 2981),
        resultado: i % 10 === 0 ? "error" : "ok"
    });

    if (lote.length === loteMaximo || i === fin) {
        const r = c.insertMany(lote, { ordered: true });

        if (!r.acknowledged) {
            throw Error("Insercion no confirmada.");
        }

        insertados += Object.keys(r.insertedIds).length;
        lote = [];
    }
}

const tiempo = (Date.now() - tiempoInicio) / 1000;
const actual = c.countDocuments();

if (insertados !== fin - inicio + 1 || actual !== fin) {
    throw Error("Conteo final incorrecto.");
}

print("===== CARGA MONGODB " + medicion + " =====");
print("Registros iniciales: " + previo);
print("Documentos insertados: " + insertados);
print("Documentos acumulados: " + actual);
print("Tiempo segundos: " + tiempo);
print("RESULTADO: APROBADO");