const lab = db.getSiblingDB("cafeterias_dat21_lab");
const c = lab.eventos_sinteticos;

if (typeof medicion === "undefined") {
    throw Error("Debe indicar una medicion.");
}

const esperados = {
    M00: 0,
    M01: 10000,
    M02: 25000,
    M03: 50000,
    M04: 75000,
    M05: 100000,
    M06: 100000
};

if (!(medicion in esperados)) {
    throw Error("Medicion no valida.");
}

const documentos = c.countDocuments();

if (documentos !== esperados[medicion]) {
    throw Error("Conteo incorrecto: " + documentos);
}

const respuesta = db.getSiblingDB("admin").runCommand({ fsync: 1 });

if (!respuesta.ok) {
    throw Error("No se pudo confirmar fsync.");
}

const s = c.stats();
const b = lab.stats();
const topologia = db.hello();

const resultado = {
    medicion: medicion,
    fecha_utc: new Date().toISOString(),
    nodo: "MONGODB-STANDALONE",
    documentos: documentos,
    datos_bytes: Number(s.size),
    almacenamiento_bytes: Number(s.storageSize),
    indices_bytes: Number(s.totalIndexSize),
    total_bytes: Number(s.totalSize),
    bd_datos_bytes: Number(b.dataSize),
    bd_almacenamiento_bytes: Number(b.storageSize),
    bd_indices_bytes: Number(b.indexSize),
    numero_indices: Number(s.nindexes),
    replica: Boolean(topologia.setName)
};

print(JSON.stringify(resultado));